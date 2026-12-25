// Replace `your_app` with the `name:` in pubspec.yaml.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:your_app/core/utils/app_globals.dart';
import 'package:your_app/core/utils/app_language.dart';
import 'package:your_app/core/utils/extensions/context_extension.dart';
import 'package:your_app/core/widgets/app_images.dart';
import 'package:your_app/main.dart';
import 'package:your_app/core/storage/shared_preference_service.dart';
// Startup and auth tests use mocked secure storage.
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:your_app/core/routes/config_router.dart';
import 'package:your_app/core/storage/secure_storage_service.dart';

/// A screen that shows one translated text, so the language test does not
/// depend on any feature's screens.
class _TranslatedText extends StatelessWidget {
  const _TranslatedText();

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Text(context.tr('setting')));
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'first_launch_done': true});
    FlutterSecureStorage.setMockInitialValues({});
    await SharedPreferenceService.init();
    await initializeDateFormatting();
    AppLanguage.init();
  });

  testWidgets('switching language rebuilds the app', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    AppGlobals.navigatorKey.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const _TranslatedText()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Setting'), findsOneWidget);

    await AppLanguage.setLanguage('km');
    await tester.pumpAndSettle();
    expect(find.text('ការកំណត់'), findsOneWidget);
    expect(
      Localizations.localeOf(tester.element(find.byType(_TranslatedText))),
      const Locale('km', 'KH'),
    );
    await AppLanguage.setLanguage('en');
  });

  testWidgets('a missing SVG shows the fallback icon', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AppImage.svg('assets/svgs/missing.svg', width: 24, height: 24),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    expect(find.byIcon(Icons.broken_image), findsOneWidget);
  });

  // AUTH: adapt these tests if removing authentication or replacing the screens.
  group('auth', () {

    testWidgets('signed-out users see the login screen', (tester) async {
      await SecureStorageService.clearTokens();
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(find.text('Login'), findsNWidgets(2));
      expect(find.text('Home'), findsNothing);
    });

    testWidgets('signed-in users skip login, and cannot open it', (
      tester,
    ) async {
      await SecureStorageService.saveTokens(accessToken: 't');
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Login'), findsNothing);

      AppGlobals.navigatorKey.currentContext!.go(AppRoutes.login);
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Login'), findsNothing);
    });

    testWidgets('clearing the tokens (logout) shows the login screen', (
      tester,
    ) async {
      await SecureStorageService.saveTokens(accessToken: 't');
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);

      await SecureStorageService.clearTokens();
      await tester.pumpAndSettle();
      expect(find.text('Login'), findsNWidgets(2));
      expect(find.text('Home'), findsNothing);
    });
  });
}
