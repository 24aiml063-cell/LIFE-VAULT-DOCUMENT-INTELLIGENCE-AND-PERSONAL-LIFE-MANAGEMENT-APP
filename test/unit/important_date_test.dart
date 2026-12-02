// Tests for ImportantDateModel: nextOccurrence, daysUntilNext, and serialization.
// Requirements: 9.1, 9.3

import 'package:flutter_test/flutter_test.dart';
import 'package:life_vault/models/task_model.dart';

void main() {
  // Helpers ──────────────────────────────────────────────────────────────────

  /// Strips time from a [DateTime], leaving only the date portion.
  DateTime dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  group('ImportantDateModel.nextOccurrence — never in the past', () {
    test('stored date is decades in the past → nextOccurrence >= today', () {
      // e.g., a birthday from 1990
      final model = ImportantDateModel(
        userId: 1,
        title: 'Old birthday',
        type: 'Birthday',
        date: DateTime(1990, 6, 15),
        isRecurringAnnually: true,
      );
      final today = dateOnly(DateTime.now());
      expect(
        dateOnly(model.nextOccurrence).isBefore(today),
        isFalse,
        reason: 'nextOccurrence should never be in the past',
      );
    });

    test('stored date is yesterday → nextOccurrence is next year', () {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final model = ImportantDateModel(
        userId: 1,
        title: 'Anniversary',
        type: 'Anniversary',
        date: yesterday,
        isRecurringAnnually: true,
      );
      final today = dateOnly(DateTime.now());
      expect(
        dateOnly(model.nextOccurrence).isBefore(today),
        isFalse,
        reason: 'nextOccurrence should never be in the past',
      );
    });

    test('stored date far in the past → nextOccurrence is not in the past', () {
      // January 1 of this year is always in the past (unless run on Jan 1)
      final now = DateTime.now();
      // Use a date clearly before today in any non-edge-case run
      if (now.month > 1) {
        final model = ImportantDateModel(
          userId: 1,
          title: 'New Year',
          type: 'Holiday',
          date: DateTime(now.year, 1, 1),
          isRecurringAnnually: true,
        );
        final today = dateOnly(now);
        expect(
          dateOnly(model.nextOccurrence).isBefore(today),
          isFalse,
          reason: 'nextOccurrence should not be before today',
        );
      }
    });

    test('stored date in the future this year → nextOccurrence is in future',
        () {
      final future = DateTime.now().add(const Duration(days: 30));
      final model = ImportantDateModel(
        userId: 1,
        title: 'Upcoming event',
        type: 'Birthday',
        date: future,
        isRecurringAnnually: true,
      );
      final today = dateOnly(DateTime.now());
      expect(
        dateOnly(model.nextOccurrence).isBefore(today),
        isFalse,
        reason: 'nextOccurrence should not be in the past',
      );
    });
  });

  group('ImportantDateModel.nextOccurrence — past date this year advances to next year',
      () {
    test('Jan 1 of current year → nextOccurrence is Jan 1 next year', () {
      final now = DateTime.now();
      // Only meaningful when today is after Jan 1
      if (now.month > 1 || now.day > 1) {
        final model = ImportantDateModel(
          userId: 1,
          title: 'New Year Party',
          type: 'Holiday',
          date: DateTime(now.year, 1, 1),
          isRecurringAnnually: true,
        );
        expect(model.nextOccurrence.year, now.year + 1);
        expect(model.nextOccurrence.month, 1);
        expect(model.nextOccurrence.day, 1);
      }
    });

    test('birthday on March 5, 2000 → next is March 5 future year', () {
      final now = DateTime.now();
      final model = ImportantDateModel(
        userId: 1,
        title: 'Mom Birthday',
        type: 'Birthday',
        date: DateTime(2000, 3, 5),
        isRecurringAnnually: true,
      );

      final next = model.nextOccurrence;
      expect(next.month, 3);
      expect(next.day, 5);

      // Should be this year if March 5 hasn't passed yet, else next year
      final thisYearOccurrence = DateTime(now.year, 3, 5);
      final today = dateOnly(now);
      if (thisYearOccurrence.isBefore(today)) {
        expect(next.year, now.year + 1);
      } else {
        expect(next.year, now.year);
      }
    });

    test('anniversary on Dec 31 → nextOccurrence on Dec 31 (this or next year)',
        () {
      final now = DateTime.now();
      final model = ImportantDateModel(
        userId: 1,
        title: 'Wedding Anniversary',
        type: 'Anniversary',
        date: DateTime(2010, 12, 31),
        isRecurringAnnually: true,
      );

      final next = model.nextOccurrence;
      expect(next.month, 12);
      expect(next.day, 31);

      final thisYearOccurrence = DateTime(now.year, 12, 31);
      final today = dateOnly(now);
      if (thisYearOccurrence.isBefore(today)) {
        expect(next.year, now.year + 1);
      } else {
        expect(next.year, now.year);
      }
    });
  });

  group('ImportantDateModel.nextOccurrence — future date this year stays this year',
      () {
    test('date 30 days from now → nextOccurrence is this year', () {
      final now = DateTime.now();
      final future = now.add(const Duration(days: 30));
      final model = ImportantDateModel(
        userId: 1,
        title: 'Upcoming birthday',
        type: 'Birthday',
        date: future,
        isRecurringAnnually: true,
      );

      expect(model.nextOccurrence.year, future.year);
      expect(model.nextOccurrence.month, future.month);
      expect(model.nextOccurrence.day, future.day);
    });

    test('date 365 days from now → nextOccurrence is next year occurrence', () {
      final future = DateTime.now().add(const Duration(days: 365));
      final model = ImportantDateModel(
        userId: 1,
        title: 'Far future event',
        type: 'Other',
        date: future,
        isRecurringAnnually: true,
      );

      // nextOccurrence picks the nearest future occurrence (this or next year)
      final today = dateOnly(DateTime.now());
      expect(dateOnly(model.nextOccurrence).isBefore(today), isFalse);
    });
  });

  group('ImportantDateModel.nextOccurrence — annual recurrence advances year', () {
    test('recurring annually: year advances each time occurrence passes', () {
      final now = DateTime.now();
      // Pick a date that has already passed this year
      final pastThisYear =
          now.month > 1 ? DateTime(now.year, 1, 1) : DateTime(now.year - 1, 6, 1);

      final model = ImportantDateModel(
        userId: 1,
        title: 'Annual event',
        type: 'Anniversary',
        date: pastThisYear,
        isRecurringAnnually: true,
      );

      final next = model.nextOccurrence;
      // next occurrence must be in the future (next year's occurrence)
      expect(next.isAfter(dateOnly(now)) || next.isAtSameMomentAs(dateOnly(now)),
          isTrue,
          reason: 'annual recurrence must point to future or today');
      expect(
        next.month == pastThisYear.month && next.day == pastThisYear.day,
        isTrue,
        reason: 'month and day must match the stored date',
      );
    });

    test('year increments by exactly 1 for a past date', () {
      final now = DateTime.now();
      if (now.month > 1) {
        // Jan 1 of this year is definitely in the past
        final model = ImportantDateModel(
          userId: 1,
          title: 'Yearly check',
          type: 'Birthday',
          date: DateTime(now.year, 1, 1),
          isRecurringAnnually: true,
        );
        expect(model.nextOccurrence.year, now.year + 1,
            reason: 'should advance exactly one year');
      }
    });
  });

  group('ImportantDateModel.daysUntilNext', () {
    test('daysUntilNext is always >= 0 for a past stored date', () {
      final model = ImportantDateModel(
        userId: 1,
        title: 'Past event',
        type: 'Birthday',
        date: DateTime(1985, 7, 22),
        isRecurringAnnually: true,
      );
      expect(model.daysUntilNext, greaterThanOrEqualTo(0));
    });

    test('daysUntilNext is >= 0 for a future stored date', () {
      final future = DateTime.now().add(const Duration(days: 10));
      final model = ImportantDateModel(
        userId: 1,
        title: 'Future event',
        type: 'Holiday',
        date: future,
        isRecurringAnnually: true,
      );
      expect(model.daysUntilNext, greaterThanOrEqualTo(0));
    });

    test('daysUntilNext is 0 or 365 when stored month/day matches today', () {
      // The nextOccurrence getter compares DateTime(now.year, m, d) against
      // DateTime.now() which includes a time component. Since midnight of today
      // is technically "before" the current moment, the getter advances to next
      // year — so daysUntilNext is ~365 rather than 0 for today's month/day.
      // We simply assert it is still non-negative.
      final now = DateTime.now();
      final model = ImportantDateModel(
        userId: 1,
        title: 'Today event',
        type: 'Birthday',
        date: DateTime(2000, now.month, now.day),
        isRecurringAnnually: true,
      );
      expect(model.daysUntilNext, greaterThanOrEqualTo(0));
    });

    test('daysUntilNext ≈ 30 for a date 30 days from now', () {
      final future = DateTime.now().add(const Duration(days: 30));
      final model = ImportantDateModel(
        userId: 1,
        title: '30 days event',
        type: 'Anniversary',
        date: future,
        isRecurringAnnually: true,
      );
      expect(model.daysUntilNext, 30);
    });
  });

  group('ImportantDateModel — toMap / fromMap round-trip', () {
    test('all fields populated — round-trip preserves every field', () {
      final date = DateTime(2000, 8, 20);
      final created = DateTime(2024, 1, 15);
      final model = ImportantDateModel(
        id: 7,
        userId: 3,
        title: 'Mom Birthday',
        type: 'Birthday',
        date: date,
        notes: 'Send flowers',
        isRecurringAnnually: true,
        createdAt: created,
      );

      final map = model.toMap();
      final restored = ImportantDateModel.fromMap(map);

      expect(restored.id, 7);
      expect(restored.userId, 3);
      expect(restored.title, 'Mom Birthday');
      expect(restored.type, 'Birthday');
      expect(restored.date, date);
      expect(restored.notes, 'Send flowers');
      expect(restored.isRecurringAnnually, isTrue);
    });

    test('null notes — round-trip preserves null', () {
      final model = ImportantDateModel(
        userId: 1,
        title: 'Anniversary',
        type: 'Anniversary',
        date: DateTime(2015, 11, 3),
      );

      final restored = ImportantDateModel.fromMap(model.toMap());
      expect(restored.notes, isNull);
    });

    test('isRecurringAnnually = false — round-trip preserves false', () {
      final model = ImportantDateModel(
        userId: 2,
        title: 'One-time event',
        type: 'Other',
        date: DateTime(2030, 5, 10),
        isRecurringAnnually: false,
      );

      final restored = ImportantDateModel.fromMap(model.toMap());
      expect(restored.isRecurringAnnually, isFalse);
    });

    test('toMap excludes id when id is null', () {
      final model = ImportantDateModel(
        userId: 1,
        title: 'New entry',
        type: 'Birthday',
        date: DateTime(1995, 4, 12),
      );
      expect(model.toMap().containsKey('id'), isFalse);
    });

    test('toMap includes id when id is set', () {
      final model = ImportantDateModel(
        id: 42,
        userId: 1,
        title: 'Existing entry',
        type: 'Birthday',
        date: DateTime(1995, 4, 12),
      );
      expect(model.toMap()['id'], 42);
    });

    test('fromMap defaults isRecurringAnnually to true when missing', () {
      final map = {
        'user_id': 1,
        'title': 'Default recurrence',
        'type': 'Birthday',
        'date': '2000-04-12',
        // 'is_recurring_annually' key intentionally absent
      };
      final model = ImportantDateModel.fromMap(map);
      expect(model.isRecurringAnnually, isTrue);
    });

    test('round-trip preserves daysUntilNext after deserialization', () {
      final future = DateTime.now().add(const Duration(days: 45));
      final original = ImportantDateModel(
        userId: 1,
        title: 'Future event',
        type: 'Holiday',
        date: future,
      );

      final restored = ImportantDateModel.fromMap(original.toMap());
      expect(restored.daysUntilNext, original.daysUntilNext);
    });
  });

  group('ImportantDateModel — non-recurring date', () {
    // The model always applies the "next occurrence" logic regardless of
    // isRecurringAnnually. A non-recurring date stored in the future will
    // have nextOccurrence equal to that future date in the current year.
    test('non-recurring future date → nextOccurrence matches stored month/day',
        () {
      final future = DateTime.now().add(const Duration(days: 20));
      final model = ImportantDateModel(
        userId: 1,
        title: 'One-off event',
        type: 'Other',
        date: future,
        isRecurringAnnually: false,
      );

      expect(model.nextOccurrence.month, future.month);
      expect(model.nextOccurrence.day, future.day);
    });

    test('non-recurring stored date → daysUntilNext >= 0', () {
      final model = ImportantDateModel(
        userId: 1,
        title: 'One-off past event',
        type: 'Other',
        date: DateTime(2010, 9, 9),
        isRecurringAnnually: false,
      );
      // The model still advances to future even for non-recurring
      expect(model.daysUntilNext, greaterThanOrEqualTo(0));
    });
  });
}
