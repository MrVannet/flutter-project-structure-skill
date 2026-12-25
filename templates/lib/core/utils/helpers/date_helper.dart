import 'package:intl/intl.dart';

import '../../../localization/language.dart';

/// Single home of date formatting. `DateTimeExtension` delegates here.
///
/// Display formats use the app language (`Intl.defaultLocale`, set by
/// `AppLanguage`), which needs `initializeDateFormatting()` in `main()`.
class DateHelper {
  static String formatDate(DateTime date) =>
      DateFormat('dd/MM/yyyy').format(date);

  static String formatReadableDate(DateTime date) =>
      DateFormat('MMM dd, yyyy').format(date);

  static String formatTime(DateTime date) => DateFormat('HH:mm').format(date);

  static String formatTime12h(DateTime date) =>
      DateFormat('hh:mm a').format(date);

  static String formatDateTime(DateTime date) =>
      DateFormat('dd/MM/yyyy HH:mm').format(date);

  static String formatReadableDateTime(DateTime date) =>
      DateFormat('MMM dd, yyyy - hh:mm a').format(date);

  /// For APIs: ISO 8601 in UTC (`2026-03-24T07:30:00.000Z`), so the server
  /// knows the exact moment whatever the phone's timezone. If the API
  /// documents another format, change it here and nowhere else.
  static String formatApi(DateTime date) => date.toUtc().toIso8601String();

  /// Parses an API date (ISO 8601) into local time for display; null when
  /// [value] is missing or not a date.
  static DateTime? parseApi(String? value) =>
      value == null ? null : DateTime.tryParse(value)?.toLocal();

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// 5s ago / 5m ago / 3h ago / 2d ago; older or future dates: dd/MM/yyyy.
  static String timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.isNegative) return formatDate(date);
    String ago(String key, int n) => Language.tr(key, args: {'n': '$n'});
    if (diff.inSeconds < 60) return ago('seconds_ago', diff.inSeconds);
    if (diff.inMinutes < 60) return ago('minutes_ago', diff.inMinutes);
    if (diff.inHours < 24) return ago('hours_ago', diff.inHours);
    if (diff.inDays < 7) return ago('days_ago', diff.inDays);
    return formatDate(date);
  }

  /// Today / Yesterday / dd/MM/yyyy
  static String smartDate(DateTime date) {
    final now = DateTime.now();
    if (isSameDay(date, now)) return Language.tr('today');
    if (isSameDay(date, now.subtract(const Duration(days: 1)))) {
      return Language.tr('yesterday');
    }
    return formatDate(date);
  }
}
