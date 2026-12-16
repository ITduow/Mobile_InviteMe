/// Data-layer exceptions thrown by DataSources before mapping to [AppFailure].
sealed class AppException implements Exception {
  const AppException(this.message, {this.statusCode, this.cause});

  final String message;
  final int? statusCode;
  final Object? cause;

  @override
  String toString() => '$runtimeType(statusCode: $statusCode, message: $message)';
}

final class NetworkException extends AppException {
  const NetworkException([
    super.message = 'Không thể kết nối mạng. Vui lòng kiểm tra đường truyền.',
    Object? cause,
  ]) : super(cause: cause);
}

final class ServerException extends AppException {
  const ServerException(
    super.message, {
    super.statusCode,
    this.fieldErrors = const {},
    super.cause,
  });

  final Map<String, List<String>> fieldErrors;
}

final class UnauthorizedException extends AppException {
  const UnauthorizedException([
    super.message = 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
  ]) : super(statusCode: 401);
}

final class CacheException extends AppException {
  const CacheException([
    super.message = 'Không thể truy cập dữ liệu cục bộ.',
    Object? cause,
  ]) : super(cause: cause);
}
