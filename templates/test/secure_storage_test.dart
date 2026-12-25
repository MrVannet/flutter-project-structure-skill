// Replace `your_app` with the `name:` in pubspec.yaml.
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:your_app/core/storage/session_model.dart';
import 'package:your_app/core/storage/secure_storage_service.dart';
import 'package:your_app/core/storage/shared_preference_service.dart';

/// Acts like Android after a backup restore: data present, key missing, so
/// every call throws until the store is wiped.
class RestoredBackupStorage extends FlutterSecureStoragePlatform
    with MockPlatformInterfaceMixin {
  bool broken = true;
  bool brokenForever = false;
  int wipes = 0;
  final Map<String, String> data = {'access_token': 'from-old-phone'};

  void _check() {
    if (broken || brokenForever) {
      throw PlatformException(code: 'InvalidKeyException');
    }
  }

  @override
  Future<String?> read({
    required String key,
    required Map<String, String> options,
  }) async {
    _check();
    return data[key];
  }

  @override
  Future<void> write({
    required String key,
    required String value,
    required Map<String, String> options,
  }) async {
    _check();
    data[key] = value;
  }

  @override
  Future<void> delete({
    required String key,
    required Map<String, String> options,
  }) async {
    _check();
    data.remove(key);
  }

  @override
  Future<void> deleteAll({required Map<String, String> options}) async {
    wipes++;
    if (brokenForever) throw PlatformException(code: 'InvalidKeyException');
    broken = false;
    data.clear();
  }

  @override
  Future<bool> containsKey({
    required String key,
    required Map<String, String> options,
  }) async => data.containsKey(key);

  @override
  Future<Map<String, String>> readAll({
    required Map<String, String> options,
  }) async => data;
}

void main() {
  late RestoredBackupStorage fake;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // Restored prefs: first launch already "done", so init() wipes nothing.
    SharedPreferences.setMockInitialValues({'first_launch_done': true});
    await SharedPreferenceService.init();
    fake = RestoredBackupStorage();
    FlutterSecureStoragePlatform.instance = fake;
  });

  test('unreadable storage is wiped: signed out, then login works', () async {
    await SecureStorageService.init();
    expect(await SecureStorageService.hasAccessToken(), isFalse);
    expect(SecureStorageService.signedIn.value, isFalse);
    expect(fake.wipes, 1);
    await SecureStorageService.saveTokens(
      accessToken: 'new',
      refreshToken: 'r',
    );
    expect(await SecureStorageService.getAccessToken(), 'new');
    expect(await SecureStorageService.getRefreshToken(), 'r');
    expect(SecureStorageService.signedIn.value, isTrue);
  });

  test('migrates legacy token keys into one secure record', () async {
    fake.broken = false;
    fake.data['access_token'] = 'legacy-a';
    fake.data['refresh_token'] = 'legacy-r';
    await SecureStorageService.init();
    expect(await SecureStorageService.getAccessToken(), 'legacy-a');
    expect(await SecureStorageService.getRefreshToken(), 'legacy-r');
    expect(fake.data.containsKey('auth_session_v1'), isTrue);
    expect(fake.data.containsKey('access_token'), isFalse);
    expect(fake.data.containsKey('refresh_token'), isFalse);
    await SecureStorageService.clearTokens();
    expect(fake.data, isEmpty);
  });

  test('failed rotation signs out instead of retaining mixed credentials', () async {
    fake.broken = false;
    await SecureStorageService.init();
    await SecureStorageService.saveTokens(
      accessToken: 'old-a', refreshToken: 'old-r',
    );
    final snapshot = (await SecureStorageService.snapshot())!;
    fake.brokenForever = true;
    await expectLater(
      SecureStorageService.rotateIfCurrent(
        snapshot, const TokenPair(accessToken: 'new-a', refreshToken: 'new-r'),
      ),
      throwsA(isA<PlatformException>()),
    );
    expect(await SecureStorageService.getAccessToken(), isNull);
    expect(SecureStorageService.signedIn.value, isFalse);
  });

  test('storage that stays broken makes saveTokens throw', () async {
    fake.brokenForever = true;
    await SecureStorageService.clearTokens();
    expect(await SecureStorageService.getRefreshToken(), isNull);
    await expectLater(
      SecureStorageService.saveTokens(accessToken: 'x'),
      throwsA(isA<PlatformException>()),
    );
    // Nothing half-saved: still signed out, no token sent with requests.
    expect(await SecureStorageService.getAccessToken(), isNull);
    expect(SecureStorageService.signedIn.value, isFalse);
  });
}
