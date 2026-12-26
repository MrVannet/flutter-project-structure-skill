import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_performance/firebase_performance.dart';
import 'package:flutter/foundation.dart';

import '../../configs/config_reader.dart';
import '../../configs/firebase_setup.dart';
import '../../utils/helpers/endpoint_helper.dart';

typedef HttpMetricFactory = HttpMetric Function(String url, HttpMethod method);

/// Times app startup and API calls with Firebase Performance Monitoring when
/// `performance_enabled` is true. Only release builds are measured: debug
/// builds are much slower.
abstract class PerformanceService {
  static HttpMetricFactory? _newMetric;

  /// Call after `ConfigReader.initialize()`, before the first request.
  static Future<void> initialize() async {
    if (!ConfigReader.performanceEnabled) return;
    await FirebaseSetup.ensureInitialized();
    final performance = FirebasePerformance.instance;
    // Native collection is off by default (AndroidManifest.xml, Info.plist).
    // The device remembers this value, so debug builds must turn it off again.
    await performance.setPerformanceCollectionEnabled(kReleaseMode);
    if (kReleaseMode) _newMetric = performance.newHttpMetric;
  }

  @visibleForTesting
  static set metricFactory(HttpMetricFactory? factory) => _newMetric = factory;

  /// Runs [request] and reports its time, status code and size. The query is
  /// left out and IDs are replaced. Firebase drops calls without a status code,
  /// such as timeouts.
  static Future<Response<dynamic>> measure({
    required String method,
    required String endPoint,
    required Future<Response<dynamic>> Function() request,
  }) async {
    final newMetric = _newMetric;
    final httpMethod = _methods[method.toUpperCase()];
    if (newMetric == null || httpMethod == null) return request();

    final metric = newMetric(
      ConfigReader.rootApi() +
          EndpointHelper.withoutIds(endPoint, placeholder: 'id'),
      httpMethod,
    );
    // Not awaited: measuring must not delay the request, or break it.
    final started = metric.start().then((_) => true, onError: (_) => false);
    try {
      final response = await request();
      unawaited(_finish(metric, started, response));
      return response;
    } on DioException catch (e) {
      unawaited(_finish(metric, started, e.response));
      rethrow;
    }
  }

  static const Map<String, HttpMethod> _methods = {
    'GET': HttpMethod.Get,
    'POST': HttpMethod.Post,
    'PUT': HttpMethod.Put,
    'DELETE': HttpMethod.Delete,
  };

  static Future<void> _finish(
    HttpMetric metric,
    Future<bool> started,
    Response<dynamic>? response,
  ) async {
    if (!await started) return;
    final headers = response?.headers;
    metric
      ..httpResponseCode = response?.statusCode
      ..responseContentType = headers?.value(Headers.contentTypeHeader)
      ..responsePayloadSize = int.tryParse(
        headers?.value(Headers.contentLengthHeader) ?? '',
      );
    try {
      await metric.stop();
    } catch (_) {
      // A lost measurement is not a problem for the user.
    }
  }
}
