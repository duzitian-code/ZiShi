import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:xml/xml.dart';

import '../models/question.dart';
import '../models/wrong_question.dart';
import '../repositories/question_repository.dart';

class ImportResult {
  const ImportResult({required this.questions, required this.sourceName});

  final List<Question> questions;
  final String sourceName;
}

class QuestionFileService {
  QuestionFileService._();

  static final QuestionFileService instance = QuestionFileService._();

  Future<ImportResult?> pickAndParseQuestions() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'txt', 'docx', 'doc'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;

    final file = result.files.single;
    final extension = p.extension(file.name).toLowerCase();
    final bytes = file.bytes ?? await File(file.path!).readAsBytes();
    final questions = switch (extension) {
      '.xlsx' => _parseExcel(bytes),
      '.txt' => _parseText(utf8.decode(bytes, allowMalformed: true)),
      '.docx' => _parseDocx(bytes),
      '.doc' => _parseLegacyDoc(bytes),
      _ => <Question>[],
    };
    return ImportResult(questions: questions, sourceName: file.name);
  }

  /// Writes the current question bank to an Excel workbook using the import
  /// header order, making round-trip export/import straightforward.
  Future<String> exportQuestions(List<Question> questions, {String fileName = 'zhishi_questions.xlsx'}) async {
    final excel = Excel.createExcel();
    final sheet = excel['题库'];
    sheet.appendRow(_cells(['题目', '题型', '正确答案', '解析', '难度', '标签', '章节']));
    for (final question in questions) {
      sheet.appendRow(_cells([
        question.content,
        question.type.dbValue,
        question.answer,
        question.analysis,
        question.difficulty.dbValue,
        question.tags.join(','),
        question.chapter,
      ]));
    }

    final defaultSheet = excel.getDefaultSheet();
    if (defaultSheet != null && defaultSheet != '题库') {
      excel.delete(defaultSheet);
    }

    final bytes = excel.save();
    if (bytes == null) throw StateError('Excel 文件生成失败');
    final outputPath = await _resolveSavePath(fileName);
    await File(outputPath).writeAsBytes(bytes, flush: true);
    return outputPath;
  }

  Future<String> exportWrongQuestions(List<WrongQuestionDetail> details) async {
    final excel = Excel.createExcel();
    final sheet = excel['错题本'];
    sheet.appendRow(_cells(['题目', '题型', '正确答案', '解析', '难度', '标签', '章节', '错误次数', '掌握状态', '复习日期']));
    for (final detail in details) {
      final question = detail.question;
      sheet.appendRow(_cells([
        question.content,
        question.type.dbValue,
        question.answer,
        question.analysis,
        question.difficulty.dbValue,
        question.tags.join(','),
        question.chapter,
        detail.entry.wrongCount.toString(),
        detail.entry.status.label,
        DateFormat('yyyy-MM-dd').format(DateTime.fromMillisecondsSinceEpoch(detail.entry.reviewAt)),
      ]));
    }

    final defaultSheet = excel.getDefaultSheet();
    if (defaultSheet != null && defaultSheet != '错题本') {
      excel.delete(defaultSheet);
    }

    final bytes = excel.save();
    if (bytes == null) throw StateError('Excel 文件生成失败');
    final outputPath = await _resolveSavePath('zhishi_wrong_questions.xlsx');
    await File(outputPath).writeAsBytes(bytes, flush: true);
    return outputPath;
  }

  List<Question> _parseExcel(List<int> bytes) {
    final excel = Excel.decodeBytes(bytes);
    if (excel.tables.isEmpty) return [];
    final sheet = excel.tables[excel.tables.keys.first];
    if (sheet == null || sheet.rows.isEmpty) return [];

    final header = sheet.rows.first.map(_cellText).toList();
    final hasHeader = header.any((item) => ['题目', 'content', 'question'].contains(item.trim().toLowerCase()));
    final indexes = _ColumnIndexes.fromHeader(hasHeader ? header : const []);
    final rows = hasHeader ? sheet.rows.skip(1) : sheet.rows;

    return rows
        .map((row) => _questionFromColumns([
              _cellTextAt(row, indexes.content),
              _cellTextAt(row, indexes.type),
              _cellTextAt(row, indexes.answer),
              _cellTextAt(row, indexes.analysis),
              _cellTextAt(row, indexes.difficulty),
              _cellTextAt(row, indexes.tags),
              _cellTextAt(row, indexes.chapter),
            ]))
        .whereType<Question>()
        .toList();
  }

  /// Extracts Word document body text from document.xml, then reuses the TXT
  /// parser so DOCX and TXT follow the same question block rules.
  List<Question> _parseDocx(List<int> bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);
    final documentFile = archive.findFile('word/document.xml');
    if (documentFile == null) return [];
    final xml = XmlDocument.parse(utf8.decode(documentFile.content as List<int>, allowMalformed: true));
    final paragraphs = xml.descendants.whereType<XmlElement>().where((element) => element.name.local == 'p').map((paragraph) {
      return paragraph.descendants
          .whereType<XmlElement>()
          .where((element) => element.name.local == 't')
          .map((text) => text.innerText)
          .join();
    }).where((text) => text.trim().isNotEmpty);
    return _parseText(paragraphs.join('\n'));
  }

  List<Question> _parseLegacyDoc(List<int> bytes) {
    final utf8Text = utf8.decode(bytes, allowMalformed: true);
    final latinText = latin1.decode(bytes, allowInvalid: true);
    final text = _readableScore(utf8Text) >= _readableScore(latinText) ? utf8Text : latinText;
    final cleaned = text.runes.map((code) {
      if (code == 9 || code == 10 || code == 13) return String.fromCharCode(code);
      if (code < 32) return '\n';
      return String.fromCharCode(code);
    }).join();
    return _parseText(cleaned);
  }

  List<Question> _parseText(String text) {
    final normalized = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final nonEmptyLines = normalized.split('\n').map((line) => line.trim()).where((line) => line.isNotEmpty).toList();
    if (nonEmptyLines.isEmpty) return [];
    if (nonEmptyLines.first.startsWith('|')) {
      return _parsePipeTable(nonEmptyLines);
    }

    final blocks = normalized.split(RegExp(r'\n\s*\n+'));
    return blocks.map(_parseQuestionBlock).whereType<Question>().toList();
  }

  List<Question> _parsePipeTable(List<String> lines) {
    final tableRows = lines
        .where((line) => line.startsWith('|') && !RegExp(r'^\|\s*[-:]+').hasMatch(line))
        .map(_splitPipeRow)
        .where((row) => row.isNotEmpty)
        .toList();
    if (tableRows.isEmpty) return [];
    final hasHeader = tableRows.first.any((cell) => ['题目', 'content', 'question'].contains(cell.trim().toLowerCase()));
    final indexes = _ColumnIndexes.fromHeader(hasHeader ? tableRows.first : const []);
    final rows = hasHeader ? tableRows.skip(1) : tableRows;
    return rows
        .map((row) => _questionFromColumns([
              _textAt(row, indexes.content),
              _textAt(row, indexes.type),
              _textAt(row, indexes.answer),
              _textAt(row, indexes.analysis),
              _textAt(row, indexes.difficulty),
              _textAt(row, indexes.tags),
              _textAt(row, indexes.chapter),
            ]))
        .whereType<Question>()
        .toList();
  }

  Question? _parseQuestionBlock(String block) {
    final values = <String, String>{};
    var currentKey = 'content';
    for (final rawLine in block.split('\n')) {
      final line = rawLine.trimRight();
      if (line.trim().isEmpty) continue;
      final match = RegExp(r'^(题目|题型|正确答案|答案|解析|难度|标签|章节|content|type|answer|analysis|difficulty|tags|chapter)\s*[:：]\s*(.*)$', caseSensitive: false)
          .firstMatch(line.trim());
      if (match != null) {
        currentKey = _normalizeKey(match.group(1)!);
        values[currentKey] = _appendLine(values[currentKey], match.group(2) ?? '');
      } else {
        values[currentKey] = _appendLine(values[currentKey], line);
      }
    }

    final content = values['content']?.trim() ?? '';
    final answer = (values['answer'] ?? values['correct_answer'] ?? '').trim();
    if (content.isEmpty || answer.isEmpty) return null;
    return Question(
      content: content,
      type: QuestionTypeX.fromText(values['type'] ?? 'single'),
      answer: answer,
      analysis: values['analysis']?.trim() ?? '',
      difficulty: DifficultyX.fromText(values['difficulty'] ?? 'easy'),
      tags: _splitTags(values['tags'] ?? ''),
      chapter: values['chapter']?.trim() ?? '',
    );
  }

  Question? _questionFromColumns(List<String> columns) {
    if (columns.isEmpty) return null;
    final content = columns[0].trim();
    final answer = columns.length > 2 ? columns[2].trim() : '';
    if (content.isEmpty || answer.isEmpty) return null;
    return Question(
      content: content,
      type: QuestionTypeX.fromText(columns.length > 1 ? columns[1] : 'single'),
      answer: answer,
      analysis: columns.length > 3 ? columns[3].trim() : '',
      difficulty: DifficultyX.fromText(columns.length > 4 ? columns[4] : 'easy'),
      tags: _splitTags(columns.length > 5 ? columns[5] : ''),
      chapter: columns.length > 6 ? columns[6].trim() : '',
    );
  }

  Future<String> _resolveSavePath(String fileName) async {
    final selectedPath = await FilePicker.saveFile(
      dialogTitle: '保存文件',
      fileName: fileName,
    );
    if (selectedPath != null) return selectedPath;
    final directory = await getApplicationDocumentsDirectory();
    return p.join(directory.path, fileName);
  }
}

