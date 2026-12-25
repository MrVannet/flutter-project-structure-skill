/// Image paths under `assets/images/` and `assets/app_logo/`.
class AppImagesPath {
  static const String _base = 'assets/images';
  static const String _logo = 'assets/app_logo';

  // Example: static const String appLogo = '$_logo/app_logo.png';
  static String path(String fileName) => '$_base/$fileName';
  static String logo(String fileName) => '$_logo/$fileName';
}
