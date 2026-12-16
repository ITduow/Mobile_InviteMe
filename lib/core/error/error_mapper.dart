import 'dart:io';

import 'package:dio/dio.dart';

import 'app_exception.dart';
import 'app_failure.dart';

/// Maps low-level exceptions ([DioException], [AppException], etc.)
/// into domain-safe [AppFailure] values.
abstract final class ErrorMapper {
  static AppFailure map(Object error) {
    if (error is AppFailure) {
      return error;
    }

    if (error is UnauthorizedException) {
      return UnauthorizedFailure(error.message);
    }

    if (error is NetworkException) {
      return NetworkFailure(error.message);
    }

    if (error is CacheException) {
      return CacheFailure(error.message);
    }

    if (error is ServerException) {
      if (error.statusCode == 401) {
        return UnauthorizedFailure(error.message);
      }
      if (error.statusCode == 403) {
        return ForbiddenFailure(error.message);
      }
      if (error.statusCode == 400 || error.statusCode == 422) {
        return ValidationFailure(
          error.message,
          fieldErrors: error.fieldErrors,
          code: error.statusCode?.toString(),
        );
      }
      return ServerFailure(error.message, code: error.statusCode?.toString());
    }

    if (error is DioException) {
      return _mapDioException(error);
    }

    if (error is SocketException) {
      return const NetworkFailure();
    }

    return const UnknownFailure();
  }

  static AppFailure _mapDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return const NetworkFailure(
          'Kết nối máy chủ quá thời gian hoặc mất mạng. Vui lòng thử lại.',
        );
      case DioExceptionType.cancel:
        return const UnknownFailure('Yêu cầu đã bị hủy.');
      case DioExceptionType.badCertificate:
        return const NetworkFailure('Lỗi chứng chỉ bảo mật máy chủ.');
      case DioExceptionType.badResponse:
        return _mapStatusCode(
          error.response?.statusCode,
          error.response?.data,
        );
      case DioExceptionType.unknown:
        if (error.error is SocketException) {
          return const NetworkFailure();
        }
        return const UnknownFailure();
    }
  }

  static AppFailure _mapStatusCode(int? statusCode, Object? data) {
    final extractedMessage = _extractMessage(data);
    final fieldErrors = _extractFieldErrors(data);

    switch (statusCode) {
      case 400:
      case 422:
        return ValidationFailure(
          extractedMessage ?? 'Dữ liệu gửi lên không hợp lệ.',
          fieldErrors: fieldErrors,
          code: statusCode?.toString(),
        );
      case 401:
        return UnauthorizedFailure(
          extractedMessage ?? 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
        );
      case 403:
        return ForbiddenFailure(
          extractedMessage ?? 'Bạn không có quyền thực hiện thao tác này.',
        );
      case 404:
        return ServerFailure(
          extractedMessage ?? 'Không tìm thấy tài nguyên yêu cầu.',
          code: '404',
        );
      case 429:
        return ServerFailure(
          extractedMessage ?? 'Bạn thao tác quá nhanh. Vui lòng thử lại sau.',
          code: '429',
        );
      default:
        if (statusCode != null && statusCode >= 500) {
          return ServerFailure(
            extractedMessage ?? 'Hệ thống máy chủ đang gặp sự cố. Vui lòng thử lại sau.',
            code: statusCode.toString(),
          );
        }
        return ServerFailure(
          extractedMessage ?? 'Yêu cầu thất bại.',
          code: statusCode?.toString(),
        );
    }
  }

  static String? _extractMessage(Object? data) {
    if (data is Map<String, dynamic>) {
      final rawMessage = data['message'] ?? data['error'] ?? data['detail'];
      if (rawMessage is String && rawMessage.trim().isNotEmpty) {
        return rawMessage.trim();
      }
      if (rawMessage is List && rawMessage.isNotEmpty) {
        return rawMessage.map((e) => e.toString()).join('\n');
      }
    }
    return null;
  }

  static Map<String, List<String>> _extractFieldErrors(Object? data) {
    if (data is! Map<String, dynamic>) {
      return const {};
    }
    final rawErrors = data['errors'];
    if (rawErrors is! Map<String, dynamic>) {
      return const {};
    }

    final result = <String, List<String>>{};
    for (final entry in rawErrors.entries) {
      final value = entry.value;
      if (value is List) {
        result[entry.key] = value.map((e) => e.toString()).toList();
      } else if (value is String) {
        result[entry.key] = [value];
      }
    }
    return result;
  }
}
