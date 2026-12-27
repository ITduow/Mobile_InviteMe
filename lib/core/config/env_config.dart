import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_flavor.dart';

class EnvConfig extends Equatable {
  const EnvConfig({
    required this.flavor,
    required this.apiBaseUrl,
    required this.connectTimeout,
    required this.receiveTimeout,
    required this.enableNetworkLogs,
    this.googleWebClientId = '',
  });

  factory EnvConfig.fromEnvironment(AppFlavor flavor) {
    const rawBaseUrl = String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'https://api-dev.inviteme.example.com/api',
    );
    const connectTimeoutMs = int.fromEnvironment(
      'CONNECT_TIMEOUT_MS',
      defaultValue: 15000,
    );
    const receiveTimeoutMs = int.fromEnvironment(
      'RECEIVE_TIMEOUT_MS',
      defaultValue: 15000,
    );
    const enableLogs = bool.fromEnvironment(
      'ENABLE_NETWORK_LOGS',
      defaultValue: true,
    );
    const googleClientId = String.fromEnvironment(
      'GOOGLE_WEB_CLIENT_ID',
      defaultValue: '',
    );

    return EnvConfig(
      flavor: flavor,
      apiBaseUrl: rawBaseUrl,
      connectTimeout: const Duration(milliseconds: connectTimeoutMs),
      receiveTimeout: const Duration(milliseconds: receiveTimeoutMs),
      enableNetworkLogs: flavor.isProd ? false : enableLogs,
      googleWebClientId: googleClientId,
    );
  }

  final AppFlavor flavor;
  final String apiBaseUrl;
  final Duration connectTimeout;
  final Duration receiveTimeout;
  final bool enableNetworkLogs;
  final String googleWebClientId;

  @override
  List<Object?> get props => [
        flavor,
        apiBaseUrl,
        connectTimeout,
        receiveTimeout,
        enableNetworkLogs,
        googleWebClientId,
      ];
}

/// Must be overridden inside [ProviderScope] during app bootstrap.
final envConfigProvider = Provider<EnvConfig>(
  (ref) => throw UnimplementedError(
    'envConfigProvider must be overridden in bootstrap().',
  ),
);
