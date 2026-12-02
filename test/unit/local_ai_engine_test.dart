// test/unit/local_ai_engine_test.dart
//
// Unit tests for LocalAIEngine — Requirements 18.5
//
// Tests the deterministic keyword-based local AI engine that answers common
// queries without any network call.  Every response must set source == AISource.local.

import 'package:flutter_test/flutter_test.dart';
import 'package:life_vault/services/ai_service.dart';
import 'package:life_vault/models/document_model.dart';
import 'package:life_vault/models/reminder_model.dart';
import 'package:life_vault/models/task_model.dart';

// ─── Helpers ─────────────────────────────────────────────────────────────────

/// Builds a minimal [DocumentModel] for test use.
DocumentModel _doc({
  required String name,
  String category = 'Identity Documents',
  DateTime? expiryDate,
  String? description,
}) {
  return DocumentModel(
    userId: 1,
    name: name,
    category: category,
    description: description,
    expiryDate: expiryDate,
    dateAdded: DateTime(2024, 1, 1),
  );
}

/// Builds a minimal [ReminderModel] for test use.
ReminderModel _reminder({
  required String title,
  required DateTime remindAt,
  bool isCompleted = false,
}) {
  return ReminderModel(
    userId: 1,
    title: title,
    remindAt: remindAt,
    isCompleted: isCompleted,
  );
}

/// Builds a minimal [TaskModel] for test use.
TaskModel _task({
  required String title,
  bool isCompleted = false,
  String priority = 'Medium',
  DateTime? deadline,
}) {
  return TaskModel(
    userId: 1,
    title: title,
    isCompleted: isCompleted,
    priority: priority,
    deadline: deadline,
  );
}

/// Convenience — empty [AIContext].
AIContext _emptyContext() =>
    const AIContext(documents: [], reminders: [], tasks: []);

// ─── Tests ────────────────────────────────────────────────────────────────────

