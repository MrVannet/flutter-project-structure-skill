import 'package:flutter_test/flutter_test.dart';
import 'package:your_app/core/configs/environment.dart';

void main() {
  test('all four Dart environments map to native flavors and config files', () {
    expect(Environment.values.map((e) => e.nativeFlavor).toList(),
        ['sit', 'uat', 'preprod', 'prod']);
    expect(Environment.values.map((e) => e.androidFlavor).toList(),
        ['sit', 'uat', 'preprod', 'production']);
    expect(Environment.production.nativeFlavorFor(android: true), 'production');
    expect(Environment.production.nativeFlavorFor(android: false), 'prod');
    for (final env in Environment.values) {
      expect(env.configFile, 'lib/core/configs/${env.nativeFlavor}_config.json');
    }
    expect(Environment.production.name, 'production');
  });
}
