import 'package:dio/dio.dart';

import '../../utils/logger.dart';

/// Lightweight network logger that masks sensitive headers (Authorization)
/// and is disabled in Production flavor.
final class LoggingInterceptor extends Interceptor {
  const LoggingInterceptor({required this.enabled});

  final bool enabled;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (enabled) {
      final sanitizedHeaders = Map<String, Object?>.from(options.headers);
      if (sanitizedHeaders.containsKey('Authorization')) {
        sanitizedHeaders['Authorization'] = 'Bearer ***';
      }
      AppLogger.debug(
        '--> ${options.method} ${options.uri}\nHeaders: $sanitizedHeaders',
        tag: 'HTTP',
      );
    }
    handler.next(options);
  }

  @override
  void onResponse(
    Response<Object?> response,
    ResponseInterceptorHandler handler,
  ) {
    if (enabled) {
      AppLogger.debug(
        '<-- ${response.statusCode} ${response.requestOptions.method} '
        '${response.requestOptions.uri}',
        tag: 'HTTP',
      );
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (enabled) {
      AppLogger.warning(
        '<-- ERROR ${err.response?.statusCode ?? err.type.name} '
        '${err.requestOptions.method} ${err.requestOptions.uri}',
        tag: 'HTTP',
        error: err.message,
      );
    }
    handler.next(err);
  }
}
