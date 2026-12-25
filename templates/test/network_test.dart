// Replace `your_app` with the `name:` in pubspec.yaml.
// Run with: flutter test --dart-define-from-file=test/test_config.json
// A local server on the port in test_config.json stands in for the API, and
// a fake "public internet" runs on the next port. The groups share those
// ports, so they live in this one file: test files run in parallel, the
// groups of one file in order.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:your_app/core/configs/config_reader.dart';
import 'package:your_app/core/network/app_services.dart';
import 'package:your_app/core/network/check_internet_service.dart';
import 'package:your_app/core/network/helper_service.dart';
import 'package:your_app/core/network/result.dart';
import 'package:your_app/core/network/token/token_refresh_model.dart';
import 'package:your_app/core/storage/session_model.dart';
import 'package:your_app/core/utils/constants.dart';
import 'package:your_app/core/storage/secure_storage_service.dart';
import 'package:your_app/core/storage/shared_preference_service.dart';
// AUTH: delete these four imports with the auth group below.
import 'package:flutter/material.dart';
import 'package:your_app/features/auth/model/auth_model.dart';
import 'package:your_app/features/auth/repository/auth_repository.dart';
import 'package:your_app/main.dart' as app;

const _hasConfig = bool.hasEnvironment('root_api');
const _needsConfig = 'Run with --dart-define-from-file=test/test_config.json';

