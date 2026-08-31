import 'package:intl/intl.dart';

/// Date/time utility helpers for Souq Live.
class AppDateUtils {
  AppDateUtils._();

  static final DateFormat _dateKeyFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');
  static final DateFormat _timeFormat = DateFormat('HH:mm');
  static final DateFormat _dateTimeFormat = DateFormat('dd/MM/yyyy HH:mm');
  static final DateFormat _monthFormat = DateFormat('MMMM yyyy');

  /// Returns today's date as 'yyyy-MM-dd' for daily summary keys.
  static String todayKey() => _dateKeyFormat.format(DateTime.now());

  /// Converts a DateTime to a date key string.
  static String toDateKey(DateTime dt) => _dateKeyFormat.format(dt);

  /// Formats date for display: '25/08/2026'
  static String formatDate(DateTime dt) => _dateFormat.format(dt);

  /// Formats time for display: '14:30'
  static String formatTime(DateTime dt) => _timeFormat.format(dt);

  /// Formats date and time: '25/08/2026 14:30'
  static String formatDateTime(DateTime dt) => _dateTimeFormat.format(dt);

  /// Formats month: 'August 2026'
  static String formatMonth(DateTime dt) => _monthFormat.format(dt);

  /// Checks if a DateTime is today.
  static bool isToday(DateTime dt) {
    final now = DateTime.now();
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }

  /// Returns the start and end of the current month.
  static ({DateTime start, DateTime end}) thisMonth() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    final end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    return (start: start, end: end);
  }

  /// Returns start of today (midnight).
  static DateTime todayStart() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// Returns end of today (23:59:59).
  static DateTime todayEnd() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, 23, 59, 59);
  }

  /// Returns number of days in a given month/year.
  static int daysInMonth(int year, int month) {
    return DateTime(year, month + 1, 0).day;
  }
}
