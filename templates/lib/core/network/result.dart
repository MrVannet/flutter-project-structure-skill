import 'network_error_model.dart';

/// Outcome of a network call: [Success] with a value, or [Failure] with a
/// [NetworkErrorModel]. Match it with `switch`:
///
/// ```dart
/// switch (await repository.login(request)) {
///   case Success(:final value): ...
///   case Failure(:final error): ...
/// }
/// ```
sealed class Result<T> {
  const Result();

  R fold<R>(
    R Function(NetworkErrorModel error) onFailure,
    R Function(T value) onSuccess,
  ) => switch (this) {
    Success(:final value) => onSuccess(value),
    Failure(:final error) => onFailure(error),
  };
}

final class Success<T> extends Result<T> {
  final T value;

  const Success(this.value);
}

final class Failure<T> extends Result<T> {
  final NetworkErrorModel error;

  const Failure(this.error);
}
