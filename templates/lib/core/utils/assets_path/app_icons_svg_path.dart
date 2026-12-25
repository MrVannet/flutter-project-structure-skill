/// SVG paths under `assets/svgs/`.
class AppIconsSvgPath {
  static const String _base = 'assets/svgs';

  // Example: static const String search = '$_base/search.svg';
  static String path(String fileName) => '$_base/$fileName';
}
