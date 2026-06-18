class AnswerOption {
  const AnswerOption({required this.key, required this.text});

  final String key;
  final String text;
}

enum QuestionType { single, multiple, trueFalse, describe }

extension QuestionTypeX on QuestionType {
  String get dbValue => switch (this) {
        QuestionType.single => 'single',
        QuestionType.multiple => 'multiple',
        QuestionType.trueFalse => 'true_false',
        QuestionType.describe => 'describe',
      };

  String get label => switch (this) {
        QuestionType.single => '单选',
        QuestionType.multiple => '多选',
        QuestionType.trueFalse => '判断',
        QuestionType.describe => '简答',
      };

  static QuestionType fromText(String value) {
    final normalized = value.trim().toLowerCase();
    if (['multiple', 'multi', '多选', '多项选择'].contains(normalized)) {
      return QuestionType.multiple;
    }
    if (['true_false', 'truefalse', 'judge', '判断', '是非'].contains(normalized)) {
      return QuestionType.trueFalse;
    }
    if (['describe', 'essay', 'short_answer', '简答', '问答', '主观'].contains(normalized)) {
      return QuestionType.describe;
    }
    return QuestionType.single;
  }
}

enum Difficulty { easy, medium, hard }

extension DifficultyX on Difficulty {
  String get dbValue => switch (this) {
        Difficulty.easy => 'easy',
        Difficulty.medium => 'medium',
        Difficulty.hard => 'hard',
      };

  String get label => switch (this) {
        Difficulty.easy => '简单',
        Difficulty.medium => '中等',
        Difficulty.hard => '困难',
      };

  static Difficulty fromText(String value) {
    final normalized = value.trim().toLowerCase();
    if (['hard', '困难', '难'].contains(normalized)) return Difficulty.hard;
    if (['medium', '中等', '普通', '中'].contains(normalized)) return Difficulty.medium;
    return Difficulty.easy;
  }
}

class Question {
  const Question({
    this.id,
    required this.content,
    required this.type,
    required this.answer,
    this.analysis = '',
    this.difficulty = Difficulty.easy,
    this.tags = const [],
    this.chapter = '',
    this.createdAt,
    this.updatedAt,
  });

  final int? id;
  final String content;
  final QuestionType type;
  final String answer;
  final String analysis;
  final Difficulty difficulty;
  final List<String> tags;
  final String chapter;
  final int? createdAt;
  final int? updatedAt;

  String get plainStem {
    final lines = content.split('\n');
    final buffer = StringBuffer();
    for (final line in lines) {
      if (!_optionPattern.hasMatch(line.trim())) {
        buffer.writeln(line);
      }
    }
    return buffer.toString().trim();
  }

  List<AnswerOption> get options {
    if (type == QuestionType.trueFalse) {
      return const [
        AnswerOption(key: '对', text: '正确'),
        AnswerOption(key: '错', text: '错误'),
      ];
    }

    final result = <AnswerOption>[];
    for (final line in content.split('\n')) {
      final match = _optionPattern.firstMatch(line.trim());
      if (match != null) {
        result.add(AnswerOption(key: match.group(1)!.toUpperCase(), text: match.group(2)!.trim()));
      }
    }
    return result;
  }

  bool evaluate(String userAnswer) {
    if (type == QuestionType.describe) {
      return _normalizeText(userAnswer) == _normalizeText(answer);
    }
    if (type == QuestionType.trueFalse) {
      return _normalizeTrueFalse(userAnswer) == _normalizeTrueFalse(answer);
    }
    if (type == QuestionType.multiple) {
      return _normalizeChoiceSet(userAnswer) == _normalizeChoiceSet(answer);
    }
    return _normalizeChoiceSet(userAnswer) == _normalizeChoiceSet(answer);
  }

  Question copyWith({
    int? id,
    String? content,
    QuestionType? type,
    String? answer,
    String? analysis,
    Difficulty? difficulty,
    List<String>? tags,
    String? chapter,
    int? createdAt,
    int? updatedAt,
  }) {
    return Question(
      id: id ?? this.id,
      content: content ?? this.content,
      type: type ?? this.type,
      answer: answer ?? this.answer,
      analysis: analysis ?? this.analysis,
      difficulty: difficulty ?? this.difficulty,
      tags: tags ?? this.tags,
      chapter: chapter ?? this.chapter,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap({bool includeId = false}) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return {
      if (includeId && id != null) 'id': id,
      'content': content,
      'type': type.dbValue,
      'answer': answer,
      'analysis': analysis,
      'difficulty': difficulty.dbValue,
      'tags': tags.join(','),
      'chapter': chapter,
      'created_at': createdAt ?? now,
      'updated_at': updatedAt ?? now,
    };
  }

  factory Question.fromMap(Map<String, Object?> map) {
    return Question(
      id: map['id'] as int?,
      content: (map['content'] as String?) ?? '',
      type: QuestionTypeX.fromText((map['type'] as String?) ?? 'single'),
      answer: (map['answer'] as String?) ?? '',
      analysis: (map['analysis'] as String?) ?? '',
      difficulty: DifficultyX.fromText((map['difficulty'] as String?) ?? 'easy'),
      tags: ((map['tags'] as String?) ?? '')
          .split(',')
          .map((tag) => tag.trim())
          .where((tag) => tag.isNotEmpty)
          .toList(),
      chapter: (map['chapter'] as String?) ?? '',
      createdAt: map['created_at'] as int?,
      updatedAt: map['updated_at'] as int?,
    );
  }
}

final _optionPattern = RegExp(r'^([A-Ha-h])[\.、\):：]\s*(.+)$');

String _normalizeText(String value) {
  return value.replaceAll(RegExp(r'\s+'), '').trim().toLowerCase();
}

String _normalizeChoiceSet(String value) {
  final letters = value.toUpperCase().replaceAll(RegExp(r'[^A-H]'), '').split('')..sort();
  return letters.join();
}

String _normalizeTrueFalse(String value) {
  final normalized = value.trim().toLowerCase();
  if (['true', 't', 'yes', 'y', '1', '对', '是', '正确'].contains(normalized)) return 'true';
  if (['false', 'f', 'no', 'n', '0', '错', '否', '错误'].contains(normalized)) return 'false';
  return normalized;
}
