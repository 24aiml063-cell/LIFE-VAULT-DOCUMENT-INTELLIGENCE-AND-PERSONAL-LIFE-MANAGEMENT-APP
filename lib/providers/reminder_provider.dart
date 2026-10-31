import 'package:flutter/material.dart';
import '../models/reminder_model.dart';
import '../repositories/reminder_repository.dart';
import '../services/notification_service.dart';

class ReminderProvider extends ChangeNotifier {
  final ReminderRepository _repo = ReminderRepository();

  List<ReminderModel> _reminders = [];
  bool _isLoading = false;

  List<ReminderModel> get reminders => _reminders;
  bool get isLoading => _isLoading;

  List<ReminderModel> get upcoming =>
      _reminders.where((r) => r.isUpcoming).toList();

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
    try {
      final id = await _repo.addReminder(reminder);
      final saved = reminder.copyWith(id: id);
      _reminders.insert(0, saved);
      // Schedule local notification
      await NotificationService.instance.scheduleReminder(saved);
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> updateReminder(ReminderModel reminder) async {
    try {
      await _repo.updateReminder(reminder);
      final idx = _reminders.indexWhere((r) => r.id == reminder.id);
      if (idx != -1) _reminders[idx] = reminder;
      // Reschedule notification
      await NotificationService.instance.cancelReminder(reminder.id!);
      if (!reminder.isCompleted) {
        await NotificationService.instance.scheduleReminder(reminder);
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
      await NotificationService.instance.cancelReminder(id);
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
      await NotificationService.instance.cancelReminder(id);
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