class BackupService {
  BackupService._();

  static final BackupService instance = BackupService._();

  Future<String> exportBackup() async {
    final data = await QuestionRepository.instance.exportBackupData();
    final json = const JsonEncoder.withIndent('  ').convert(data);
    final fileName = 'zhishi_backup_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.json';
    final selectedPath = await FilePicker.saveFile(dialogTitle: '保存备份', fileName: fileName);
    final outputPath = selectedPath ?? p.join((await getApplicationDocumentsDirectory()).path, fileName);
    await File(outputPath).writeAsString(json, flush: true);
    return outputPath;
  }

  Future<int?> restoreBackup() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final file = result.files.single;
    final content = file.bytes == null ? await File(file.path!).readAsString() : utf8.decode(file.bytes!);
    final data = jsonDecode(content);
    if (data is! Map<String, dynamic>) throw const FormatException('备份文件格式不正确');
    await QuestionRepository.instance.restoreBackupData(data);
    final questions = data['questions'];
    return questions is List ? questions.length : 0;
  }
}

List<CellValue?> _cells(List<String> values) => values.map((value) => TextCellValue(value)).toList();

String _cellText(dynamic cell) {
  final value = cell?.value;
  if (value == null) return '';
  return value.toString().trim();
}

String _cellTextAt(List<dynamic> row, int index) => index < row.length ? _cellText(row[index]) : '';

