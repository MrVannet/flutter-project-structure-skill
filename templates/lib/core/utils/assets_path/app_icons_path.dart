/// Raster icon paths under `assets/icons/`.
class AppIconsPath {
  static const String _base = 'assets/icons';

  // Example: static const String home = '$_base/home.png';
  static String path(String fileName) => '$_base/$fileName';
}
