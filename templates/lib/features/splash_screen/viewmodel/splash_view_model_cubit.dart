import 'package:flutter_bloc/flutter_bloc.dart';

import 'splash_view_model_state.dart';

class SplashViewModelCubit extends Cubit<SplashViewModelState> {
  SplashViewModelCubit({
    required this._initialize,
    this._timeout = const Duration(seconds: 10),
  }) : super(SplashViewModelState.loading);

  final Future<void> Function() _initialize;

  /// Longest wait for startup, so stuck device storage shows Retry instead of
  /// an endless spinner. It is a limit, not a delay.
  final Duration _timeout;
  bool _running = false;

  /// Starts once, or retries after failure. Never uses a fixed splash delay.
  Future<void> start() async {
    if (isClosed || _running || state == SplashViewModelState.ready) return;
    _running = true;
    emit(SplashViewModelState.loading);
    try {
      await _initialize().timeout(_timeout);
      if (!isClosed) emit(SplashViewModelState.ready);
    } catch (_) {
      // Do not reveal credentials or raw platform errors.
      if (!isClosed) emit(SplashViewModelState.failure);
    } finally {
      _running = false;
    }
  }
}
