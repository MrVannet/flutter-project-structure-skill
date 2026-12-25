import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../configs/config_reader.dart';

enum ConnectionStatus {
  /// The API host answers: the device is online and the server is up.
  hostReachable,

  /// The API host does not answer, but the internet does: the server is down.
  hostDown,

  /// Nothing answers: the device is offline.
  offline,
}

/// Tells "no internet" apart from "our server is down". Run it only after a
/// request failed to connect.
class CheckInternetService {
  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 5),
      // Any HTTP answer (even 404 / 405) proves the target is reachable.
      validateStatus: (_) => true,
    ),
  );

  /// Checked only when the API host fails. Several providers, so one being
  /// blocked in a region does not make the device look offline.
  @visibleForTesting
  static List<String> publicEndpoints = const [
    'https://1.1.1.1/',
    'https://www.google.com/',
    'https://www.baidu.com/',
  ];

  /// How long a result is reused, so a burst of failed requests makes one
  /// check instead of one each.
  static const Duration _cacheFor = Duration(seconds: 5);

  static Future<ConnectionStatus>? _inFlight;
  static ConnectionStatus? _last;
  static DateTime? _lastAt;

  static Future<ConnectionStatus> check() {
    final last = _last;
    final lastAt = _lastAt;
    if (last != null &&
        lastAt != null &&
        DateTime.now().difference(lastAt) < _cacheFor) {
      return Future.value(last);
    }
    return _inFlight ??= _run().whenComplete(() => _inFlight = null);
  }

  /// True unless the device is offline.
  static Future<bool> checkDataConnection() async =>
      await check() != ConnectionStatus.offline;

  @visibleForTesting
  static void resetCache() {
    _last = null;
    _lastAt = null;
  }

  static Future<ConnectionStatus> _run() async {
    final status = await _reachable(ConfigReader.host())
        ? ConnectionStatus.hostReachable
        : await _anyReachable(publicEndpoints)
        ? ConnectionStatus.hostDown
        : ConnectionStatus.offline;
    _last = status;
    _lastAt = DateTime.now();
    return status;
  }

  static Future<bool> _reachable(String url) async {
    try {
      await _dio.head<void>(url);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// True as soon as one URL answers; false when all have failed.
  static Future<bool> _anyReachable(List<String> urls) {
    if (urls.isEmpty) return Future.value(false);
    final result = Completer<bool>();
    var pending = urls.length;
    for (final url in urls) {
      _reachable(url).then((ok) {
        pending--;
        if (result.isCompleted) return;
        if (ok) {
          result.complete(true);
        } else if (pending == 0) {
          result.complete(false);
        }
      });
    }
    return result.future;
  }
}
