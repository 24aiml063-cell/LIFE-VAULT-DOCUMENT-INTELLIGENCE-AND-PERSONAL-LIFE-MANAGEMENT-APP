import 'package:flutter_test/flutter_test.dart';
import 'package:life_vault/core/utils/date_utils.dart';

void main() {
  // ─── Helpers ──────────────────────────────────────────────────────────────

  /// Returns a [DateTime] that is [days] days from today (date-only, no time).
  DateTime today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  DateTime daysFromNow(int days) => today().add(Duration(days: days));

  // ─── ExpiryStatus classification ──────────────────────────────────────────

  group('DateUtils.expiryStatus — null expiry', () {
    test('null → ExpiryStatus.noExpiry', () {
      expect(DateUtils.expiryStatus(null), ExpiryStatus.noExpiry);
    });
  });

  group('DateUtils.expiryStatus — expired', () {
    test('yesterday → ExpiryStatus.expired', () {
      expect(
        DateUtils.expiryStatus(daysFromNow(-1)),
        ExpiryStatus.expired,
      );
    });

    test('30 days ago → ExpiryStatus.expired', () {
      expect(
        DateUtils.expiryStatus(daysFromNow(-30)),
        ExpiryStatus.expired,
      );
    });

    test('far past (year 2000) → ExpiryStatus.expired', () {
      expect(
        DateUtils.expiryStatus(DateTime(2000, 1, 1)),
        ExpiryStatus.expired,
      );
    });
  });

  group('DateUtils.expiryStatus — expiringSoon (0–30 days)', () {
    test('today (0 days) → ExpiryStatus.expiringSoon', () {
      expect(
        DateUtils.expiryStatus(today()),
        ExpiryStatus.expiringSoon,
      );
    });

    test('1 day from now → ExpiryStatus.expiringSoon', () {
      expect(
        DateUtils.expiryStatus(daysFromNow(1)),
        ExpiryStatus.expiringSoon,
      );
    });

    test('15 days from now → ExpiryStatus.expiringSoon', () {
      expect(
        DateUtils.expiryStatus(daysFromNow(15)),
        ExpiryStatus.expiringSoon,
      );
    });

    test('30 days from now → ExpiryStatus.expiringSoon (boundary inclusive)', () {
      expect(
        DateUtils.expiryStatus(daysFromNow(30)),
        ExpiryStatus.expiringSoon,
      );
    });
  });

  group('DateUtils.expiryStatus — active (> 30 days)', () {
    test('31 days from now → ExpiryStatus.active (boundary)', () {
      expect(
        DateUtils.expiryStatus(daysFromNow(31)),
        ExpiryStatus.active,
      );
    });

    test('90 days from now → ExpiryStatus.active', () {
      expect(
        DateUtils.expiryStatus(daysFromNow(90)),
        ExpiryStatus.active,
      );
    });

    test('far future (year 2099) → ExpiryStatus.active', () {
      expect(
        DateUtils.expiryStatus(DateTime(2099, 12, 31)),
        ExpiryStatus.active,
      );
    });
  });

  // ─── DateUtils.daysUntil ─────────────────────────────────────────────────

  group('DateUtils.daysUntil', () {
    test('today → 0', () {
      expect(DateUtils.daysUntil(today()), 0);
    });

    test('tomorrow → 1', () {
      expect(DateUtils.daysUntil(daysFromNow(1)), 1);
    });

    test('yesterday → -1', () {
      expect(DateUtils.daysUntil(daysFromNow(-1)), -1);
    });

    test('30 days ahead → 30', () {
      expect(DateUtils.daysUntil(daysFromNow(30)), 30);
    });

    test('31 days ahead → 31', () {
      expect(DateUtils.daysUntil(daysFromNow(31)), 31);
    });

    test('100 days ahead → 100', () {
      expect(DateUtils.daysUntil(daysFromNow(100)), 100);
    });

    test('ignores time-of-day component (uses date-only comparison)', () {
      // A DateTime with a time component should still give the correct day delta.
      final now = DateTime.now();
      final tomorrowWithTime = DateTime(
        now.year,
        now.month,
        now.day + 1,
        23,
        59,
        59,
      );
      expect(DateUtils.daysUntil(tomorrowWithTime), 1);
    });
  });

  // ─── DateUtils.formatDb / parseDb round-trip ─────────────────────────────

  group('DateUtils.formatDb and parseDb', () {
    test('formatDb produces yyyy-MM-dd format', () {
      expect(DateUtils.formatDb(DateTime(2026, 10, 31)), '2026-10-31');
    });

    test('formatDb pads single-digit month and day', () {
      expect(DateUtils.formatDb(DateTime(2026, 1, 5)), '2026-01-05');
    });

    test('parseDb returns null for null input', () {
      expect(DateUtils.parseDb(null), isNull);
    });

    test('parseDb returns null for empty string', () {
      expect(DateUtils.parseDb(''), isNull);
    });

    test('parseDb returns correct date for valid string', () {
      expect(DateUtils.parseDb('2026-10-31'), DateTime(2026, 10, 31));
    });

    test('parseDb returns null for invalid/malformed string', () {
      expect(DateUtils.parseDb('not-a-date'), isNull);
    });

    test('formatDb → parseDb round-trip preserves date', () {
      final original = DateTime(2030, 6, 15);
      final restored = DateUtils.parseDb(DateUtils.formatDb(original));
      expect(restored, original);
    });

    test('round-trip for leap day', () {
      final leapDay = DateTime(2024, 2, 29);
      expect(DateUtils.parseDb(DateUtils.formatDb(leapDay)), leapDay);
    });
  });

  // ─── DateUtils.formatDisplay ──────────────────────────────────────────────

  group('DateUtils.formatDisplay', () {
    test('null → "—"', () {
      expect(DateUtils.formatDisplay(null), '—');
    });

    test('known date → "31 Oct 2026"', () {
      expect(DateUtils.formatDisplay(DateTime(2026, 10, 31)), '31 Oct 2026');
    });

    test('single-digit day → padded', () {
      expect(DateUtils.formatDisplay(DateTime(2026, 1, 5)), '05 Jan 2026');
    });
  });

  // ─── DateUtils.formatDateOnly ─────────────────────────────────────────────

  group('DateUtils.formatDateOnly', () {
    test('known date → "Oct 31, 2026"', () {
      expect(DateUtils.formatDateOnly(DateTime(2026, 10, 31)), 'Oct 31, 2026');
    });

    test('single-digit day → "Jan 05, 2026"', () {
      expect(DateUtils.formatDateOnly(DateTime(2026, 1, 5)), 'Jan 05, 2026');
    });

    test('different month → correct month abbreviation', () {
      expect(DateUtils.formatDateOnly(DateTime(2025, 3, 20)), 'Mar 20, 2025');
    });
  });
}
