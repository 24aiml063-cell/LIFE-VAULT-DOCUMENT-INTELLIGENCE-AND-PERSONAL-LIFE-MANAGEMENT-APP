// test/unit/reminder_provider_test.dart
//
// Unit tests for ReminderProvider — Requirements 18.3
//
// Uses hand-written fakes (no build_runner required) to isolate
// ReminderProvider from the real SQLite database and the real
// flutter_local_notifications plugin.

import 'package:flutter_test/flutter_test.dart';
import 'package:life_vault/providers/reminder_provider.dart';
import 'package:life_vault/repositories/reminder_repository.dart';
import 'package:life_vault/services/notification_service.dart';
import 'package:life_vault/models/reminder_model.dart';

// ─── FakeReminderRepository ───────────────────────────────────────────────────

/// In-memory stub of [ReminderRepository].  Does NOT touch SQLite.
class FakeReminderRepository implements ReminderRepository {
  final List<ReminderModel> _store = [];
  int _nextId = 1;

  // Call counters for side-effect assertions
  int addReminderCallCount = 0;
  int updateReminderCallCount = 0;
  int markCompletedCallCount = 0;
  int deleteReminderCallCount = 0;

  ReminderModel? lastAdded;
  int? lastMarkedCompletedId;
  int? lastDeletedId;

  /// Seed a reminder without incrementing call counters.
  void seed(ReminderModel reminder) {
    final id = reminder.id ?? _nextId++;
    _store.add(reminder.copyWith(id: id));
  }

  @override
  Future<int> addReminder(ReminderModel reminder) async {
    addReminderCallCount++;
    lastAdded = reminder;
    final id = _nextId++;
    _store.add(reminder.copyWith(id: id));
    return id;
  }

  @override
  Future<List<ReminderModel>> getRemindersByUser(int userId) async {
    return _store.where((r) => r.userId == userId).toList();
  }

  @override
  Future<List<ReminderModel>> getUpcomingReminders(int userId) async {
    final now = DateTime.now();
    return _store
        .where((r) =>
            r.userId == userId &&
            !r.isCompleted &&
            r.remindAt.isAfter(now))
        .toList();
  }

  @override
  Future<int> updateReminder(ReminderModel reminder) async {
    updateReminderCallCount++;
    final idx = _store.indexWhere((r) => r.id == reminder.id);
    if (idx != -1) {
      _store[idx] = reminder;
      return 1;
    }
    return 0;
  }

  @override
  Future<int> markCompleted(int id) async {
    markCompletedCallCount++;
    lastMarkedCompletedId = id;
    final idx = _store.indexWhere((r) => r.id == id);
    if (idx != -1) {
      _store[idx] = _store[idx].copyWith(isCompleted: true);
      return 1;
    }
    return 0;
  }

  @override
  Future<int> deleteReminder(int id) async {
    deleteReminderCallCount++;
    lastDeletedId = id;
    _store.removeWhere((r) => r.id == id);
    return 1;
  }
}

// ─── FakeNotificationService ──────────────────────────────────────────────────

/// Tracking stub for [NotificationService].  Records every call without
/// touching flutter_local_notifications.
class FakeNotificationService extends NotificationService {
  int scheduleReminderCallCount = 0;
  int cancelReminderCallCount = 0;

  final List<int> scheduledIds = [];
  final List<int> cancelledIds = [];

  FakeNotificationService() : super.forTesting();

  @override
  Future<void> scheduleReminder(ReminderModel reminder) async {
    scheduleReminderCallCount++;
    if (reminder.id != null) scheduledIds.add(reminder.id!);
  }

  @override
  Future<void> cancelReminder(int id) async {
    cancelReminderCallCount++;
    cancelledIds.add(id);
  }

  @override
  Future<void> initialize() async {}

  @override
  Future<void> cancelAll() async {}
}

// ─── Helpers ─────────────────────────────────────────────────────────────────

ReminderModel _makeReminder({
  int? id,
  int userId = 1,
  String title = 'Test Reminder',
  DateTime? remindAt,
  bool isCompleted = false,
}) {
  return ReminderModel(
    id: id,
    userId: userId,
    title: title,
    remindAt: remindAt ?? DateTime.now().add(const Duration(hours: 1)),
    isCompleted: isCompleted,
  );
}

