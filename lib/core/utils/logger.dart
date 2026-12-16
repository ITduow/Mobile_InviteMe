import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

abstract final class AppLogger {
  static void debug(String message, {String tag = 'InviteME'}) {
    if (!kDebugMode) return;
    developer.log(message, name: tag, level: 500);
  }

  static void info(String message, {String tag = 'InviteME'}) {
    if (!kDebugMode) return;
    developer.log(message, name: tag, level: 800);
  }

  static void warning(
    String message, {
    String tag = 'InviteME',
    Object? error,
    StackTrace? stackTrace,
  }) {
    developer.log(
      message,
      name: tag,
      level: 900,
      error: error,
      stackTrace: stackTrace,
    );
  }

  static void error(
    String message, {
    String tag = 'InviteME',
    Object? error,
    StackTrace? stackTrace,
  }) {
    developer.log(
      message,
      name: tag,
      level: 1000,
      error: error,
      stackTrace: stackTrace,
    );
  }
}
