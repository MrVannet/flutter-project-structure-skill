part of 'auth_view_model_bloc.dart';

@immutable
sealed class AuthViewModelState {}

final class AuthViewModelInitial extends AuthViewModelState {}

final class AuthViewModelLoading extends AuthViewModelState {}

final class AuthViewModelSuccess extends AuthViewModelState {
  final AuthModel auth;

  AuthViewModelSuccess(this.auth);
}

final class AuthViewModelFailure extends AuthViewModelState {
  final NetworkErrorModel error;

  AuthViewModelFailure(this.error);
}
