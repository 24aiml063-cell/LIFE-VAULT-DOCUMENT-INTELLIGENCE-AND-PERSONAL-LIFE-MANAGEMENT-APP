import 'package:flutter/material.dart';
import '../models/task_model.dart';
import '../repositories/reminder_repository.dart';

class TaskProvider extends ChangeNotifier {
  final TaskRepository _taskRepo = TaskRepository();
  final LifeManagerRepository _lifeRepo = LifeManagerRepository();

  List<TaskModel> _tasks = [];
  List<ImportantDateModel> _importantDates = [];
  List<NoteModel> _notes = [];
  bool _isLoading = false;

  List<TaskModel> get tasks => _tasks;
  List<ImportantDateModel> get importantDates => _importantDates;
  List<NoteModel> get notes => _notes;
  bool get isLoading => _isLoading;

  List<TaskModel> get pendingTasks =>
      _tasks.where((t) => !t.isCompleted).toList();

  List<TaskModel> get completedTasks =>
      _tasks.where((t) => t.isCompleted).toList();

  List<TaskModel> get overdueTasks =>
      _tasks.where((t) => t.isOverdue).toList();

  List<ImportantDateModel> get upcomingDates =>
      _importantDates.where((d) => d.daysUntilNext <= 30).toList()
        ..sort((a, b) => a.daysUntilNext.compareTo(b.daysUntilNext));

  Future<void> loadAll(int userId) async {
    _isLoading = true;
    notifyListeners();
    try {
      _tasks = await _taskRepo.getTasksByUser(userId);
      _importantDates = await _lifeRepo.getDatesByUser(userId);
      _notes = await _lifeRepo.getNotesByUser(userId);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ─── Tasks ────────────────────────────────────────────────────────────────

  Future<bool> addTask(TaskModel task) async {
    try {
      final id = await _taskRepo.addTask(task);
      _tasks.insert(0, task.copyWith(id: id));
      _sortTasks();
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> updateTask(TaskModel task) async {
    try {
      await _taskRepo.updateTask(task);
      final idx = _tasks.indexWhere((t) => t.id == task.id);
      if (idx != -1) _tasks[idx] = task;
      _sortTasks();
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> toggleTask(TaskModel task) async {
    try {
      final updated = task.copyWith(isCompleted: !task.isCompleted);
      await _taskRepo.updateTask(updated);
      final idx = _tasks.indexWhere((t) => t.id == task.id);
      if (idx != -1) _tasks[idx] = updated;
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> deleteTask(int id) async {
    try {
      await _taskRepo.deleteTask(id);
      _tasks.removeWhere((t) => t.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  void _sortTasks() {
    _tasks.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      return a.priorityOrder.compareTo(b.priorityOrder);
    });
  }

  // ─── Important Dates ─────────────────────────────────────────────────────

  Future<bool> addDate(ImportantDateModel date) async {
    try {
      final id = await _lifeRepo.addDate(date);
      _importantDates.add(date.copyWith(id: id));
      _importantDates.sort((a, b) =>
          a.daysUntilNext.compareTo(b.daysUntilNext));
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> updateDate(ImportantDateModel date) async {
    try {
      await _lifeRepo.updateDate(date);
      final idx = _importantDates.indexWhere((d) => d.id == date.id);
      if (idx != -1) _importantDates[idx] = date;
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> deleteDate(int id) async {
    try {
      await _lifeRepo.deleteDate(id);
      _importantDates.removeWhere((d) => d.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  // ─── Notes ───────────────────────────────────────────────────────────────

  Future<bool> addNote(NoteModel note) async {
    try {
      final id = await _lifeRepo.addNote(note);
      _notes.insert(0, note.copyWith(title: note.title));
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> updateNote(NoteModel note) async {
    try {
      await _lifeRepo.updateNote(note);
      final idx = _notes.indexWhere((n) => n.id == note.id);
      if (idx != -1) _notes[idx] = note;
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> deleteNote(int id) async {
    try {
      await _lifeRepo.deleteNote(id);
      _notes.removeWhere((n) => n.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  void clear() {
    _tasks = [];
    _importantDates = [];
    _notes = [];
    notifyListeners();
  }
}
