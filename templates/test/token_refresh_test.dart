// Local fake adapter only: no backend endpoint, credentials or Firebase.
import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:your_app/core/network/token/token_refresh_model.dart';
import 'package:your_app/core/storage/session_model.dart';
import 'package:your_app/core/network/token/token_refresh_service.dart';
import 'package:your_app/core/storage/secure_storage_service.dart';
import 'package:your_app/core/storage/shared_preference_service.dart';

const rotated = TokenPair(accessToken: 'new-a', refreshToken: 'new-r');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TokenRefreshService service;
  late SessionSnapshot old;
  late int expired;
  void onExpired() => expired++;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'first_launch_done': true});
    FlutterSecureStorage.setMockInitialValues({});
    await SharedPreferenceService.init();
    await SecureStorageService.init();
    await SecureStorageService.saveTokens(
      accessToken: 'old-a',
      refreshToken: 'old-r',
    );
    old = (await SecureStorageService.snapshot())!;
    service = TokenRefreshService();
    expired = 0;
  });

  test('concurrent requests share a refresh; late 401 reuses rotated pair', () async {
    final gate = Completer<TokenRefreshResult>();
    final started = Completer<void>();
    var calls = 0;
    service.adapter = (token) {
      expect(token, 'old-r');
      calls++;
      started.complete();
      return gate.future;
    };
    final requests = List.generate(
      12, (_) => service.recover(old, onExpired: onExpired),
    );
    await started.future;
    gate.complete(const TokenRefreshed(rotated));
    final results = await Future.wait(requests);
    expect(calls, 1);
    expect(results.every((s) => identical(s, results.first)), isTrue);
    expect(await SecureStorageService.getAccessToken(), 'new-a');
    expect(await SecureStorageService.getRefreshToken(), 'new-r');
    expect(await service.recover(old, onExpired: onExpired), same(results.first));
    expect(calls, 1);
    expect(expired, 0);
    await SecureStorageService.init();
    expect(await SecureStorageService.getAccessToken(), 'new-a');
    expect(await SecureStorageService.getRefreshToken(), 'new-r');
  });

  test('definitive rejection clears once', () async {
    service.adapter = (_) async => const TokenRefreshRejected();
    await Future.wait(List.generate(
      4, (_) => service.recover(old, onExpired: onExpired),
    ));
    expect(await SecureStorageService.snapshot(), isNull);
    expect(expired, 1);
  });

  test('transient failure keeps credentials and suppresses immediate storm', () async {
    var calls = 0;
    service.adapter = (_) async {
      calls++;
      return const TokenRefreshUnavailable();
    };
    expect(await service.recover(old, onExpired: onExpired), isNull);
    expect(await service.recover(old, onExpired: onExpired), isNull);
    expect(calls, 1);
    expect(await SecureStorageService.snapshot(), same(old));
    expect(expired, 0);
  });

  test('adapter exception does not clear session', () async {
    service.adapter = (_) async => throw StateError('simulated offline');
    expect(await service.recover(old, onExpired: onExpired), isNull);
    expect(await SecureStorageService.snapshot(), same(old));
  });

  test('malformed success does not overwrite credentials', () async {
    service.adapter = (_) async => const TokenRefreshed(
      TokenPair(accessToken: '', refreshToken: 'new-r'),
    );
    expect(await service.recover(old, onExpired: onExpired), isNull);
    expect(await SecureStorageService.snapshot(), same(old));
  });

  for (final replaceSession in [false, true]) {
    test('late refresh cannot restore logged-out or replaced session: $replaceSession', () async {
      final gate = Completer<TokenRefreshResult>();
      final started = Completer<void>();
      service.adapter = (_) {
        started.complete();
        return gate.future;
      };
      final pending = service.recover(old, onExpired: onExpired);
      await started.future;
      if (replaceSession) {
        await SecureStorageService.saveTokens(
          accessToken: 'other-a', refreshToken: 'other-r',
        );
      } else {
        await SecureStorageService.clearTokens();
      }
      gate.complete(const TokenRefreshed(rotated));
      expect(await pending, isNull);
      expect(await SecureStorageService.getAccessToken(),
          replaceSession ? 'other-a' : null);
      expect(expired, 0);
    });
  }

  test('late rejected refresh cannot clear a new login', () async {
    final gate = Completer<TokenRefreshResult>();
    final started = Completer<void>();
    service.adapter = (_) {
      started.complete();
      return gate.future;
    };
    final pending = service.recover(old, onExpired: onExpired);
    await started.future;
    await SecureStorageService.saveTokens(accessToken: 'other-a');
    gate.complete(const TokenRefreshRejected());
    expect(await pending, isNull);
    expect(await SecureStorageService.getAccessToken(), 'other-a');
    expect(expired, 0);
  });

  test('no adapter preserves the original 401 sign-out fallback', () async {
    expect(await service.recover(old, onExpired: onExpired), isNull);
    expect(await SecureStorageService.snapshot(), isNull);
    expect(expired, 1);
  });
}
