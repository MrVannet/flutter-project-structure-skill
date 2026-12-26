// Push registration with fake permission, token and backend: no Firebase calls.
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:your_app/core/fcm_services/fcm_config/local_notification_service.dart';
import 'package:your_app/core/storage/secure_storage_service.dart';
import 'package:your_app/core/storage/shared_preference_service.dart';
import 'package:your_app/core/utils/app_language.dart';
import 'package:your_app/features/auth/view/login_screen.dart';
import 'package:your_app/features/home_screen/view/home_screen.dart';
import 'package:your_app/features/notification/repository/notification_repository.dart';
import 'package:your_app/features/notification/viewmodel/notification_view_model_cubit.dart';
import 'package:your_app/features/notification/viewmodel/notification_view_model_state.dart';
import 'package:your_app/main.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRepository implements NotificationRepository {
  bool result = true;
  Future<void>? removeGate;
  Future<void>? saveGate;
  final saved = <String>[];
  final removed = <String>[];

  /// Whether the user was still signed in when the token was removed.
  bool? signedInOnRemove;

  @override
  Future<bool> saveToken(String token) async {
    saved.add(token);
    await saveGate;
    return result;
  }

  @override
  Future<bool> removeToken(String token) async {
    removed.add(token);
    signedInOnRemove = SecureStorageService.signedIn.value;
    await removeGate;
    return true;
  }
}

class _FakePhone implements LocalNotificationService {
  final shown = <String>[];
  int cleared = 0;

  @override
  Future<void> initialize({
    required void Function(Map<String, dynamic> data) onTap,
  }) async {}

  @override
  Future<void> show({
    required String title,
    required String body,
    Map<String, dynamic> data = const {},
  }) async => shown.add('$title|$body|$data');

  @override
  Future<void> clear() async => cleared++;
}

