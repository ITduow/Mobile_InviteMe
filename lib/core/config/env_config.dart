import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_flavor.dart';

class EnvConfig extends Equatable {
  const EnvConfig({
    required this.flavor,
    required this.apiBaseUrl,
    this.webBaseUrl = '',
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
    const rawWebUrl = String.fromEnvironment(
      'WEB_BASE_URL',
      defaultValue: 'http://127.0.0.1:5555',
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
      webBaseUrl: rawWebUrl,
      connectTimeout: const Duration(milliseconds: connectTimeoutMs),
      receiveTimeout: const Duration(milliseconds: receiveTimeoutMs),
      enableNetworkLogs: flavor.isProd ? false : enableLogs,
      googleWebClientId: googleClientId,
    );
  }

  final AppFlavor flavor;
  final String apiBaseUrl;
  final String webBaseUrl;
  final Duration connectTimeout;
  final Duration receiveTimeout;
  final bool enableNetworkLogs;
  final String googleWebClientId;

  @override
  List<Object?> get props => [
        flavor,
        apiBaseUrl,
        webBaseUrl,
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

/// Safely resolves the Studio web asset origin for rendering relative
/// `/images/template-studio/*` URLs, with a graceful fallback in isolated tests.
final studioWebBaseUrlProvider = Provider<String>((ref) {
  try {
    return ref.watch(envConfigProvider).webBaseUrl;
  } catch (_) {
    return const String.fromEnvironment(
      'WEB_BASE_URL',
      defaultValue: 'http://127.0.0.1:5555',
    );
  }
});
