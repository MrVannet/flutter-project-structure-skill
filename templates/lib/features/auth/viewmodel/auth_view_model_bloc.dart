import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/fcm_services/analytics/analytics_service.dart';
import '../../../core/network/network_error_model.dart';
import '../../../core/network/result.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../model/auth_model.dart';
import '../repository/auth_repository.dart';

part 'auth_view_model_event.dart';
part 'auth_view_model_state.dart';

class AuthViewModelBloc extends Bloc<AuthViewModelEvent, AuthViewModelState> {
  final AuthRepository _repository;

  /// Clean-up that needs the user's session, run before it is cleared (for
  /// example removing the push token). Set in `main.dart`, so auth does not
  /// depend on other features.
  final Future<void> Function()? _beforeLogout;

  /// Logout must not wait long for the clean-up, or fail because of it.
  static const Duration _beforeLogoutLimit = Duration(seconds: 5);

  AuthViewModelBloc(this._repository, {this._beforeLogout})
    : super(AuthViewModelInitial()) {
    on<AuthLoginSubmitted>(_onLoginSubmitted);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthSessionExpired>((event, emit) {
      if (!SecureStorageService.signedIn.value) emit(AuthViewModelInitial());
    });
  }

  Future<void> _onLoginSubmitted(
    AuthLoginSubmitted event,
    Emitter<AuthViewModelState> emit,
  ) async {
    emit(AuthViewModelLoading());
    final result = await _repository.login(
      LoginRequest(username: event.username, password: event.password),
    );
    switch (result) {
      case Success(:final value):
        AnalyticsService.logLogin();
        emit(AuthViewModelSuccess(value));
      case Failure(:final error):
        emit(AuthViewModelFailure(error));
    }
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthViewModelState> emit,
  ) async {
    try {
      await _beforeLogout?.call().timeout(_beforeLogoutLimit);
    } catch (_) {
      // Signing out matters more than the clean-up.
    }
    await _repository.logout();
    emit(AuthViewModelInitial());
  }
}
