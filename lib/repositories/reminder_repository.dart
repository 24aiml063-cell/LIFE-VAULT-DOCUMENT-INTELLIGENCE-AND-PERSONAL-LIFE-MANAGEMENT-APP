import '../database/app_database.dart';
import '../models/reminder_model.dart';
import '../models/task_model.dart';

class ReminderRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<int> addReminder(ReminderModel reminder) async {
    return _db.insert('reminders', reminder.toMap());
  }

  Future<List<ReminderModel>> getRemindersByUser(int userId) async {
    final maps = await _db.query(
      'reminders',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'remind_at ASC',
    );
    return maps.map(ReminderModel.fromMap).toList();
  }

  Future<List<ReminderModel>> getUpcomingReminders(int userId) async {
    final now = DateTime.now().toIso8601String();
    final maps = await _db.rawQuery(
      '''
      SELECT * FROM reminders
      WHERE user_id = ? AND is_completed = 0 AND remind_at >= ?
      ORDER BY remind_at ASC
      LIMIT 10
      ''',
      [userId, now],
    );
    return maps.map(ReminderModel.fromMap).toList();
  }

  Future<int> updateReminder(ReminderModel reminder) async {
    return _db.update(
      'reminders',
      reminder.toMap(),
      where: 'id = ?',
      whereArgs: [reminder.id],
    );
  }

  Future<int> markCompleted(int id) async {
    return _db.update(
      'reminders',
      {'is_completed': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteReminder(int id) async {
    return _db.delete('reminders', where: 'id = ?', whereArgs: [id]);
  }
}

class TaskRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<int> addTask(TaskModel task) async {
    return _db.insert('tasks', task.toMap());
  }

  Future<List<TaskModel>> getTasksByUser(int userId) async {
    final maps = await _db.query(
      'tasks',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'is_completed ASC, deadline ASC, created_at DESC',
    );
    return maps.map(TaskModel.fromMap).toList();
  }

  Future<List<TaskModel>> getPendingTasks(int userId) async {
    final maps = await _db.query(
      'tasks',
      where: 'user_id = ? AND is_completed = 0',
      whereArgs: [userId],
      orderBy: 'deadline ASC, created_at DESC',
    );
    return maps.map(TaskModel.fromMap).toList();
  }

  Future<int> updateTask(TaskModel task) async {
    return _db.update(
      'tasks',
      task.toMap(),
      where: 'id = ?',
      whereArgs: [task.id],
    );
  }

  Future<int> toggleComplete(TaskModel task) async {
    return updateTask(task.copyWith(isCompleted: !task.isCompleted));
  }

  Future<int> deleteTask(int id) async {
    return _db.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }
}

class LifeManagerRepository {
  final AppDatabase _db = AppDatabase.instance;

  // ─── Important Dates ─────────────────────────────────────────────────────

  Future<int> addDate(ImportantDateModel date) async {
    return _db.insert('important_dates', date.toMap());
  }

  Future<List<ImportantDateModel>> getDatesByUser(int userId) async {
    final maps = await _db.query(
      'important_dates',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'date ASC',
    );
    return maps.map(ImportantDateModel.fromMap).toList();
  }

  Future<int> updateDate(ImportantDateModel date) async {
    return _db.update(
      'important_dates',
      date.toMap(),
      where: 'id = ?',
      whereArgs: [date.id],
    );
  }

  Future<int> deleteDate(int id) async {
    return _db.delete('important_dates', where: 'id = ?', whereArgs: [id]);
  }

  // ─── Notes ───────────────────────────────────────────────────────────────

  Future<int> addNote(NoteModel note) async {
    return _db.insert('notes', note.toMap());
  }

  Future<List<NoteModel>> getNotesByUser(int userId) async {
    final maps = await _db.query(
      'notes',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'updated_at DESC',
    );
    return maps.map(NoteModel.fromMap).toList();
  }

  Future<int> updateNote(NoteModel note) async {
    return _db.update(
      'notes',
      note.toMap(),
      where: 'id = ?',
      whereArgs: [note.id],
    );
  }

  Future<int> deleteNote(int id) async {
    return _db.delete('notes', where: 'id = ?', whereArgs: [id]);
  }
}
