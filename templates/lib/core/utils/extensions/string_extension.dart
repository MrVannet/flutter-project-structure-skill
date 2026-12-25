import '../helpers/format_helper.dart';
import '../validators/validators.dart';

extension StringExtension on String {
  String get capitalize => isEmpty ? '' : this[0].toUpperCase() + substring(1);

  String get capitalizeEach => trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
      .join(' ');

  bool get isEmail => Validators.isEmail(this);

  bool get isStrongPassword => Validators.password(this) == null;

  bool get isNumber => double.tryParse(this) != null;

  bool get isPhone => Validators.isPhone(this);

  String get removeSpaces => replaceAll(RegExp(r'\s+'), '');

  /// Trim and collapse inner whitespace.
  String get clean => trim().replaceAll(RegExp(r'\s+'), ' ');

  int toInt({int defaultValue = 0}) => int.tryParse(this) ?? defaultValue;

  double toDouble({double defaultValue = 0.0}) =>
      double.tryParse(this) ?? defaultValue;

  String get initial => isNotEmpty ? this[0].toUpperCase() : '';

  /// "Vannet Dev" -> "VD"
  String get initials => trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .take(2)
      .map((w) => w[0].toUpperCase())
      .join();

  /// "0123456789" -> "01******89"
  String mask({int start = 2, int end = 2}) {
    if (length <= start + end) return this;
    return '${substring(0, start)}${'*' * (length - start - end)}'
        '${substring(length - end)}';
  }

  String toCurrency({
    String symbol = FormatHelper.defaultCurrencySymbol,
    int decimals = 2,
  }) {
    final value = double.tryParse(this);
    return value == null
        ? this
        : FormatHelper.currency(value, symbol: symbol, decimals: decimals);
  }

  /// Keeps letters, combining marks (Khmer vowel signs), digits, `_` and
  /// whitespace in any script. `\w` would match ASCII only and delete Khmer.
  String get removeSpecialCharacters =>
      replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}_\s]', unicode: true), '');

  String get toSlug => toLowerCase()
      .trim()
      .replaceAll(RegExp(r'\s+'), '-')
      .replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}_\-]', unicode: true), '');

  bool containsIgnoreCase(String value) =>
      toLowerCase().contains(value.toLowerCase());
}
