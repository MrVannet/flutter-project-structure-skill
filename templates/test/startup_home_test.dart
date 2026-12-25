// All startup and home tests use local state; no backend/Firebase calls.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:your_app/core/routes/config_router.dart';
import 'package:your_app/core/utils/app_globals.dart';
import 'package:your_app/core/utils/app_language.dart';
import 'package:your_app/features/auth/view/login_screen.dart';
import 'package:your_app/features/home_screen/view/home_screen.dart';
import 'package:your_app/features/home_screen/viewmodel/home_view_model_cubit.dart';
import 'package:your_app/features/home_screen/viewmodel/home_view_model_state.dart';
import 'package:your_app/features/splash_screen/view/splash_screen.dart';
import 'package:your_app/features/splash_screen/viewmodel/splash_view_model_cubit.dart';
import 'package:your_app/features/splash_screen/viewmodel/splash_view_model_state.dart';
import 'package:your_app/main.dart';
import 'package:your_app/core/storage/secure_storage_service.dart';
import 'package:your_app/core/storage/shared_preference_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({'first_launch_done': true});
    FlutterSecureStorage.setMockInitialValues({});
    await SharedPreferenceService.init();
    await SecureStorageService.init();
    await initializeDateFormatting();
    AppLanguage.init();
  });

  for (final signedIn in [false, true]) {
    testWidgets('startup gates home until session restored: $signedIn', (tester) async {
      if (signedIn) await SecureStorageService.saveTokens(accessToken: 'test');
      final gate = Completer<void>();
      await tester.pumpWidget(MyApp(
        initializeSession: () async {
          await gate.future;
          await SecureStorageService.init();
        },
      ));
      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);
      expect(find.byType(LoginScreen), findsNothing);

      AppGlobals.navigatorKey.currentContext!.go(AppRoutes.home);
      await tester.pump();
      expect(find.byType(SplashScreen), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(SplashScreen), findsNothing);
      expect(find.byType(HomeScreen), signedIn ? findsOneWidget : findsNothing);
      expect(find.byType(LoginScreen), signedIn ? findsNothing : findsOneWidget);
    });
  }

  testWidgets('failed startup stays on splash and retry recovers', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(MyApp(
      initializeSession: () async {
        if (++attempts == 1) throw StateError('local simulated error');
        await SecureStorageService.init();
      },
    ));
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('stuck startup shows retry after the timeout, then recovers', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      MyApp(
        initializeSession: () => ++attempts == 1
            ? Completer<void>()
                  .future // never completes
            : SecureStorageService.init(),
      ),
    );
    await tester.pump(const Duration(seconds: 9));
    expect(find.text('Retry'), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(find.text('Retry'), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('home changes language, works on compact/wide layout, logs out', (tester) async {
    await SecureStorageService.saveTokens(accessToken: 'test');
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);

    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final size in [const Size(320, 640), const Size(1100, 800)]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    await tester.tap(find.text('ភាសាខ្មែរ'));
    await tester.pumpAndSettle();
    expect(find.text('ទំព័រដើម'), findsOneWidget);
    expect(SharedPreferenceService.getAppLanguage(), 'km');
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);

    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
    expect(await SecureStorageService.snapshot(), isNull);
  });

  test('splash suppresses duplicate startup and can close while pending', () async {
    final gate = Completer<void>();
    var calls = 0;
    final cubit = SplashViewModelCubit(initialize: () {
      calls++;
      return gate.future;
    });
    final pending = cubit.start();
    await cubit.start();
    expect(calls, 1);
    expect(cubit.state, SplashViewModelState.loading);
    await cubit.close();
    gate.complete();
    await pending;
  });

  test('home language failure is recoverable', () async {
    var calls = 0;
    final cubit = HomeViewModelCubit(setLanguage: (_) async {
      if (++calls == 1) throw StateError('local simulated error');
    });
    await cubit.changeLanguage('km');
    expect(cubit.state, HomeViewModelState.failure);
    await cubit.changeLanguage('km');
    expect(cubit.state, HomeViewModelState.idle);
    await cubit.close();
  });
}
