// Performance is off here: no Firebase calls.
import 'package:dio/dio.dart';
import 'package:firebase_performance/firebase_performance.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:your_app/core/configs/config_reader.dart';
import 'package:your_app/core/fcm_services/performance/performance_service.dart';
import 'package:your_app/core/utils/helpers/endpoint_helper.dart';

class _FakeMetric implements HttpMetric {
  _FakeMetric(this.call, {this.broken = false});

  final String call;
  final bool broken;
  bool stopped = false;

  @override
  int? httpResponseCode;
  @override
  int? responsePayloadSize;
  @override
  String? responseContentType;

  @override
  Future<void> start() async {
    if (broken) throw StateError('local simulated error');
  }

  @override
  Future<void> stop() async => stopped = true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final options = RequestOptions(path: 'items');

  Future<Response<dynamic>> measure(String method, String endPoint, int code) =>
      PerformanceService.measure(
        method: method,
        endPoint: endPoint,
        request: () async {
          final response = Response<dynamic>(
            requestOptions: options,
            statusCode: code,
          );
          if (code < 400) return response;
          throw DioException(requestOptions: options, response: response);
        },
      );

  test('IDs and queries are left out of endpoint names', () {
    expect(EndpointHelper.withoutIds('items/7?q=secret'), 'items/{id}');
    expect(
      EndpointHelper.withoutIds(
        'users/3f2504e0-4f89-11d3-9a0c-0305e82c3301/orders',
        placeholder: 'id',
      ),
      'users/id/orders',
    );
    expect(EndpointHelper.withoutIds('auth/login'), 'auth/login');
  });

  test('requests still run when the setting is off', () async {
    expect(ConfigReader.performanceEnabled, isFalse);
    await PerformanceService.initialize();
    expect((await measure('get', 'items', 200)).statusCode, 200);
  });

  test('measures answers and errors, and never breaks a request', () async {
    final metrics = <_FakeMetric>[];
    var broken = false;
    addTearDown(() => PerformanceService.metricFactory = null);
    PerformanceService.metricFactory = (url, method) {
      final metric = _FakeMetric('${method.name} $url', broken: broken);
      metrics.add(metric);
      return metric;
    };

    await measure('get', 'items/7?q=secret', 200);
    await expectLater(
      measure('post', 'auth/login', 500),
      throwsA(isA<DioException>()),
    );
    await pumpEventQueue();
    final root = ConfigReader.rootApi();
    expect(metrics.map((m) => (m.call, m.httpResponseCode, m.stopped)), [
      ('Get ${root}items/id', 200, true),
      ('Post ${root}auth/login', 500, true),
    ]);

    broken = true;
    expect((await measure('get', 'items', 200)).statusCode, 200);
    await pumpEventQueue();
    expect(metrics.last.stopped, isFalse);
  });
}
