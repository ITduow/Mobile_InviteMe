import 'dart:async';

import 'package:dio/dio.dart';

import '../../constants/api_endpoints.dart';
import '../../storage/secure_storage_service.dart';
import '../../utils/logger.dart';

/// Attaches Bearer token to outgoing requests and serializes 401 token refresh
/// using [QueuedInterceptor] so concurrent requests share a single refresh call.
final class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({
    required Dio dio,
    required Dio refreshDio,
    required SecureStorageService secureStorage,
    required void Function() onSessionExpired,
  })  : _dio = dio,
        _refreshDio = refreshDio,
        _secureStorage = secureStorage,
        _onSessionExpired = onSessionExpired;

  final Dio _dio;
  final Dio _refreshDio;
  final SecureStorageService _secureStorage;
  final void Function() _onSessionExpired;

  static const String skipAuthKey = 'skipAuth';
  static const String _retriedKey = '_authRetried';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final skipAuth = options.extra[skipAuthKey] == true;
    if (!skipAuth) {
      final token = await _secureStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final requestOptions = err.requestOptions;
    final skipAuth = requestOptions.extra[skipAuthKey] == true;
    final alreadyRetried = requestOptions.extra[_retriedKey] == true;

    if (statusCode != 401 || skipAuth || alreadyRetried) {
      handler.next(err);
      return;
    }

    final failedHeader = requestOptions.headers['Authorization'] as String?;
    final latestToken = await _secureStorage.getAccessToken();

    // If another queued request already refreshed the token, retry immediately.
    if (latestToken != null &&
        latestToken.isNotEmpty &&
        failedHeader != 'Bearer $latestToken') {
      return _retryRequest(requestOptions, latestToken, handler, err);
    }

    final refreshToken = await _secureStorage.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      await _expireSession();
      handler.next(err);
      return;
    }

    try {
      final response = await _refreshDio.post<Map<String, dynamic>>(
        ApiEndpoints.refreshToken,
        data: {'refreshToken': refreshToken},
      );

      final tokens = _extractTokens(response.data);
      if (tokens == null) {
        await _expireSession();
        handler.next(err);
        return;
      }

      await _secureStorage.saveTokens(
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
      );

      await _retryRequest(requestOptions, tokens.accessToken, handler, err);
    } catch (refreshError, stackTrace) {
      AppLogger.warning(
        'Token refresh failed; expiring session.',
        tag: 'AuthInterceptor',
        error: refreshError,
        stackTrace: stackTrace,
      );
      await _expireSession();
      handler.next(err);
    }
  }

  Future<void> _retryRequest(
    RequestOptions original,
    String newAccessToken,
    ErrorInterceptorHandler handler,
    DioException originalError,
  ) async {
    try {
      final retryOptions = original.copyWith(
        headers: {
          ...original.headers,
          'Authorization': 'Bearer $newAccessToken',
        },
        extra: {
          ...original.extra,
          _retriedKey: true,
        },
      );
      final response = await _dio.fetch<Object?>(retryOptions);
      handler.resolve(response);
    } on DioException catch (retryErr) {
      handler.next(retryErr);
    } catch (_) {
      handler.next(originalError);
    }
  }

  Future<void> _expireSession() async {
    await _secureStorage.clearTokens();
    _onSessionExpired();
  }

  ({String accessToken, String refreshToken})? _extractTokens(
    Map<String, dynamic>? body,
  ) {
    if (body == null) return null;
    final payload = body['data'] is Map<String, dynamic>
        ? body['data'] as Map<String, dynamic>
        : body;

    final access =
        (payload['accessToken'] ?? payload['access_token']) as String?;
    final refresh =
        (payload['refreshToken'] ?? payload['refresh_token']) as String?;

    if (access == null || access.isEmpty || refresh == null || refresh.isEmpty) {
      return null;
    }
    return (accessToken: access, refreshToken: refresh);
  }
}
