import 'package:equatable/equatable.dart';

/// Domain & Presentation layer error model.
/// UI widgets should inspect [AppFailure] subtypes rather than raw Dio exceptions.
sealed class AppFailure extends Equatable implements Exception {
  const AppFailure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  List<Object?> get props => [message, code];

  @override
  String toString() => message;
}

final class NetworkFailure extends AppFailure {
  const NetworkFailure([
    super.message = 'Không có kết nối mạng hoặc quá thời gian phản hồi.',
  ]);
}

final class UnauthorizedFailure extends AppFailure {
  const UnauthorizedFailure([
    super.message = 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
  ]) : super(code: '401');
}

final class ForbiddenFailure extends AppFailure {
  const ForbiddenFailure([
    super.message = 'Bạn không có quyền thực hiện thao tác này.',
  ]) : super(code: '403');
}

final class ValidationFailure extends AppFailure {
  const ValidationFailure(
    super.message, {
    this.fieldErrors = const {},
    super.code = '422',
  });

  final Map<String, List<String>> fieldErrors;

  @override
  List<Object?> get props => [message, code, fieldErrors];
}

final class ServerFailure extends AppFailure {
  const ServerFailure(
    super.message, {
    super.code,
  });
}

final class CacheFailure extends AppFailure {
  const CacheFailure([
    super.message = 'Lỗi đọc/ghi dữ liệu trên thiết bị.',
  ]);
}

final class UnknownFailure extends AppFailure {
  const UnknownFailure([
    super.message = 'Đã xảy ra lỗi không xác định. Vui lòng thử lại.',
  ]);
}