Future<_TestFixture> _buildProvider() async {
  final repo = FakeReminderRepository();
  final notif = FakeNotificationService();
  final provider = ReminderProvider(
    reminderRepository: repo,
    notificationService: notif,
  );
  return _TestFixture(repo: repo, notif: notif, provider: provider);
}

class _TestFixture {
  final FakeReminderRepository repo;
  final FakeNotificationService notif;
  final ReminderProvider provider;

  const _TestFixture({
    required this.repo,
    required this.notif,
    required this.provider,
  });
}

// ─── Tests ────────────────────────────────────────────────────────────────────

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // ── addReminder (future date) ─────────────────────────────────────────────

  group('ReminderProvider.addReminder — future date', () {
    test('calls NotificationService.scheduleReminder exactly once', () async {
      final f = await _buildProvider();
      await f.provider.loadReminders(1);

      final reminder = _makeReminder(
        userId: 1,
        remindAt: DateTime.now().add(const Duration(hours: 2)),
      );
      final success = await f.provider.addReminder(reminder);

      expect(success, isTrue);
      expect(f.notif.scheduleReminderCallCount, 1);
    });

    test('adds reminder to in-memory list', () async {
      final f = await _buildProvider();
      await f.provider.loadReminders(1);

      final reminder = _makeReminder(userId: 1, title: 'Future Reminder');
      await f.provider.addReminder(reminder);

      expect(
        f.provider.reminders.any((r) => r.title == 'Future Reminder'),
        isTrue,
      );
    });

    test('persists reminder to repository', () async {
      final f = await _buildProvider();
      await f.provider.loadReminders(1);

      await f.provider.addReminder(_makeReminder(userId: 1));

      expect(f.repo.addReminderCallCount, 1);
    });

    test('assigns id from repository to in-memory item', () async {
      final f = await _buildProvider();
      await f.provider.loadReminders(1);

      await f.provider.addReminder(_makeReminder(userId: 1, title: 'IDed'));

      final saved = f.provider.reminders.first;
      expect(saved.id, isNotNull);
    });

    test('schedules notification with the saved (id-assigned) reminder',
        () async {
      final f = await _buildProvider();
      await f.provider.loadReminders(1);

      await f.provider.addReminder(_makeReminder(userId: 1));

      // The scheduled id must match the repository-assigned id
      expect(f.notif.scheduledIds.length, 1);
      expect(f.notif.scheduledIds.first, isNotNull);
    });
  });

  // ── markCompleted ─────────────────────────────────────────────────────────

  group('ReminderProvider.markCompleted', () {
    test('calls NotificationService.cancelReminder exactly once', () async {
      final f = await _buildProvider();
      f.repo.seed(_makeReminder(id: 10, userId: 1));
      await f.provider.loadReminders(1);

      final success = await f.provider.markCompleted(10);

      expect(success, isTrue);
      expect(f.notif.cancelReminderCallCount, 1);
      expect(f.notif.cancelledIds, contains(10));
    });

    test('marks reminder as completed in in-memory list', () async {
      final f = await _buildProvider();
      f.repo.seed(_makeReminder(id: 10, userId: 1, title: 'To Complete'));
      await f.provider.loadReminders(1);

      await f.provider.markCompleted(10);

      final reminder = f.provider.reminders.firstWhere((r) => r.id == 10);
      expect(reminder.isCompleted, isTrue);
    });

    test('calls markCompleted on repository', () async {
      final f = await _buildProvider();
      f.repo.seed(_makeReminder(id: 10, userId: 1));
      await f.provider.loadReminders(1);

      await f.provider.markCompleted(10);

      expect(f.repo.markCompletedCallCount, 1);
      expect(f.repo.lastMarkedCompletedId, 10);
    });

    test('cancelled notification id matches the reminder id', () async {
      final f = await _buildProvider();
      f.repo.seed(_makeReminder(id: 42, userId: 1));
      await f.provider.loadReminders(1);

      await f.provider.markCompleted(42);

      expect(f.notif.cancelledIds, contains(42));
    });

    test('marking one reminder does not cancel others', () async {
      final f = await _buildProvider();
      f.repo.seed(_makeReminder(id: 1, userId: 1, title: 'First'));
      f.repo.seed(_makeReminder(id: 2, userId: 1, title: 'Second'));
      await f.provider.loadReminders(1);

      await f.provider.markCompleted(1);

      expect(f.notif.cancelReminderCallCount, 1);
      expect(f.notif.cancelledIds, [1]);
      expect(f.notif.cancelledIds, isNot(contains(2)));
    });
  });

  // ── deleteReminder ────────────────────────────────────────────────────────

  group('ReminderProvider.deleteReminder', () {
    test('calls NotificationService.cancelReminder exactly once', () async {
      final f = await _buildProvider();
      f.repo.seed(_makeReminder(id: 5, userId: 1));
      await f.provider.loadReminders(1);

      final success = await f.provider.deleteReminder(5);

      expect(success, isTrue);
      expect(f.notif.cancelReminderCallCount, 1);
      expect(f.notif.cancelledIds, contains(5));
    });

    test('removes reminder from in-memory list', () async {
      final f = await _buildProvider();
      f.repo.seed(_makeReminder(id: 5, userId: 1, title: 'To Delete'));
      f.repo.seed(_makeReminder(id: 6, userId: 1, title: 'Keep Me'));
      await f.provider.loadReminders(1);
      expect(f.provider.reminders.length, 2);

      await f.provider.deleteReminder(5);

      expect(f.provider.reminders.length, 1);
      expect(
          f.provider.reminders.any((r) => r.id == 5), isFalse);
    });

    test('calls deleteReminder on repository', () async {
      final f = await _buildProvider();
      f.repo.seed(_makeReminder(id: 5, userId: 1));
      await f.provider.loadReminders(1);

      await f.provider.deleteReminder(5);

      expect(f.repo.deleteReminderCallCount, 1);
      expect(f.repo.lastDeletedId, 5);
    });
  });

  // ── past remindAt — validation ────────────────────────────────────────────

  group('ReminderProvider.addReminder — past remindAt', () {
    test('returns false for a past remindAt', () async {
      final f = await _buildProvider();
      await f.provider.loadReminders(1);

      final pastReminder = _makeReminder(
        userId: 1,
        remindAt: DateTime.now().subtract(const Duration(minutes: 1)),
      );
      final success = await f.provider.addReminder(pastReminder);

      expect(success, isFalse);
    });

    test('does NOT call repository addReminder for a past remindAt', () async {
      final f = await _buildProvider();
      await f.provider.loadReminders(1);

      final pastReminder = _makeReminder(
        userId: 1,
        remindAt: DateTime.now().subtract(const Duration(days: 1)),
      );
      await f.provider.addReminder(pastReminder);

      expect(f.repo.addReminderCallCount, 0);
    });

    test('does NOT call scheduleReminder for a past remindAt', () async {
      final f = await _buildProvider();
      await f.provider.loadReminders(1);

      final pastReminder = _makeReminder(
        userId: 1,
        remindAt: DateTime.now().subtract(const Duration(hours: 3)),
      );
      await f.provider.addReminder(pastReminder);

      expect(f.notif.scheduleReminderCallCount, 0);
    });

    test('does NOT add a past reminder to the in-memory list', () async {
      final f = await _buildProvider();
      await f.provider.loadReminders(1);

      await f.provider.addReminder(
        _makeReminder(
          userId: 1,
          remindAt: DateTime.now().subtract(const Duration(minutes: 30)),
        ),
      );

      expect(f.provider.reminders, isEmpty);
    });

    test('future and past reminder: only future one is persisted', () async {
      final f = await _buildProvider();
      await f.provider.loadReminders(1);

      await f.provider.addReminder(
        _makeReminder(
          userId: 1,
          title: 'Past',
          remindAt: DateTime.now().subtract(const Duration(hours: 1)),
        ),
      );
      await f.provider.addReminder(
        _makeReminder(
          userId: 1,
          title: 'Future',
          remindAt: DateTime.now().add(const Duration(hours: 1)),
        ),
      );

      expect(f.repo.addReminderCallCount, 1);
      expect(f.notif.scheduleReminderCallCount, 1);
      expect(f.provider.reminders.length, 1);
      expect(f.provider.reminders.first.title, 'Future');
    });
  });

  // ── upcoming list ─────────────────────────────────────────────────────────

  group('ReminderProvider.upcoming', () {
    test('only shows future, incomplete reminders', () async {
      final f = await _buildProvider();
      final now = DateTime.now();

      f.repo.seed(_makeReminder(
        id: 1,
        userId: 1,
        title: 'Future',
        remindAt: now.add(const Duration(hours: 1)),
      ));
      f.repo.seed(_makeReminder(
        id: 2,
        userId: 1,
        title: 'Past',
        remindAt: now.subtract(const Duration(hours: 1)),
      ));
      f.repo.seed(_makeReminder(
        id: 3,
        userId: 1,
        title: 'Completed',
        remindAt: now.add(const Duration(hours: 2)),
        isCompleted: true,
      ));

      await f.provider.loadReminders(1);

      final upcoming = f.provider.upcoming;
      expect(upcoming.length, 1);
      expect(upcoming.first.title, 'Future');
    });

    test('returns empty when all reminders are past or completed', () async {
      final f = await _buildProvider();
      final now = DateTime.now();

      f.repo.seed(_makeReminder(
        id: 1,
        userId: 1,
        remindAt: now.subtract(const Duration(hours: 1)),
      ));
      f.repo.seed(_makeReminder(
        id: 2,
        userId: 1,
        remindAt: now.add(const Duration(hours: 1)),
        isCompleted: true,
      ));

      await f.provider.loadReminders(1);

      expect(f.provider.upcoming, isEmpty);
    });

    test('returns empty when there are no reminders', () async {
      final f = await _buildProvider();
      await f.provider.loadReminders(1);
      expect(f.provider.upcoming, isEmpty);
    });
  });

  // ── history list ──────────────────────────────────────────────────────────

  group('ReminderProvider.history', () {
    test('shows completed and past reminders', () async {
      final f = await _buildProvider();
      final now = DateTime.now();

      f.repo.seed(_makeReminder(
        id: 1,
        userId: 1,
        title: 'Future',
        remindAt: now.add(const Duration(hours: 1)),
      ));
      f.repo.seed(_makeReminder(
        id: 2,
        userId: 1,
        title: 'Past',
        remindAt: now.subtract(const Duration(hours: 1)),
      ));
      f.repo.seed(_makeReminder(
        id: 3,
        userId: 1,
        title: 'Completed',
        remindAt: now.add(const Duration(hours: 2)),
        isCompleted: true,
      ));

      await f.provider.loadReminders(1);

      final history = f.provider.history;
      expect(history.length, 2);
      final titles = history.map((r) => r.title).toList();
      expect(titles, containsAll(['Past', 'Completed']));
      expect(titles, isNot(contains('Future')));
    });

    test('returns empty when all reminders are future and incomplete', () async {
      final f = await _buildProvider();
      final now = DateTime.now();

      f.repo.seed(_makeReminder(
        id: 1,
        userId: 1,
        remindAt: now.add(const Duration(hours: 1)),
      ));
      f.repo.seed(_makeReminder(
        id: 2,
        userId: 1,
        remindAt: now.add(const Duration(hours: 2)),
      ));

      await f.provider.loadReminders(1);

      expect(f.provider.history, isEmpty);
    });

    test('upcoming and history are disjoint (no overlap)', () async {
      final f = await _buildProvider();
      final now = DateTime.now();

      f.repo.seed(_makeReminder(
        id: 1,
        userId: 1,
        title: 'A',
        remindAt: now.add(const Duration(hours: 1)),
      ));
      f.repo.seed(_makeReminder(
        id: 2,
        userId: 1,
        title: 'B',
        remindAt: now.subtract(const Duration(hours: 1)),
      ));
      f.repo.seed(_makeReminder(
        id: 3,
        userId: 1,
        title: 'C',
        remindAt: now.add(const Duration(hours: 2)),
        isCompleted: true,
      ));

      await f.provider.loadReminders(1);

      final upcomingIds = f.provider.upcoming.map((r) => r.id).toSet();
      final historyIds = f.provider.history.map((r) => r.id).toSet();
      expect(upcomingIds.intersection(historyIds), isEmpty);
    });
  });
}