void main() {
  final engine = LocalAIEngine();
  final now = DateTime.now();

  // ── All responses must carry AISource.local ───────────────────────────────

  group('LocalAIEngine — source is always AISource.local', () {
    test('source is local for document count query', () {
      final response = engine.query('how many documents do I have?', _emptyContext());
      expect(response.source, AISource.local);
    });

    test('source is local for expiring soon query', () {
      final response = engine.query('expiring soon', _emptyContext());
      expect(response.source, AISource.local);
    });

    test('source is local for expired query', () {
      final response = engine.query('show expired documents', _emptyContext());
      expect(response.source, AISource.local);
    });

    test('source is local for pending tasks query', () {
      final response = engine.query('pending tasks', _emptyContext());
      expect(response.source, AISource.local);
    });

    test('source is local for upcoming reminders query', () {
      final response = engine.query('upcoming reminders', _emptyContext());
      expect(response.source, AISource.local);
    });

    test('source is local for document name search query', () {
      final response = engine.query('find document named Passport', _emptyContext());
      expect(response.source, AISource.local);
    });

    test('source is local for unknown / unrecognised query', () {
      final response = engine.query('what is the meaning of life?', _emptyContext());
      expect(response.source, AISource.local);
    });
  });

  // ── "how many documents" ──────────────────────────────────────────────────

  group('LocalAIEngine — "how many documents"', () {
    test('returns count of 0 when context has no documents', () {
      final response = engine.query('how many documents do I have?', _emptyContext());
      expect(response.answer, contains('0'));
      expect(response.source, AISource.local);
    });

    test('returns correct count when context has 3 documents', () {
      final ctx = AIContext(
        documents: [
          _doc(name: 'Passport'),
          _doc(name: 'Driving Licence'),
          _doc(name: 'Birth Certificate'),
        ],
        reminders: [],
        tasks: [],
      );
      final response = engine.query('how many documents do I have?', ctx);
      expect(response.answer, contains('3'));
      expect(response.source, AISource.local);
    });

    test('returns singular "document" for exactly 1 document', () {
      final ctx = AIContext(
        documents: [_doc(name: 'Passport')],
        reminders: [],
        tasks: [],
      );
      final response = engine.query('how many documents', ctx);
      // Should not use plural "documents" in the count text (uses "1 document")
      expect(response.answer, contains('1 document'));
      expect(response.source, AISource.local);
    });

    test('plural "documents" for 2 or more', () {
      final ctx = AIContext(
        documents: [_doc(name: 'A'), _doc(name: 'B')],
        reminders: [],
        tasks: [],
      );
      final response = engine.query('document count', ctx);
      expect(response.answer, contains('2 documents'));
      expect(response.source, AISource.local);
    });

    test('case-insensitive: "HOW MANY DOCUMENTS" matches', () {
      final ctx = AIContext(
        documents: [_doc(name: 'Visa')],
        reminders: [],
        tasks: [],
      );
      final response = engine.query('HOW MANY DOCUMENTS', ctx);
      expect(response.answer, contains('1'));
      expect(response.source, AISource.local);
    });

    test('"number of documents" also triggers document count', () {
      final ctx = AIContext(
        documents: [_doc(name: 'A'), _doc(name: 'B'), _doc(name: 'C')],
        reminders: [],
        tasks: [],
      );
      final response = engine.query('number of documents in my vault', ctx);
      expect(response.answer, contains('3'));
      expect(response.source, AISource.local);
    });
  });

  // ── "expiring soon" ───────────────────────────────────────────────────────

  group('LocalAIEngine — "expiring soon"', () {
    test('returns none-expiring message when no documents expire within 30 days', () {
      final ctx = AIContext(
        documents: [
          _doc(name: 'Safe Doc', expiryDate: now.add(const Duration(days: 90))),
        ],
        reminders: [],
        tasks: [],
      );
      final response = engine.query('show expiring soon documents', ctx);
      // Should indicate nothing is expiring soon
      expect(response.answer.toLowerCase(), isNot(contains('expiring soon\n')));
      expect(response.source, AISource.local);
    });

    test('returns count when there is 1 expiring-soon document', () {
      final ctx = AIContext(
        documents: [
          _doc(name: 'Passport', expiryDate: now.add(const Duration(days: 15))),
        ],
        reminders: [],
        tasks: [],
      );
      final response = engine.query('expiring soon', ctx);
      expect(response.answer, contains('1 document'));
      expect(response.answer, contains('Passport'));
      expect(response.source, AISource.local);
    });

    test('lists all expiring-soon documents by name', () {
      final ctx = AIContext(
        documents: [
          _doc(name: 'Passport', expiryDate: now.add(const Duration(days: 10))),
          _doc(name: 'Driving Licence', expiryDate: now.add(const Duration(days: 25))),
          _doc(name: 'Far Away', expiryDate: now.add(const Duration(days: 60))),
        ],
        reminders: [],
        tasks: [],
      );
      final response = engine.query('expiring soon', ctx);
      expect(response.answer, contains('Passport'));
      expect(response.answer, contains('Driving Licence'));
      expect(response.answer, isNot(contains('Far Away')));
      expect(response.source, AISource.local);
    });

    test('case-insensitive: "EXPIRING SOON" triggers the expiring-soon handler', () {
      final ctx = AIContext(
        documents: [
          _doc(name: 'Visa', expiryDate: now.add(const Duration(days: 5))),
        ],
        reminders: [],
        tasks: [],
      );
      final response = engine.query('EXPIRING SOON', ctx);
      expect(response.answer, contains('Visa'));
      expect(response.source, AISource.local);
    });

    test('"expire soon" variant also triggers expiring-soon handler', () {
      final ctx = AIContext(
        documents: [
          _doc(name: 'Permit', expiryDate: now.add(const Duration(days: 20))),
        ],
        reminders: [],
        tasks: [],
      );
      final response = engine.query('which documents expire soon?', ctx);
      expect(response.answer, contains('Permit'));
      expect(response.source, AISource.local);
    });

    test('empty message when no expiring-soon docs', () {
      final response = engine.query('expiring soon', _emptyContext());
      expect(response.answer.toLowerCase(), contains('none'));
      expect(response.source, AISource.local);
    });
  });

  // ── "expired" ─────────────────────────────────────────────────────────────

  group('LocalAIEngine — "expired"', () {
    test('returns no-expired message when no documents are expired', () {
      final ctx = AIContext(
        documents: [
          _doc(name: 'Valid', expiryDate: now.add(const Duration(days: 30))),
        ],
        reminders: [],
        tasks: [],
      );
      final response = engine.query('show expired documents', ctx);
      expect(response.answer.toLowerCase(), contains('no expired'));
      expect(response.source, AISource.local);
    });

    test('returns count when there is 1 expired document', () {
      final ctx = AIContext(
        documents: [
          _doc(name: 'Old Passport', expiryDate: now.subtract(const Duration(days: 5))),
        ],
        reminders: [],
        tasks: [],
      );
      final response = engine.query('list expired documents', ctx);
      expect(response.answer, contains('1 expired'));
      expect(response.answer, contains('Old Passport'));
      expect(response.source, AISource.local);
    });

    test('lists multiple expired documents by name', () {
      final ctx = AIContext(
        documents: [
          _doc(name: 'Expired Doc A', expiryDate: now.subtract(const Duration(days: 10))),
          _doc(name: 'Expired Doc B', expiryDate: now.subtract(const Duration(days: 100))),
          _doc(name: 'Active Doc', expiryDate: now.add(const Duration(days: 60))),
        ],
        reminders: [],
        tasks: [],
      );
      final response = engine.query('expired', ctx);
      expect(response.answer, contains('Expired Doc A'));
      expect(response.answer, contains('Expired Doc B'));
      expect(response.answer, isNot(contains('Active Doc')));
      expect(response.source, AISource.local);
    });

    test('case-insensitive: "EXPIRED DOCUMENTS" matches', () {
      final ctx = AIContext(
        documents: [
          _doc(name: 'Old Visa', expiryDate: now.subtract(const Duration(days: 1))),
        ],
        reminders: [],
        tasks: [],
      );
      final response = engine.query('EXPIRED DOCUMENTS', ctx);
      expect(response.answer, contains('Old Visa'));
      expect(response.source, AISource.local);
    });

    test('no expired documents in empty context', () {
      final response = engine.query('show me expired documents', _emptyContext());
      expect(response.answer.toLowerCase(), contains('no expired'));
      expect(response.source, AISource.local);
    });
  });

  // ── "pending tasks" ───────────────────────────────────────────────────────

  group('LocalAIEngine — "pending tasks"', () {
    test('returns all-done message when all tasks are completed', () {
      final ctx = AIContext(
        documents: [],
        reminders: [],
        tasks: [
          _task(title: 'Done Task', isCompleted: true),
        ],
      );
      final response = engine.query('pending tasks', ctx);
      expect(response.answer.toLowerCase(), contains('no pending task'));
      expect(response.source, AISource.local);
    });

    test('returns pending count when 1 task is pending', () {
      final ctx = AIContext(
        documents: [],
        reminders: [],
        tasks: [
          _task(title: 'Buy groceries', isCompleted: false),
          _task(title: 'Already done', isCompleted: true),
        ],
      );
      final response = engine.query('what are my pending tasks?', ctx);
      expect(response.answer, contains('1 pending'));
      expect(response.answer, contains('Buy groceries'));
      expect(response.source, AISource.local);
    });

    test('lists all pending tasks by title', () {
      final ctx = AIContext(
        documents: [],
        reminders: [],
        tasks: [
          _task(title: 'Task Alpha', isCompleted: false, priority: 'High'),
          _task(title: 'Task Beta', isCompleted: false, priority: 'Low'),
          _task(title: 'Completed', isCompleted: true),
        ],
      );
      final response = engine.query('list pending tasks', ctx);
      expect(response.answer, contains('Task Alpha'));
      expect(response.answer, contains('Task Beta'));
      expect(response.answer, isNot(contains('Completed')));
      expect(response.source, AISource.local);
    });

    test('case-insensitive: "PENDING TASKS" matches', () {
      final ctx = AIContext(
        documents: [],
        reminders: [],
        tasks: [_task(title: 'Fix bug', isCompleted: false)],
      );
      final response = engine.query('PENDING TASKS', ctx);
      expect(response.answer, contains('Fix bug'));
      expect(response.source, AISource.local);
    });

    test('"incomplete tasks" variant triggers pending-tasks handler', () {
      final ctx = AIContext(
        documents: [],
        reminders: [],
        tasks: [_task(title: 'Write report', isCompleted: false)],
      );
      final response = engine.query('show incomplete tasks', ctx);
      expect(response.answer, contains('Write report'));
      expect(response.source, AISource.local);
    });

    test('"todo" variant triggers pending-tasks handler', () {
      final ctx = AIContext(
        documents: [],
        reminders: [],
        tasks: [_task(title: 'Review PR', isCompleted: false)],
      );
      final response = engine.query('what is my todo list?', ctx);
      expect(response.answer, contains('Review PR'));
      expect(response.source, AISource.local);
    });

    test('empty context — no pending tasks message', () {
      final response = engine.query('pending tasks', _emptyContext());
      expect(response.answer.toLowerCase(), contains('no pending task'));
      expect(response.source, AISource.local);
    });

    test('pending tasks count is correct for 3 pending tasks', () {
      final ctx = AIContext(
        documents: [],
        reminders: [],
        tasks: [
          _task(title: 'T1', isCompleted: false),
          _task(title: 'T2', isCompleted: false),
          _task(title: 'T3', isCompleted: false),
        ],
      );
      final response = engine.query('pending tasks', ctx);
      expect(response.answer, contains('3 pending'));
      expect(response.source, AISource.local);
    });
  });

  // ── "upcoming reminders" ──────────────────────────────────────────────────

  group('LocalAIEngine — "upcoming reminders"', () {
    test('returns no-reminders message when all reminders are in the past', () {
      final ctx = AIContext(
        documents: [],
        reminders: [
          _reminder(
            title: 'Old Reminder',
            remindAt: now.subtract(const Duration(hours: 1)),
          ),
        ],
        tasks: [],
      );
      final response = engine.query('upcoming reminders', ctx);
      expect(response.answer.toLowerCase(), contains('no upcoming reminder'));
      expect(response.source, AISource.local);
    });

    test('returns no-reminders message when all reminders are completed', () {
      final ctx = AIContext(
        documents: [],
        reminders: [
          _reminder(
            title: 'Done Reminder',
            remindAt: now.add(const Duration(hours: 1)),
            isCompleted: true,
          ),
        ],
        tasks: [],
      );
      final response = engine.query('upcoming reminders', ctx);
      expect(response.answer.toLowerCase(), contains('no upcoming reminder'));
      expect(response.source, AISource.local);
    });

    test('returns count and title for 1 upcoming reminder', () {
      final ctx = AIContext(
        documents: [],
        reminders: [
          _reminder(
            title: 'Doctor Appointment',
            remindAt: now.add(const Duration(days: 2)),
          ),
        ],
        tasks: [],
      );
      final response = engine.query('upcoming reminders', ctx);
      expect(response.answer, contains('1 upcoming'));
      expect(response.answer, contains('Doctor Appointment'));
      expect(response.source, AISource.local);
    });

    test('lists all upcoming reminders by title', () {
      final ctx = AIContext(
        documents: [],
        reminders: [
          _reminder(title: 'Meeting', remindAt: now.add(const Duration(hours: 3))),
          _reminder(title: 'Call Mum', remindAt: now.add(const Duration(days: 1))),
          _reminder(
            title: 'Past Event',
            remindAt: now.subtract(const Duration(hours: 1)),
          ),
          _reminder(
            title: 'Done Event',
            remindAt: now.add(const Duration(hours: 5)),
            isCompleted: true,
          ),
        ],
        tasks: [],
      );
      final response = engine.query('upcoming reminders', ctx);
      expect(response.answer, contains('Meeting'));
      expect(response.answer, contains('Call Mum'));
      expect(response.answer, isNot(contains('Past Event')));
      expect(response.answer, isNot(contains('Done Event')));
      expect(response.source, AISource.local);
    });

    test('case-insensitive: "UPCOMING REMINDERS" matches', () {
      final ctx = AIContext(
        documents: [],
        reminders: [
          _reminder(title: 'Team Standup', remindAt: now.add(const Duration(hours: 1))),
        ],
        tasks: [],
      );
      final response = engine.query('UPCOMING REMINDERS', ctx);
      expect(response.answer, contains('Team Standup'));
      expect(response.source, AISource.local);
    });

    test('"next reminder" variant triggers upcoming-reminders handler', () {
      final ctx = AIContext(
        documents: [],
        reminders: [
          _reminder(title: 'Gym', remindAt: now.add(const Duration(hours: 2))),
        ],
        tasks: [],
      );
      final response = engine.query('what is my next reminder?', ctx);
      expect(response.answer, contains('Gym'));
      expect(response.source, AISource.local);
    });

    test('"scheduled reminders" variant triggers upcoming-reminders handler', () {
      final ctx = AIContext(
        documents: [],
        reminders: [
          _reminder(title: 'Dentist', remindAt: now.add(const Duration(days: 3))),
        ],
        tasks: [],
      );
      final response = engine.query('show scheduled reminders', ctx);
      expect(response.answer, contains('Dentist'));
      expect(response.source, AISource.local);
    });

    test('empty context — no upcoming reminders message', () {
      final response = engine.query('upcoming reminders', _emptyContext());
      expect(response.answer.toLowerCase(), contains('no upcoming reminder'));
      expect(response.source, AISource.local);
    });

    test('upcoming reminders count is correct for 2 future reminders', () {
      final ctx = AIContext(
        documents: [],
        reminders: [
          _reminder(title: 'R1', remindAt: now.add(const Duration(hours: 1))),
          _reminder(title: 'R2', remindAt: now.add(const Duration(hours: 2))),
        ],
        tasks: [],
      );
      final response = engine.query('upcoming reminders', ctx);
      expect(response.answer, contains('2 upcoming'));
      expect(response.source, AISource.local);
    });
  });

  // ── "document named X" ────────────────────────────────────────────────────

  group('LocalAIEngine — "document named X"', () {
    test('finds document by name (exact, case-insensitive)', () {
      final ctx = AIContext(
        documents: [
          _doc(name: 'Passport', category: 'Identity Documents'),
          _doc(name: 'Driving Licence', category: 'Identity Documents'),
        ],
        reminders: [],
        tasks: [],
      );
      final response = engine.query('find document named Passport', ctx);
      expect(response.answer, contains('Passport'));
      expect(response.answer, isNot(contains('Driving Licence')));
      expect(response.source, AISource.local);
    });

    test('finds document by partial name match', () {
      final ctx = AIContext(
        documents: [
          _doc(name: 'University Degree Certificate'),
          _doc(name: 'Birth Certificate'),
          _doc(name: 'Medical Report'),
        ],
        reminders: [],
        tasks: [],
      );
      final response = engine.query('document named Certificate', ctx);
      expect(response.answer, contains('University Degree Certificate'));
      expect(response.answer, contains('Birth Certificate'));
      expect(response.answer, isNot(contains('Medical Report')));
      expect(response.source, AISource.local);
    });

    test('returns not-found message when no document matches', () {
      final ctx = AIContext(
        documents: [_doc(name: 'Passport')],
        reminders: [],
        tasks: [],
      );
      final response = engine.query('document named Visa', ctx);
      expect(response.answer.toLowerCase(), contains('no document'));
      expect(response.source, AISource.local);
    });

    test('case-insensitive document name search', () {
      final ctx = AIContext(
        documents: [_doc(name: 'Driving Licence')],
        reminders: [],
        tasks: [],
      );
      final response = engine.query('find document named DRIVING LICENCE', ctx);
      expect(response.answer, contains('Driving Licence'));
      expect(response.source, AISource.local);
    });

    test('"find document" variant triggers document search', () {
      final ctx = AIContext(
        documents: [_doc(name: 'Tax Return', category: 'Financial Documents')],
        reminders: [],
        tasks: [],
      );
      final response = engine.query('find document tax return', ctx);
      expect(response.answer, contains('Tax Return'));
      expect(response.source, AISource.local);
    });
  });

  // ── Unknown queries — fallback ────────────────────────────────────────────

  group('LocalAIEngine — unknown queries return local response', () {
    test('completely unrecognised query still returns a response', () {
      final response = engine.query('tell me a joke', _emptyContext());
      expect(response.answer, isNotEmpty);
      expect(response.source, AISource.local);
    });

    test('empty string query still returns a response', () {
      final response = engine.query('', _emptyContext());
      expect(response.answer, isNotEmpty);
      expect(response.source, AISource.local);
    });

    test('whitespace-only query still returns a response with local source', () {
      final response = engine.query('   ', _emptyContext());
      expect(response.source, AISource.local);
    });

    test('unrelated query answer is non-null', () {
      final response = engine.query('who is the president?', _emptyContext());
      expect(response.answer, isNotNull);
      expect(response.source, AISource.local);
    });
  });
}
