import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart';

import '../data/app_database.dart';
import '../models/practice_mode.dart';
import '../models/question.dart';
import '../models/study_stats.dart';
import '../models/wrong_question.dart';

class WrongQuestionDetail {
  const WrongQuestionDetail({required this.question, required this.entry});

  final Question question;
  final WrongQuestionEntry entry;
}

class QuestionRepository {
  QuestionRepository._();

  static final QuestionRepository instance = QuestionRepository._();

  Future<List<Question>> getQuestions({
    String? query,
    Difficulty? difficulty,
    String? tag,
    String? chapter,
    int? limit,
    int? offset,
  }) async {
    final db = await AppDatabase.instance.database;
    final where = <String>[];
    final args = <Object?>[];

    if (query != null && query.trim().isNotEmpty) {
      where.add('(content LIKE ? OR answer LIKE ? OR analysis LIKE ?)');
      final keyword = '%${query.trim()}%';
      args.addAll([keyword, keyword, keyword]);
    }
    if (difficulty != null) {
      where.add('difficulty = ?');
      args.add(difficulty.dbValue);
    }
    if (tag != null && tag.trim().isNotEmpty) {
      where.add('tags LIKE ?');
      args.add('%${tag.trim()}%');
    }
    if (chapter != null && chapter.trim().isNotEmpty) {
      where.add('chapter = ?');
      args.add(chapter.trim());
    }

    final rows = await db.query(
      'questions',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args,
      orderBy: 'id ASC',
      limit: limit,
      offset: offset,
    );
    return rows.map(Question.fromMap).toList();
  }

  Future<List<String>> getTags() async {
    final questions = await getQuestions();
    return questions.expand((question) => question.tags).toSet().toList()..sort();
  }

  Future<List<String>> getChapters() async {
    final db = await AppDatabase.instance.database;
    final rows = await db.rawQuery('''
      SELECT DISTINCT chapter FROM questions
      WHERE chapter IS NOT NULL AND chapter != ''
      ORDER BY chapter ASC
    ''');
    return rows.map((row) => row['chapter'] as String).toList();
  }