void main() {
  late _FakePhone phone;
  late _FakeRepository repository;
  late List<String?> tokens;
  var permission = true;
  var permissionRequests = 0;

  NotificationViewModelCubit build({Future<bool> Function()? ask}) =>
      NotificationViewModelCubit(
        requestPermission:
            ask ??
            () async {
              permissionRequests++;
              return permission;
            },
        getToken: () async =>
            tokens.length > 1 ? tokens.removeAt(0) : tokens.first,
        repository: repository,
        retryDelay: const Duration(milliseconds: 1),
      );

  setUp(() {
    repository = _FakeRepository();
    phone = _FakePhone();
    tokens = ['token-1'];
    permission = true;
    permissionRequests = 0;
  });

  group('cubit', () {
    test('saves the token after permission is granted', () async {
      final cubit = build();
      await cubit.onSignedIn();
      expect(repository.saved, ['token-1']);
      expect(cubit.state, NotificationViewModelState.registered);
      await cubit.close();
    });

    test('denied permission never reads or saves a token', () async {
      permission = false;
      final cubit = build();
      await cubit.onSignedIn();
      expect(repository.saved, isEmpty);
      expect(cubit.state, NotificationViewModelState.denied);
      await cubit.close();
    });

    test('retries while the token is not ready (APNs)', () async {
      tokens = [null, null, 'late'];
      final cubit = build();
      await cubit.onSignedIn();
      expect(repository.saved, ['late']);
      await cubit.close();
    });

    test('gives up after the retries, then uses a later token', () async {
      tokens = [null];
      final cubit = build();
      await cubit.onSignedIn();
      expect(cubit.state, NotificationViewModelState.waitingForToken);
      await cubit.onTokenChanged('later');
      expect(repository.saved, ['later']);
      expect(cubit.state, NotificationViewModelState.registered);
      await cubit.close();
    });

    test('a changed token is saved, an unchanged one is not resent', () async {
      final cubit = build();
      await cubit.onSignedIn();
      await cubit.onTokenChanged('token-1');
      await cubit.onTokenChanged('token-2');
      expect(repository.saved, ['token-1', 'token-2']);
      await cubit.close();
    });

    test('a token reported twice at once is sent once', () async {
      final gate = Completer<void>();
      repository.saveGate = gate.future;
      final cubit = build();
      final pending = cubit.onSignedIn();
      await pumpEventQueue();
      await cubit.onTokenChanged('token-1');
      gate.complete();
      await pending;
      expect(repository.saved, ['token-1']);
      expect(cubit.state, NotificationViewModelState.registered);
      await cubit.close();
    });

    test('a token change while signed out is ignored', () async {
      final cubit = build();
      await cubit.onTokenChanged('token-1');
      expect(repository.saved, isEmpty);
      await cubit.close();
    });

    test('the unconnected backend is not reported as registered', () async {
      repository.result = false;
      final cubit = build();
      await cubit.onSignedIn();
      expect(cubit.state, NotificationViewModelState.tokenReady);
      await cubit.close();
    });

    test('signing out while permission is pending saves nothing', () async {
      final answer = Completer<bool>();
      final cubit = build(ask: () => answer.future);
      final pending = cubit.onSignedIn();
      cubit.onSignedOut();
      answer.complete(true);
      await pending;
      expect(repository.saved, isEmpty);
      expect(cubit.state, NotificationViewModelState.idle);
      await cubit.close();
    });

    test('an error is reported and signing in again recovers', () async {
      var calls = 0;
      final cubit = build(
        ask: () async => ++calls == 1 ? throw StateError('simulated') : true,
      );
      await cubit.onSignedIn();
      expect(cubit.state, NotificationViewModelState.failure);
      await cubit.onSignedIn();
      expect(cubit.state, NotificationViewModelState.registered);
      await cubit.close();
    });
  });

  group('phone notifications (Android)', () {
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    late List<MethodCall> calls;
    late List<Map<String, dynamic>> taps;
    Map<String, Object?>? launch;
    Object? failure;

    TestDefaultBinaryMessenger messenger() =>
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    MethodCall sent(String name) => calls.singleWhere((c) => c.method == name);

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      calls = [];
      taps = [];
      launch = null;
      failure = null;
      messenger().setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (failure != null) throw failure!;
        return switch (call.method) {
          'initialize' => true,
          'getNotificationAppLaunchDetails' => launch,
          _ => null,
        };
      });
    });
    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      messenger().setMockMethodCallHandler(channel, null);
    });

    test(
      'uses the channel and icon that the manifest gives Firebase',
      () async {
        final file = File('android/app/src/main/AndroidManifest.xml');
        final service = LocalNotificationService();
        await service.initialize(onTap: taps.add);
        expect(
          (sent('initialize').arguments as Map)['defaultIcon'],
          'ic_notification',
        );
        expect(
          (sent('createNotificationChannel').arguments as Map)['id'],
          LocalNotificationService.channelId,
        );
        if (!file.existsSync()) return; // iOS-only project
        final manifest = file.readAsStringSync();
        expect(manifest, contains('"${LocalNotificationService.channelId}"'));
        expect(manifest, contains('"@drawable/ic_notification"'));
      },
    );

    test('shows each push separately and returns its data on tap', () async {
      final service = LocalNotificationService();
      await service.show(title: 'Too early', body: '');
      expect(calls, isEmpty);

      await service.initialize(onTap: taps.add);
      await service.show(title: 'A', body: 'text', data: {'id': '7'});
      await service.show(title: 'B', body: '');
      final shows = calls.where((c) => c.method == 'show').toList();
      final first = shows.first.arguments as Map;
      expect(first['title'], 'A');
      expect(first['id'], isNot((shows.last.arguments as Map)['id']));

      await messenger().handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(
          MethodCall('didReceiveNotificationResponse', {
            'notificationId': first['id'],
            'notificationResponseType': 0,
            'payload': first['payload'],
          }),
        ),
        (_) {},
      );
      expect(taps, [
        {'id': '7'},
      ]);
    });

    test('reports the tap that started the app', () async {
      launch = {
        'notificationLaunchedApp': true,
        'notificationResponse': {
          'notificationId': 1,
          'notificationResponseType': 0,
          'payload': '{"id":"9"}',
        },
      };
      await LocalNotificationService().initialize(onTap: taps.add);
      expect(taps, [
        {'id': '9'},
      ]);
    });

    test('a failing plugin never stops the app', () async {
      failure = PlatformException(code: 'simulated');
      final service = LocalNotificationService();
      await service.initialize(onTap: taps.add);
      await service.show(title: 'A', body: '');
      await service.clear();
      expect(taps, isEmpty);
    });
  });

  group('app', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({'first_launch_done': true});
      FlutterSecureStorage.setMockInitialValues({});
      await SharedPreferenceService.init();
      await SecureStorageService.init();
      await initializeDateFormatting();
      AppLanguage.init();
    });

    testWidgets('asks only after sign-in, removes the token before logout', (
      tester,
    ) async {
      final cubit = build();
      await tester.pumpWidget(MyApp(notifications: cubit));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(permissionRequests, 0);

      await SecureStorageService.saveTokens(accessToken: 'test');
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(permissionRequests, 1);
      expect(repository.saved, ['token-1']);

      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(repository.removed, ['token-1']);
      expect(repository.signedInOnRemove, isTrue);
      expect(cubit.state, NotificationViewModelState.idle);
    });

    testWidgets('a push while the app is open is shown, cleared on logout', (
      tester,
    ) async {
      await SecureStorageService.saveTokens(accessToken: 'test');
      final cubit = build();
      await tester.pumpWidget(
        MyApp(notifications: cubit, localNotifications: phone),
      );
      await tester.pumpAndSettle();

      cubit.onForegroundMessage(
        title: 'Order 1',
        body: 'On the way',
        data: {'id': '1'},
      );
      await tester.pumpAndSettle();
      expect(phone.shown, ['Order 1|On the way|{id: 1}']);
      expect(phone.cleared, 0);

      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      expect(phone.cleared, 1);
    });

    testWidgets('nothing is shown when signed out, denied or without text', (
      tester,
    ) async {
      final cubit = build();
      await tester.pumpWidget(
        MyApp(notifications: cubit, localNotifications: phone),
      );
      await tester.pumpAndSettle();
      cubit.onForegroundMessage(title: 'Signed out');

      permission = false;
      await SecureStorageService.saveTokens(accessToken: 'test');
      await tester.pumpAndSettle();
      cubit.onForegroundMessage(title: 'Denied');

      permission = true;
      await cubit.onSignedIn();
      cubit.onForegroundMessage(title: ' ');
      await tester.pumpAndSettle();
      expect(phone.shown, isEmpty);
      expect(phone.cleared, 0); // starting signed out clears nothing
    });

    testWidgets('a stuck token removal does not block logout', (tester) async {
      repository.removeGate = Completer<void>().future; // never completes
      await SecureStorageService.saveTokens(accessToken: 'test');
      await tester.pumpWidget(MyApp(notifications: build()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Log out'));
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });
}
