import 'package:flutter/material.dart';
import '../models/reminder_model.dart';
import '../repositories/reminder_repository.dart';
import '../services/notification_service.dart';

class ReminderProvider extends ChangeNotifier {
  final ReminderRepository _repo;
  final NotificationService _notificationService;

  ReminderProvider({
    ReminderRepository? reminderRepository,
    NotificationService? notificationService,
  })  : _repo = reminderRepository ?? ReminderRepository(),
        _notificationService =
            notificationService ?? NotificationService.instance;

  List<ReminderModel> _reminders = [];
  bool _isLoading = false;

  List<ReminderModel> get reminders => _reminders;
  bool get isLoading => _isLoading;

  /// Reminders that are in the future and not yet completed.
  List<ReminderModel> get upcoming =>
      _reminders.where((r) => !r.isPast && !r.isCompleted).toList();

  /// Reminders that are past or have been marked completed.
  List<ReminderModel> get history =>
      _reminders.where((r) => r.isPast || r.isCompleted).toList();

  /// First 5 upcoming reminders sorted by remindAt ascending.
  List<ReminderModel> get upcomingFive {
    final sorted = [...upcoming]
      ..sort((a, b) => a.remindAt.compareTo(b.remindAt));
    return sorted.take(5).toList();
  }

  /// All completed reminders (kept for compatibility).
  List<ReminderModel> get completed =>
      _reminders.where((r) => r.isCompleted).toList();

  Future<void> loadReminders(int userId) async {
    _isLoading = true;
    notifyListeners();
    try {
      _reminders = await _repo.getRemindersByUser(userId);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addReminder(ReminderModel reminder) async {
    // Reject reminders with a past remindAt
    if (reminder.remindAt.isBefore(DateTime.now())) {
      return false;
    }
    try {
      final id = await _repo.addReminder(reminder);
      final saved = reminder.copyWith(id: id);
      _reminders.insert(0, saved);
      // Schedule local notification
      await _notificationService.scheduleReminder(saved);
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> updateReminder(ReminderModel reminder) async {
    try {
      final idx = _reminders.indexWhere((r) => r.id == reminder.id);
      final old = idx != -1 ? _reminders[idx] : null;

      await _repo.updateReminder(reminder);
      if (idx != -1) _reminders[idx] = reminder;

      // Cancel old notification; reschedule only if remindAt changed or
      // the reminder was previously scheduled and is still upcoming.
      final remindAtChanged =
          old == null || !old.remindAt.isAtSameMomentAs(reminder.remindAt);

      if (remindAtChanged) {
        await _notificationService.cancelReminder(reminder.id!);
        if (!reminder.isCompleted && !reminder.isPast) {
          await _notificationService.scheduleReminder(reminder);
        }
      }

      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> markCompleted(int id) async {
    try {
      await _repo.markCompleted(id);
      final idx = _reminders.indexWhere((r) => r.id == id);
      if (idx != -1) {
        _reminders[idx] = _reminders[idx].copyWith(isCompleted: true);
      }
      await _notificationService.cancelReminder(id);
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> deleteReminder(int id) async {
    try {
      await _repo.deleteReminder(id);
      _reminders.removeWhere((r) => r.id == id);
      await _notificationService.cancelReminder(id);
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  void clear() {
    _reminders = [];
    notifyListeners();
  }
}