String _textAt(List<String> row, int index) => index < row.length ? row[index] : '';

String _appendLine(String? current, String value) {
  if (value.trim().isEmpty) return current ?? '';
  if (current == null || current.isEmpty) return value.trim();
  return '$current\n${value.trim()}';
}

List<String> _splitPipeRow(String line) {
  final trimmed = line.trim();
  final withoutEdges = trimmed.startsWith('|') ? trimmed.substring(1, trimmed.endsWith('|') ? trimmed.length - 1 : trimmed.length) : trimmed;
  return withoutEdges.split('|').map((cell) => cell.trim()).toList();
}

List<String> _splitTags(String value) {
  return value
      .split(RegExp(r'[,，、]'))
      .map((tag) => tag.trim())
      .where((tag) => tag.isNotEmpty)
      .toList();
}

String _normalizeKey(String key) {
  final normalized = key.trim().toLowerCase();
  return switch (normalized) {
    '题目' || 'content' || 'question' => 'content',
    '题型' || 'type' => 'type',
    '正确答案' || '答案' || 'answer' => 'answer',
    '解析' || 'analysis' => 'analysis',
    '难度' || 'difficulty' => 'difficulty',
    '标签' || 'tags' => 'tags',
    '章节' || 'chapter' => 'chapter',
    _ => normalized,
  };
}

class _ColumnIndexes {
  const _ColumnIndexes({
    required this.content,
    required this.type,
    required this.answer,
    required this.analysis,
    required this.difficulty,
    required this.tags,
    required this.chapter,
  });

  final int content;
  final int type;
  final int answer;
  final int analysis;
  final int difficulty;
  final int tags;
  final int chapter;

  factory _ColumnIndexes.fromHeader(List<String> header) {
    return _ColumnIndexes(
      content: _findHeader(header, ['题目', 'content', 'question'], fallback: 0),
      type: _findHeader(header, ['题型', 'type'], fallback: 1),
      answer: _findHeader(header, ['正确答案', '答案', 'answer'], fallback: 2),
      analysis: _findHeader(header, ['解析', 'analysis'], fallback: 3),
      difficulty: _findHeader(header, ['难度', 'difficulty'], fallback: 4),
      tags: _findHeader(header, ['标签', 'tags'], fallback: 5),
      chapter: _findHeader(header, ['章节', 'chapter'], fallback: 6),
    );
  }
}

int _findHeader(List<String> header, List<String> names, {required int fallback}) {
  for (var index = 0; index < header.length; index++) {
    if (names.contains(header[index].trim().toLowerCase())) return index;
  }
  return fallback;
}

int _readableScore(String text) {
  const keys = ['题目', '题型', '答案', '解析', '难度', '标签', 'content', 'answer'];
  var score = 0;
  for (final key in keys) {
    if (text.contains(key)) score += 10;
  }
  score += text.runes.where((code) => code >= 32 && code < 0xD800).length;
  return score;
}
