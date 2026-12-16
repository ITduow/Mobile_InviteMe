import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/env_config.dart';
import '../storage/secure_storage_service.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/logging_interceptor.dart';

/// Broadcasts session-expiration events from the network layer to listeners
/// (e.g. AuthSessionNotifier) without creating circular dependencies from
/// `core/` into `features/`.
final sessionExpiredControllerProvider =
    Provider<StreamController<void>>((ref) {
  final controller = StreamController<void>.broadcast();
  ref.onDispose(controller.close);
  return controller;
});

/// Dedicated Dio instance without [AuthInterceptor] used solely for token refresh.
final refreshDioProvider = Provider<Dio>((ref) {
  final env = ref.watch(envConfigProvider);
  final dio = Dio(
    BaseOptions(
      baseUrl: env.apiBaseUrl,
      connectTimeout: env.connectTimeout,
      receiveTimeout: env.receiveTimeout,
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );

  dio.interceptors.add(LoggingInterceptor(enabled: env.enableNetworkLogs));
  return dio;
});

/// Primary application HTTP client configured with flavor baseUrl, timeouts,
/// Bearer token injection, queued 401 token refresh, and safe logging.
final dioProvider = Provider<Dio>((ref) {
  final env = ref.watch(envConfigProvider);
  final secureStorage = ref.watch(secureStorageProvider);
  final refreshDio = ref.watch(refreshDioProvider);
  final sessionExpiredController = ref.watch(sessionExpiredControllerProvider);

  final dio = Dio(
    BaseOptions(
      baseUrl: env.apiBaseUrl,
      connectTimeout: env.connectTimeout,
      receiveTimeout: env.receiveTimeout,
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );

  dio.interceptors.addAll([
    AuthInterceptor(
      dio: dio,
      refreshDio: refreshDio,
      secureStorage: secureStorage,
      onSessionExpired: () {
        if (!sessionExpiredController.isClosed) {
          sessionExpiredController.add(null);
        }
      },
    ),
    LoggingInterceptor(enabled: env.enableNetworkLogs),
  ]);

  return dio;
});
