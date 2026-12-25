import '../helpers/format_helper.dart';

extension DoubleExtension on double {
  String toCurrency({
    String symbol = FormatHelper.defaultCurrencySymbol,
    int decimals = 2,
  }) => FormatHelper.currency(this, symbol: symbol, decimals: decimals);

  /// 1,000.00
  String toCurrencyWithComma({
    String symbol = FormatHelper.defaultCurrencySymbol,
    int decimals = 2,
  }) => FormatHelper.currency(
    this,
    symbol: symbol,
    withComma: true,
    decimals: decimals,
  );

  String toKm() => FormatHelper.distanceKm(this);

  String toMeters() => FormatHelper.distanceMeters(this);

  String toMinutes() => FormatHelper.duration(this);

  String clean() => FormatHelper.clean(this);
}
