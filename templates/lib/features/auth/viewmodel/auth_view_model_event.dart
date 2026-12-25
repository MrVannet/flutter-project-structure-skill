part of 'auth_view_model_bloc.dart';

@immutable
sealed class AuthViewModelEvent {}

final class AuthLoginSubmitted extends AuthViewModelEvent {
  final String username;
  final String password;

  AuthLoginSubmitted({required this.username, required this.password});
}

final class AuthLogoutRequested extends AuthViewModelEvent {}

final class AuthSessionExpired extends AuthViewModelEvent {}
