import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../core/constants/app_constants.dart';

/// Singleton SQLite database for LifeVault.
class AppDatabase {
  AppDatabase._internal();
  static final AppDatabase instance = AppDatabase._internal();

  Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, AppConstants.dbName);

    return openDatabase(
      path,
      version: AppConstants.dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute(_createUsersTable);
    await db.execute(_createDocumentsTable);
    await db.execute(_createRemindersTable);
    await db.execute(_createTasksTable);
    await db.execute(_createImportantDatesTable);
    await db.execute(_createNotesTable);
    await _createIndexes(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Future migrations go here
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_documents_user ON documents(user_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_documents_category ON documents(category)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_documents_expiry ON documents(expiry_date)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_reminders_user ON reminders(user_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_tasks_user ON tasks(user_id)',
    );
  }

  // ─── Table Definitions ────────────────────────────────────────────────────

  static const String _createUsersTable = '''
    CREATE TABLE IF NOT EXISTS users (
      id              INTEGER PRIMARY KEY AUTOINCREMENT,
      name            TEXT    NOT NULL,
      email           TEXT    NOT NULL UNIQUE,
      password_hash   TEXT    NOT NULL,
      photo_path      TEXT,
      phone           TEXT,
      address         TEXT,
      created_at      TEXT    NOT NULL
    )
  ''';

  static const String _createDocumentsTable = '''
    CREATE TABLE IF NOT EXISTS documents (
      id              INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id         INTEGER NOT NULL,
      name            TEXT    NOT NULL,
      category        TEXT    NOT NULL,
      description     TEXT,
      file_path       TEXT,
      file_type       TEXT,
      issue_date      TEXT,
      expiry_date     TEXT,
      date_added      TEXT    NOT NULL,
      tags            TEXT,
      is_deleted      INTEGER NOT NULL DEFAULT 0,
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    )
  ''';

  static const String _createRemindersTable = '''
    CREATE TABLE IF NOT EXISTS reminders (
      id              INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id         INTEGER NOT NULL,
      document_id     INTEGER,
      title           TEXT    NOT NULL,
      notes           TEXT,
      remind_at       TEXT    NOT NULL,
      is_completed    INTEGER NOT NULL DEFAULT 0,
      reminder_type   TEXT    NOT NULL DEFAULT 'custom',
      created_at      TEXT    NOT NULL,
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
      FOREIGN KEY (document_id) REFERENCES documents(id) ON DELETE SET NULL
    )
  ''';

  static const String _createTasksTable = '''
    CREATE TABLE IF NOT EXISTS tasks (
      id              INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id         INTEGER NOT NULL,
      title           TEXT    NOT NULL,
      description     TEXT,
      deadline        TEXT,
      priority        TEXT    NOT NULL DEFAULT 'Medium',
      is_completed    INTEGER NOT NULL DEFAULT 0,
      created_at      TEXT    NOT NULL,
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    )
  ''';

  static const String _createImportantDatesTable = '''
    CREATE TABLE IF NOT EXISTS important_dates (
      id                    INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id               INTEGER NOT NULL,
      title                 TEXT    NOT NULL,
      type                  TEXT    NOT NULL,
      date                  TEXT    NOT NULL,
      notes                 TEXT,
      is_recurring_annually INTEGER NOT NULL DEFAULT 1,
      created_at            TEXT    NOT NULL,
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    )
  ''';

  static const String _createNotesTable = '''
    CREATE TABLE IF NOT EXISTS notes (
      id          INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id     INTEGER NOT NULL,
      title       TEXT    NOT NULL,
      content     TEXT    NOT NULL,
      created_at  TEXT    NOT NULL,
      updated_at  TEXT    NOT NULL,
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    )
  ''';

  // ─── Generic CRUD helpers ─────────────────────────────────────────────────

  Future<int> insert(String table, Map<String, dynamic> values) async {
    final db = await database;
    return db.insert(
      table,
      values,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> query(
    String table, {
    String? where,
    List<dynamic>? whereArgs,
    String? orderBy,
    int? limit,
  }) async {
    final db = await database;
    return db.query(
      table,
      where: where,
      whereArgs: whereArgs,
      orderBy: orderBy,
      limit: limit,
    );
  }

  Future<int> update(
    String table,
    Map<String, dynamic> values, {
    required String where,
    required List<dynamic> whereArgs,
  }) async {
    final db = await database;
    return db.update(table, values, where: where, whereArgs: whereArgs);
  }

  Future<int> delete(
    String table, {
    required String where,
    required List<dynamic> whereArgs,
  }) async {
    final db = await database;
    return db.delete(table, where: where, whereArgs: whereArgs);
  }

  Future<List<Map<String, dynamic>>> rawQuery(
    String sql, [
    List<dynamic>? args,
  ]) async {
    final db = await database;
    return db.rawQuery(sql, args);
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
