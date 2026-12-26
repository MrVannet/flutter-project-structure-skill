import 'package:flutter_test/flutter_test.dart';
import 'package:your_app/core/configs/config_reader.dart';
import 'package:your_app/core/configs/environment.dart';
import 'package:your_app/core/fcm_services/fcm_config/fcm_service.dart';

void main() {
  const hasFixture = String.fromEnvironment('env_key') == 'sit';
  group('loopback flavor guard', skip: !hasFixture, () {
    test('mismatched explicit Dart entrypoint fails closed', () {
      expect(() => ConfigReader.initialize(expectedEnvironment: Environment.uat),
          throwsStateError);
    });
    test('local fixture restores sit configuration and disables Firebase', () async {
      ConfigReader.initialize();
      expect(ConfigReader.env, Environment.sit);
      expect(ConfigReader.host(), 'http://127.0.0.1:8765/');
      expect(ConfigReader.fcmEnabled, isFalse);
      expect(ConfigReader.crashlyticsEnabled, isFalse);
      expect(ConfigReader.analyticsEnabled, isFalse);
      expect(ConfigReader.performanceEnabled, isFalse);
      expect(await FcmService.initialize(), isNull);
    });
  });
}