  Future<int> insertQuestion(Question question) async {
    final db = await AppDatabase.instance.database;
    return db.insert('questions', question.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> insertQuestions(List<Question> questions) async {
    if (questions.isEmpty) return;
    final db = await AppDatabase.instance.database;
    await db.transaction((txn) async {
      for (final question in questions) {
        await txn.insert('questions', question.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<int> updateQuestion(Question question) async {
    final db = await AppDatabase.instance.database;
    return db.update(
      'questions',
      question.copyWith(updatedAt: DateTime.now().millisecondsSinceEpoch).toMap(),
      where: 'id = ?',
      whereArgs: [question.id],
    );
  }

  Future<int> deleteQuestion(int id) async {
    final db = await AppDatabase.instance.database;
    return db.delete('questions', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> countQuestions() async {
    final db = await AppDatabase.instance.database;
    final result = await db.rawQuery('SELECT COUNT(*) AS count FROM questions');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<List<Question>> getPracticeQuestions(PracticeMode mode, int limit) async {
    final db = await AppDatabase.instance.database;
    if (mode == PracticeMode.random || mode == PracticeMode.exam) {
      final rows = await db.query('questions', orderBy: 'RANDOM()', limit: limit);
      return rows.map(Question.fromMap).toList();
    }
    if (mode == PracticeMode.wrong) {
      final rows = await db.rawQuery('''
        SELECT q.* FROM wrong_questions w
        JOIN questions q ON q.id = w.question_id
        WHERE w.mastered = 0
        ORDER BY w.review_at ASC, w.last_wrong_at DESC
        LIMIT ?
      ''', [limit]);
      return rows.map(Question.fromMap).toList();
    }
    final rows = await db.query('questions', orderBy: 'id ASC', limit: limit);
    return rows.map(Question.fromMap).toList();
  }

  /// Persists one answer inside a transaction so the raw record, daily aggregate,
  /// and wrong-question state always move together.
  Future<void> recordAnswer({
    required Question question,
    required String selectedAnswer,
    required bool isCorrect,
    required int durationSeconds,
    required PracticeMode mode,
  }) async {
    final db = await AppDatabase.instance.database;
    final now = DateTime.now();
    final nowMillis = now.millisecondsSinceEpoch;
    final dateKey = DateFormat('yyyy-MM-dd').format(now);

    await db.transaction((txn) async {
      await txn.insert('study_records', {
        'question_id': question.id,
        'is_correct': isCorrect ? 1 : 0,
        'selected_answer': selectedAnswer,
        'answer_time': durationSeconds,
        'mode': mode.dbValue,
        'created_at': nowMillis,
      });

      await txn.rawInsert('''
        INSERT INTO daily_stats(date, question_count, correct_count, duration_seconds)
        VALUES(?, 1, ?, ?)
        ON CONFLICT(date) DO UPDATE SET
          question_count = question_count + 1,
          correct_count = correct_count + excluded.correct_count,
          duration_seconds = duration_seconds + excluded.duration_seconds
      ''', [dateKey, isCorrect ? 1 : 0, durationSeconds]);

      if (!isCorrect && question.id != null) {
        await txn.rawInsert('''
          INSERT INTO wrong_questions(question_id, wrong_count, last_wrong_at, mastered, review_at)
          VALUES(?, 1, ?, 0, ?)
          ON CONFLICT(question_id) DO UPDATE SET
            mastered = 0,
            wrong_count = wrong_count + 1,
            last_wrong_at = excluded.last_wrong_at,
            review_at = excluded.review_at
        ''', [
          question.id,
          nowMillis,
          now.add(const Duration(days: 1)).millisecondsSinceEpoch,
        ]);
      }
    });
  }

  Future<List<WrongQuestionDetail>> getWrongQuestions({WrongStatus? status}) async {
    final db = await AppDatabase.instance.database;
    final rows = await db.rawQuery('''
      SELECT q.*, w.question_id, w.mastered, w.wrong_count, w.last_wrong_at, w.review_at
      FROM wrong_questions w
      JOIN questions q ON q.id = w.question_id
      ${status == null ? '' : 'WHERE w.mastered = ?'}
      ORDER BY w.mastered ASC, w.review_at ASC, w.last_wrong_at DESC
    ''', status == null ? [] : [status == WrongStatus.mastered ? 1 : 0]);

    return rows.map((row) {
      return WrongQuestionDetail(
        question: Question.fromMap(row),
        entry: WrongQuestionEntry.fromMap(row),
      );
    }).toList();
  }

  Future<void> updateWrongStatus(int questionId, WrongStatus status) async {
    final db = await AppDatabase.instance.database;
    await db.update(
      'wrong_questions',
      {'mastered': status == WrongStatus.mastered ? 1 : 0},
      where: 'question_id = ?',
      whereArgs: [questionId],
    );
  }

  Future<void> deleteWrongQuestion(int questionId) async {
    final db = await AppDatabase.instance.database;
    await db.delete('wrong_questions', where: 'question_id = ?', whereArgs: [questionId]);
  }

  Future<StudySummary> getStudySummary() async {
    final db = await AppDatabase.instance.database;
    final todayKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final todayRows = await db.query('daily_stats', where: 'date = ?', whereArgs: [todayKey], limit: 1);
    final today = todayRows.isEmpty
        ? DailyStat(date: todayKey, questionCount: 0, correctCount: 0, durationSeconds: 0)
        : DailyStat.fromMap(todayRows.first);

    final totalRows = await db.rawQuery('''
      SELECT
        COALESCE(SUM(question_count), 0) AS question_count,
        COALESCE(SUM(correct_count), 0) AS correct_count,
        COALESCE(SUM(duration_seconds), 0) AS duration_seconds
      FROM daily_stats
    ''');
    final total = totalRows.first;

    final trendRows = await db.query('daily_stats', orderBy: 'date DESC', limit: 7);
    final dailyStats = trendRows.map(DailyStat.fromMap).toList().reversed.toList();

    final wrongDifficultyRows = await db.rawQuery('''
      SELECT q.difficulty AS label, COUNT(*) AS count
      FROM wrong_questions w
      JOIN questions q ON q.id = w.question_id
      GROUP BY q.difficulty
      ORDER BY count DESC
    ''');

    final wrongChapterRows = await db.rawQuery('''
      SELECT COALESCE(NULLIF(q.chapter, ''), '未分类') AS label, COUNT(*) AS count
      FROM wrong_questions w
      JOIN questions q ON q.id = w.question_id
      GROUP BY label
      ORDER BY count DESC
      LIMIT 8
    ''');

    return StudySummary(
      today: today,
      totalQuestionCount: (total['question_count'] as int?) ?? 0,
      totalCorrectCount: (total['correct_count'] as int?) ?? 0,
      totalDurationSeconds: (total['duration_seconds'] as int?) ?? 0,
      dailyStats: dailyStats,
      wrongByDifficulty: wrongDifficultyRows
          .map((row) => DistributionItem(label: _difficultyLabel(row['label'] as String? ?? ''), count: row['count'] as int))
          .toList(),
      wrongByChapter: wrongChapterRows
          .map((row) => DistributionItem(label: row['label'] as String, count: row['count'] as int))
          .toList(),
    );
  }

  Future<Map<String, Object?>> exportBackupData() async {
    final db = await AppDatabase.instance.database;
    return {
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'questions': await db.query('questions', orderBy: 'id ASC'),
      'study_records': await db.query('study_records', orderBy: 'id ASC'),
      'wrong_questions': await db.query('wrong_questions', orderBy: 'question_id ASC'),
      'daily_stats': await db.query('daily_stats', orderBy: 'date ASC'),
    };
  }

  /// Restores a full local backup by clearing dependent tables first, then
  /// re-inserting rows in foreign-key order inside a single transaction.
  Future<void> restoreBackupData(Map<String, dynamic> data) async {
    final db = await AppDatabase.instance.database;
    final tables = ['study_records', 'wrong_questions', 'daily_stats', 'questions'];
    await db.transaction((txn) async {
      for (final table in tables) {
        await txn.delete(table);
      }
      await _insertRawList(txn, 'questions', data['questions']);
      await _insertRawList(txn, 'study_records', data['study_records'] ?? data['practice_records']);
      await _insertRawList(txn, 'wrong_questions', data['wrong_questions']);
      await _insertRawList(txn, 'daily_stats', data['daily_stats']);
    });
  }

  Future<void> _insertRawList(Transaction txn, String table, Object? value) async {
    if (value is! List) return;
    for (final item in value) {
      if (item is Map) {
        await txn.insert(table, Map<String, Object?>.from(item), conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }
  }
}

String _difficultyLabel(String value) {
  return switch (DifficultyX.fromText(value)) {
    Difficulty.easy => '简单',
    Difficulty.medium => '中等',
    Difficulty.hard => '困难',
  };
}
