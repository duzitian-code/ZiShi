import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final dbPath = await getDatabasesPath();
    _database = await openDatabase(
      p.join(dbPath, 'zhishi.db'),
      version: 1,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _create,
    );
    return _database!;
  }

  Future<void> _create(Database db, int version) async {
    await db.execute('''
      CREATE TABLE questions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        content TEXT NOT NULL,
        type TEXT NOT NULL,
        answer TEXT NOT NULL,
        analysis TEXT,
        difficulty TEXT,
        tags TEXT,
        chapter TEXT,
        created_at INTEGER,
        updated_at INTEGER
      );
    ''');

    await db.execute('''
      CREATE TABLE study_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        question_id INTEGER NOT NULL,
        is_correct INTEGER NOT NULL,
        selected_answer TEXT,
        answer_time INTEGER,
        mode TEXT,
        created_at INTEGER NOT NULL,
        FOREIGN KEY(question_id) REFERENCES questions(id) ON DELETE CASCADE
      );
    ''');

    await db.execute('''
      CREATE TABLE wrong_questions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        question_id INTEGER NOT NULL UNIQUE,
        wrong_count INTEGER DEFAULT 1,
        last_wrong_at INTEGER,
        mastered INTEGER DEFAULT 0,
        review_at INTEGER,
        FOREIGN KEY(question_id) REFERENCES questions(id) ON DELETE CASCADE
      );
    ''');

    await db.execute('''
      CREATE TABLE daily_stats (
        date TEXT PRIMARY KEY,
        question_count INTEGER NOT NULL,
        correct_count INTEGER NOT NULL,
        duration_seconds INTEGER NOT NULL
      );
    ''');

    await db.execute('CREATE INDEX idx_questions_difficulty ON questions(difficulty);');
    await db.execute('CREATE INDEX idx_questions_chapter ON questions(chapter);');
    await db.execute('CREATE INDEX idx_records_created_at ON study_records(created_at);');
  }
}
