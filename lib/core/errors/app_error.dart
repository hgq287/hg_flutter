enum AppErrorCode {
  network,
  timeout,
  unauthorized,
  forbidden,
  locked,
  notFound,
  validation,
  rateLimited,
  server,
  unknown,
}

final class AppError implements Exception {
  const AppError({
    required this.code,
    required this.message,
    this.statusCode,
    this.retryAfterSeconds,
    this.cause,
  });

  final AppErrorCode code;
  final String message;
  final int? statusCode;
  final int? retryAfterSeconds;
  final Object? cause;

  bool get isRetryable =>
      code == AppErrorCode.network ||
      code == AppErrorCode.timeout ||
      code == AppErrorCode.rateLimited ||
      code == AppErrorCode.server;

  @override
  String toString() => 'AppError(${code.name}, status=$statusCode): $message';
}
