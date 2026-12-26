import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:your_app/core/configs/config_reader.dart';
import 'package:your_app/core/fcm_services/crash_reporting/crash_reporting_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('does nothing when the setting is off', () async {
    expect(ConfigReader.crashlyticsEnabled, isFalse);
    final before = FlutterError.onError;
    await CrashReportingService.initialize();
    expect(FlutterError.onError, same(before));
  });

  test('removes request and response content from error text', () {
    final request = RequestOptions(path: 'https://host/users?token=secret');
    final dio = CrashReportingService.describe(
      DioException(
        requestOptions: request,
        type: DioExceptionType.badResponse,
        message: 'secret',
        response: Response(requestOptions: request, statusCode: 500),
      ),
    );
    expect(dio, 'DioException: badResponse, status 500');
    expect(
      CrashReportingService.describe(
        const FormatException('bad', '{"token":"secret"}'),
      ),
      isNot(contains('secret')),
    );
    expect(
      CrashReportingService.describe(StateError('No element')),
      contains('No element'),
    );
  });

  test('reports framework and async errors, and survives a failed report', () {
    final oldFlutter = FlutterError.onError;
    final oldPlatform = PlatformDispatcher.instance.onError;
    addTearDown(() {
      FlutterError.onError = oldFlutter;
      PlatformDispatcher.instance.onError = oldPlatform;
    });
    final sent = <String>[];
    var shown = 0;
    FlutterError.onError = (_) => shown++;
    CrashReportingService.installHandlers((error, stack) async {
      sent.add(error);
      throw Exception('offline');
    });

    FlutterError.onError!(FlutterErrorDetails(exception: StateError('one')));
    FlutterError.onError!(
      FlutterErrorDetails(exception: StateError('quiet'), silent: true),
    );
    final handled = PlatformDispatcher.instance.onError!(
      StateError('two'),
      StackTrace.current,
    );

    expect(sent, ['Bad state: one', 'Bad state: two']);
    expect(shown, 2);
    expect(handled, isFalse);
  });
}
