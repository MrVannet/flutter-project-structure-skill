import 'package:intl/intl.dart';

import '../../../localization/language.dart';

/// Single home of number / currency formatting.
/// `DoubleExtension` and `StringExtension` delegate here.
class FormatHelper {
  static const String defaultCurrencySymbol = '\$';

  /// `$1234.50`, or `$1,234.50` with [withComma]. Use `decimals: 0` for
  /// currencies without a fractional unit, such as the riel (`៛1,000`).
  static String currency(
    num value, {
    String symbol = defaultCurrencySymbol,
    bool withComma = false,
    int decimals = 2,
  }) {
    final fraction = decimals > 0 ? '.${'0' * decimals}' : '';
    final pattern = '${withComma ? '#,##0' : '0'}$fraction';
    return '$symbol${NumberFormat(pattern, 'en_US').format(value)}';
  }

  /// `5.0 km`, with the unit in the app language.
  static String distanceKm(num km) =>
      Language.tr('unit_km', args: {'n': km.toStringAsFixed(1)});

  /// `300 m`, with the unit in the app language.
  static String distanceMeters(num meters) =>
      Language.tr('unit_m', args: {'n': meters.toStringAsFixed(0)});

  /// `12 min`, with the unit in the app language.
  static String duration(num minutes) =>
      Language.tr('unit_min', args: {'n': minutes.toStringAsFixed(0)});

  /// `12` for 12.0, otherwise `12.35`.
  static String clean(num value) =>
      value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(2);
}
