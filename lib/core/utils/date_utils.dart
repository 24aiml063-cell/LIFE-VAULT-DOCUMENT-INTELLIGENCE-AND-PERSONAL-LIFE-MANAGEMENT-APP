import 'package:intl/intl.dart';

class DateUtils {
  DateUtils._();

  static final DateFormat _displayFormat = DateFormat('dd MMM yyyy');
  static final DateFormat _dbFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat _displayWithTime = DateFormat('dd MMM yyyy, hh:mm a');
  static final DateFormat _dateOnlyFormat = DateFormat('MMM dd, yyyy');

  /// Format a [DateTime] for UI display: "31 Oct 2026"
  static String formatDisplay(DateTime? date) {
    if (date == null) return '—';
    return _displayFormat.format(date);
  }

  /// Format a [DateTime] as date-only for UI display: "Oct 31, 2026"
  static String formatDateOnly(DateTime date) => _dateOnlyFormat.format(date);

  /// Format a [DateTime] for SQLite storage: "2026-10-31"
  static String formatDb(DateTime date) => _dbFormat.format(date);

  /// Format a [DateTime] with time for UI display
  static String formatDisplayWithTime(DateTime? date) {
    if (date == null) return '—';
    return _displayWithTime.format(date);
  }

  /// Parse a SQLite date string back to [DateTime]
  static DateTime? parseDb(String? value) {
    if (value == null || value.isEmpty) return null;
    try {
      return _dbFormat.parseStrict(value);
    } catch (_) {
      return null;
    }
  }

  /// Days remaining until [date]; negative means expired
  static int daysUntil(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    return target.difference(today).inDays;
  }

  /// Expiry status string based on days remaining
  static ExpiryStatus expiryStatus(DateTime? expiryDate) {
    if (expiryDate == null) return ExpiryStatus.noExpiry;
    final days = daysUntil(expiryDate);
    if (days < 0) return ExpiryStatus.expired;
    if (days <= 30) return ExpiryStatus.expiringSoon;
    return ExpiryStatus.active;
  }

  /// Human-readable remaining time string
  static String remainingText(DateTime? expiryDate) {
    if (expiryDate == null) return 'No expiry date';
    final days = daysUntil(expiryDate);
    if (days < 0) return 'Expired ${(-days)} day${(-days) == 1 ? '' : 's'} ago';
    if (days == 0) return 'Expires today';
    if (days == 1) return 'Expires tomorrow';
    if (days < 30) return 'Expires in $days days';
    final months = (days / 30).floor();
    if (months < 12) {
      return 'Expires in $months month${months == 1 ? '' : 's'}';
    }
    final years = (days / 365).floor();
    return 'Expires in $years year${years == 1 ? '' : 's'}';
  }
}

enum ExpiryStatus { active, expiringSoon, expired, noExpiry }
