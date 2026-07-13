sealed class AppResult<T> {
  const AppResult();

  R when<R>({
    required R Function(T value) success,
    required R Function(AppFailure failure) failure,
  }) {
    return switch (this) {
      AppSuccess<T>(:final value) => success(value),
      AppFailureResult<T>(failure: final error) => failure(error),
    };
  }

  bool get isSuccess => this is AppSuccess<T>;
}

final class AppSuccess<T> extends AppResult<T> {
  const AppSuccess(this.value);

  final T value;
}

final class AppFailureResult<T> extends AppResult<T> {
  const AppFailureResult(this.failure);

  final AppFailure failure;
}

enum FailureKind {
  validation,
  network,
  timeout,
  server,
  unauthorized,
  forbidden,
  notFound,
  rateLimited,
  configuration,
  unknown,
}

final class AppFailure {
  const AppFailure({
    required this.kind,
    required this.messageKey,
    this.safeDetails,
  });

  final FailureKind kind;
  final String messageKey;
  final String? safeDetails;
}