void main() {
  group('network', skip: _hasConfig ? false : _needsConfig, () {
    late int apiPort;
    late HttpServer api;
    var sessionEnds = 0;
    var replayRequests = 0;
    var writeRequests = 0;
    var always401Requests = 0;

    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      HttpOverrides.global = null; // real HTTP to the local servers
      SharedPreferences.setMockInitialValues({'first_launch_done': true});
      FlutterSecureStorage.setMockInitialValues({});
      await SharedPreferenceService.init();
      ConfigReader.initialize();
      // No real internet in tests: the only public endpoint refuses.
      CheckInternetService.publicEndpoints = ['http://127.0.0.1:1/'];
      AppService.onSessionExpired = () => sessionEnds++;
      apiPort = Uri.parse(ConfigReader.host()).port;
      api = await HttpServer.bind('127.0.0.1', apiPort);
      api.listen((req) async {
        final body = await utf8.decoder.bind(req).join();
        final res = req.response..headers.contentType = ContentType.json;
        if (req.uri.path == '/api/me') {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          res.statusCode = 401;
          res.write('{"message":"expired"}');
        } else if (req.uri.path == '/api/replay') {
          replayRequests++;
          if (req.headers.value('authorization') == 'Bearer refreshed' &&
              req.uri.queryParameters['id'] == '42') {
            res.write('{}');
          } else {
            res.statusCode = 401;
            res.write('{"message":"expired"}');
          }
        } else if (req.uri.path == '/api/write') {
          writeRequests++;
          res.statusCode = 401;
          res.write('{"message":"expired"}');
        } else if (req.uri.path == '/api/always401') {
          always401Requests++;
          res.statusCode = 401;
          res.write('{"message":"expired"}');
        } else if (req.uri.path == '/api/auth/login') {
          final user = (jsonDecode(body) as Map)['username'];
          if (user == 'bad') {
            res.statusCode = 401;
            res.write('{"message":"wrong password"}');
          } else {
            res.write(user == 'good' ? '{"access_token":"new"}' : '{}');
          }
        } else {
          res.statusCode = 404;
        }
        await res.close();
      });
    });

    AppService me() => AppService(httpMethods: HttpMethods.get, endPoint: 'me');

    Future<int> failureCode(String endPoint) async {
      final r = await AppService(
        httpMethods: HttpMethods.get,
        endPoint: endPoint,
      ).send();
      return (r as Failure).error.statusCode;
    }

    group('AppService', () {
      test('concurrent 401s end the session once', () async {
        await SecureStorageService.saveTokens(accessToken: 'old');
        final before = sessionEnds;
        final results = await Future.wait([
          me().send(),
          me().send(),
          me().send(),
        ]);
        expect(results, everyElement(isA<Failure<HttpResponse>>()));
        expect((results.first as Failure).error.statusCode, 401);
        expect((results.first as Failure).error.description, 'expired');
        expect(await SecureStorageService.getAccessToken(), isNull);
        expect(sessionEnds, before + 1);
        await me().send(); // signed out now: no token sent, no second end
        expect(sessionEnds, before + 1);
      });
    });

    group('automatic refresh and safe replay', () {
      var refreshCalls = 0;
      setUp(() async {
        refreshCalls = 0;
        replayRequests = 0;
        writeRequests = 0;
        always401Requests = 0;
        await SecureStorageService.saveTokens(
          accessToken: 'expired', refreshToken: 'refresh-old',
        );
        AppService.tokenRefreshAdapter = (token) async {
          expect(token, 'refresh-old');
          refreshCalls++;
          await Future<void>.delayed(const Duration(milliseconds: 30));
          return const TokenRefreshed(TokenPair(
            accessToken: 'refreshed', refreshToken: 'refresh-new',
          ));
        };
      });
      tearDown(() async {
        AppService.tokenRefreshAdapter = null;
        await SecureStorageService.clearTokens();
      });

      test('concurrent GET 401s replay using fresh token and original query', () async {
        final results = await Future.wait(List.generate(4, (_) => AppService(
          httpMethods: HttpMethods.get,
          endPoint: 'replay',
          queryParameters: {'id': '42'},
        ).send()));
        expect(results, everyElement(isA<Success<HttpResponse>>()));
        expect(refreshCalls, 1);
        expect(replayRequests, inInclusiveRange(5, 8));
        expect(await SecureStorageService.getRefreshToken(), 'refresh-new');
      });

      test('POST is never replayed automatically', () async {
        final result = await AppService(
          httpMethods: HttpMethods.post, endPoint: 'write', data: {'x': 1},
        ).send();
        expect(result, isA<Failure<HttpResponse>>());
        expect(writeRequests, 1);
        expect(refreshCalls, 1);
      });

      test('a replayed GET still returning 401 stops after one retry', () async {
        final result = await AppService(
          httpMethods: HttpMethods.get, endPoint: 'always401',
        ).send();
        expect(result, isA<Failure<HttpResponse>>());
        expect(always401Requests, 2);
        expect(refreshCalls, 1);
        expect(await SecureStorageService.getAccessToken(), 'refreshed');
      });

      test('unauthenticated 401 never invokes refresh', () async {
        final result = await AppService(
          httpMethods: HttpMethods.get, endPoint: 'always401', authenticated: false,
        ).send();
        expect(result, isA<Failure<HttpResponse>>());
        expect(always401Requests, 1);
        expect(refreshCalls, 0);
      });
    });

    // AUTH: delete this group (and the four AUTH imports) when the app has
    // no login. 'Login', 'Login successful' and 'Home' are the template
    // texts: update them when you replace the home feature and routes in
    // config_router.dart or the login screen.
    group('auth', () {
      Future<Result<AuthModel>> login(String user) =>
          AuthRepository().login(LoginRequest(username: user, password: 'x'));

      test('a response without a usable token is not a login', () {
        expect(AuthModel.fromJson({}).isValid, isFalse);
        expect(AuthModel.fromJson({'access_token': 5}).isValid, isFalse);
        expect(AuthModel.fromJson({'accessToken': 'abc'}).isValid, isTrue);
      });

      test('wrong password does not end a session', () async {
        final before = sessionEnds;
        final r = await login('bad');
        expect((r as Failure).error.description, 'wrong password');
        expect(sessionEnds, before);
      });

      test('2xx without a token fails and saves nothing', () async {
        await SecureStorageService.clearTokens();
        expect(await login('empty'), isA<Failure<AuthModel>>());
        expect(await SecureStorageService.getAccessToken(), isNull);
      });

      test('good login saves the token', () async {
        final r = await login('good');
        expect((r as Success<AuthModel>).value.accessToken, 'new');
        expect(await SecureStorageService.getAccessToken(), 'new');
      });

      test(
        'wrong password with a stale stored token keeps the session',
        () async {
          await SecureStorageService.saveTokens(accessToken: 'stale');
          final before = sessionEnds;
          final r = await login('bad');
          expect((r as Failure).error.statusCode, 401);
          expect(sessionEnds, before);
          expect(await SecureStorageService.getAccessToken(), 'stale');
        },
      );

      // One test, because main() can only be started once per process: a second
      // runApp draws its first frame at the previous test's (later) time.
      testWidgets('real main(): login opens home, then a 401 returns to login', (
        tester,
      ) async {
        // Start the app on the test clock: the splash spinner must not tick on
        // the real clock first (see runAsync) and the fake one afterwards.
        await SecureStorageService.clearTokens();
        await app.main();
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField).first, 'good');
        await tester.enterText(find.byType(TextFormField).last, 'secret1');
        await tester.tap(find.text('Login').last);
        // The request and the route clean-up run in the real zone: give it
        // turns while pumping.
        var sawSuccess = false;
        for (var i = 0; i < 8; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump(const Duration(milliseconds: 500));
          sawSuccess |= find.text('Login successful').evaluate().isNotEmpty;
        }
        await tester.pumpAndSettle();
        // The login screen's listener ran before the redirect removed it.
        expect(sawSuccess, isTrue, reason: 'success snackbar shown');
        expect(find.text('Home'), findsOneWidget);
        expect(find.byType(TextFormField), findsNothing, reason: 'login gone');
        expect(
          await tester.runAsync(SecureStorageService.getAccessToken),
          'new',
        );

        // The server now rejects the session.
        await tester.runAsync(() => me().send());
        // Navigation started in runAsync's real zone, so route clean-up
        // callbacks run there: give that zone turns while pumping.
        for (var i = 0; i < 5; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump(const Duration(milliseconds: 500));
        }
        await tester.pumpAndSettle();
        expect(find.text('Login'), findsNWidgets(2));
        expect(find.text('Home'), findsNothing);
        expect(
          await tester.runAsync(SecureStorageService.getAccessToken),
          isNull,
        );
        // Let the HTTP client's idle-connection timer run out.
        await tester.pump(const Duration(seconds: 5));
      });
    });

    group('CheckInternetService', () {
      late HttpServer internet;
      var internetHeads = 0;

      setUpAll(() async {
        await api.close(force: true); // from here on, the API is down
        internet = await HttpServer.bind('127.0.0.1', apiPort + 1);
        internet.listen((req) {
          if (req.method == 'HEAD') internetHeads++;
          req.response.close();
        });
      });

      tearDownAll(() => internet.close(force: true));

      test('API down, internet up (one provider blocked): server '
          'unavailable, one shared check for a burst of failures', () async {
        // 127.0.0.1:1 refuses, like a provider blocked in the user's region.
        CheckInternetService.publicEndpoints = [
          'http://127.0.0.1:1/',
          'http://127.0.0.1:${apiPort + 1}/',
        ];
        CheckInternetService.resetCache();
        final codes = await Future.wait(
          List.generate(5, (_) => failureCode('me')),
        );
        expect(codes, everyElement(Constants.codeServerUnavailable));
        expect(internetHeads, 1);
        expect(await failureCode('me'), Constants.codeServerUnavailable);
        expect(internetHeads, 1, reason: 'result reused within cache window');
      });

      test('API reachable but too slow: request timed out', () async {
        final slowApi = await HttpServer.bind('127.0.0.1', apiPort);
        slowApi.listen((req) {
          // Answer the connectivity HEAD; never answer the real request.
          if (req.method == 'HEAD') req.response.close();
        });
        CheckInternetService.resetCache();
        expect(await failureCode('slow'), Constants.codeTimeout);
        await slowApi.close(force: true);
      }, timeout: const Timeout(Duration(seconds: 60)));

      test('nothing reachable: no internet', () async {
        CheckInternetService.publicEndpoints = ['http://127.0.0.1:1/'];
        CheckInternetService.resetCache();
        expect(await failureCode('me'), Constants.codeNetwork);
      });
    });
  });
}
