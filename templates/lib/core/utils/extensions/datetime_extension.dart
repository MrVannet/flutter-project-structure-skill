import '../helpers/date_helper.dart';

extension DateTimeExtension on DateTime {
  /// 24/03/2026
  String toDate() => DateHelper.formatDate(this);

  /// Mar 24, 2026
  String toReadableDate() => DateHelper.formatReadableDate(this);

  /// 14:30
  String toTime() => DateHelper.formatTime(this);

  /// 02:30 PM
  String toTime12h() => DateHelper.formatTime12h(this);

  /// 24/03/2026 14:30
  String toDateTime() => DateHelper.formatDateTime(this);

  /// Mar 24, 2026 - 02:30 PM
  String toReadableDateTime() => DateHelper.formatReadableDateTime(this);

  /// 5m ago / 3h ago / 2d ago / dd/MM/yyyy
  String timeAgo() => DateHelper.timeAgo(this);

  /// Today / Yesterday / dd/MM/yyyy
  String toSmartDate() => DateHelper.smartDate(this);

  /// Today, 14:30
  String toSmartDateTime() => '${toSmartDate()}, ${toTime()}';

  bool isSameDay(DateTime other) => DateHelper.isSameDay(this, other);

  DateTime get onlyDate => DateTime(year, month, day);

  DateTime addDays(int days) => add(Duration(days: days));

  DateTime subtractDays(int days) => subtract(Duration(days: days));

  /// ISO 8601 in UTC, for APIs: 2026-03-24T07:30:00.000Z
  String toApiFormat() => DateHelper.formatApi(this);
}
