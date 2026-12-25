import '../../localization/language.dart';

/// App-wide constants. Messages are translated when they are read.
class Constants {
  static const int codeUnknown = 0;
  static const int codeNetwork = -1;
  static const int codeServerUnavailable = -2;
  static const int codeTimeout = -3;

  static String get unknownError => Language.tr('error_title');
  static String get somethingWentWrong => Language.tr('something_went_wrong');
  static String get noInternet => Language.tr('no_internet');
  static String get pleaseCheckInternet => Language.tr('check_internet');
  static String get serverUnavailableTitle =>
      Language.tr('server_unavailable_title');
  static String get serverUnavailable => Language.tr('server_unavailable');
  static String get timeoutTitle => Language.tr('timeout_title');
  static String get timeout => Language.tr('timeout');
}
