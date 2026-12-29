import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config/app_flavor.dart';
import 'core/config/env_config.dart';
import 'core/error/error_boundary.dart';
import 'core/storage/local_storage_service.dart';
import 'core/utils/logger.dart';

Future<void> bootstrap(AppFlavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();

  ErrorWidget.builder = (details) => AppErrorFallbackWidget(details: details);

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    DiagnosticLogBuffer.instance.record(
      source: 'FlutterError',
      error: details.exception,
    );
    AppLogger.error(
      'Uncaught Flutter framework error',
      tag: 'Bootstrap',
      error: details.exception,
      stackTrace: details.stack,
    );
  };

  PlatformDispatcher.instance.onError = (error, stackTrace) {
    DiagnosticLogBuffer.instance.record(
      source: 'PlatformDispatcher',
      error: error,
    );
    AppLogger.error(
      'Uncaught platform dispatcher error',
      tag: 'Bootstrap',
      error: error,
      stackTrace: stackTrace,
    );
    return true;
  };

  final envConfig = EnvConfig.fromEnvironment(flavor);
  final sharedPrefs = await SharedPreferences.getInstance();

  AppLogger.info(
    'Starting ${flavor.appTitle} (${flavor.name}) -> ${envConfig.apiBaseUrl}',
    tag: 'Bootstrap',
  );

  runApp(
    ProviderScope(
      overrides: [
        envConfigProvider.overrideWithValue(envConfig),
        sharedPreferencesProvider.overrideWithValue(sharedPrefs),
      ],
      child: const InviteMeApp(),
    ),
  );
}
