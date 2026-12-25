// Replace `your_app` with the `name:` in pubspec.yaml.
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:your_app/core/configs/config_reader.dart';
import 'package:your_app/core/utils/app_language.dart';
import 'package:your_app/core/utils/extensions/string_extension.dart';
import 'package:your_app/core/utils/helpers/date_helper.dart';
import 'package:your_app/core/utils/helpers/format_helper.dart';
import 'package:your_app/core/utils/validators/validators.dart';
import 'package:your_app/localization/english.dart';
import 'package:your_app/localization/khmer.dart';
import 'package:your_app/localization/language.dart';
import 'package:your_app/shared/mixins/pagination_mixin.dart';
import 'package:your_app/core/storage/shared_preference_service.dart';

class _Items with PaginationMixin<int> {}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await SharedPreferenceService.init();
    await initializeDateFormatting();
    await AppLanguage.setLanguage('en');
  });

  test('every language has the same keys', () {
    expect(trKM.keys.toSet(), trEN.keys.toSet());
  });

  test('tr fills placeholders and falls back to the key', () {
    expect(Language.tr('minutes_ago', args: {'n': '5'}), '5m ago');
    expect(Language.tr('no_such_key'), 'no_such_key');
  });

  test('messages, date words and units follow the app language', () async {
    await AppLanguage.setLanguage('km');
    expect(Validators.required(''), 'ចាំបាច់ត្រូវបំពេញ');
    expect(DateHelper.smartDate(DateTime.now()), 'ថ្ងៃនេះ');
    expect(FormatHelper.duration(12), '12 នាទី');
    await AppLanguage.setLanguage('en');
    expect(FormatHelper.distanceKm(5), '5.0 km');
  });

  test('API dates are ISO 8601 UTC and parse back to the same moment', () {
    final local = DateTime(2026, 3, 24, 14, 30);
    final sent = DateHelper.formatApi(local);
    expect(sent, endsWith('Z'));
    expect(DateHelper.parseApi(sent), local);
    expect(DateHelper.parseApi('not a date'), isNull);
    expect(DateHelper.parseApi(null), isNull);
  });

  test('Khmer survives text cleanup', () {
    expect('សួស្តី! Hello?'.removeSpecialCharacters, 'សួស្តី Hello');
    expect('ផលិតផល ថ្មី!'.toSlug, 'ផលិតផល-ថ្មី');
  });

  test('phone numbers with spaces, dashes or +855 are accepted', () {
    for (final ok in [
      '012345678',
      '012 345 678',
      '012-345-678',
      '+855 12 345 678',
    ]) {
      expect(Validators.isPhone(ok), isTrue, reason: ok);
    }
    expect(Validators.isPhone('12ab5678'), isFalse);
    expect(Validators.normalizePhone('+855 12-345 678'), '+85512345678');
  });

  test('currency decimals: dollars and riel', () {
    expect(FormatHelper.currency(1234.5, withComma: true), r'$1,234.50');
    expect(
      FormatHelper.currency(1000, symbol: '៛', withComma: true, decimals: 0),
      '៛1,000',
    );
  });

  test('pagination with and without a total from the API', () {
    final withTotal = _Items()..totalItem = 15;
    withTotal.addItems(List.filled(10, 0));
    expect(withTotal.hasMore, isTrue);
    withTotal.addItems(List.filled(5, 0));
    expect(withTotal.hasMore, isFalse);

    final noTotal = _Items();
    noTotal.addItems(List.filled(10, 0)); // a full page: maybe more
    expect(noTotal.hasMore, isTrue);
    noTotal.addItems(List.filled(3, 0)); // a short page: the end
    expect(noTotal.hasMore, isFalse);
  });

  test(
    'ConfigReader fails clearly without a config file',
    () => expect(ConfigReader.initialize, throwsStateError),
    skip: const bool.hasEnvironment('root_api')
        ? 'only meaningful without --dart-define-from-file'
        : false,
  );
}
