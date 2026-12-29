import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum QrScanStatus { scanned, cancelled, unsupported, failed }

enum QrFeedbackTone { success, warning, error }

final class QrScanResult extends Equatable {
  const QrScanResult._({
    required this.status,
    this.rawValue,
    this.errorMessage,
  });

  const QrScanResult.scanned(String value)
      : this._(status: QrScanStatus.scanned, rawValue: value);

  const QrScanResult.cancelled() : this._(status: QrScanStatus.cancelled);

  const QrScanResult.unsupported() : this._(status: QrScanStatus.unsupported);

  const QrScanResult.failed(String message)
      : this._(status: QrScanStatus.failed, errorMessage: message);

  final QrScanStatus status;
  final String? rawValue;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, rawValue, errorMessage];
}

abstract interface class QrScannerService {
  bool get isCameraSupported;

  Future<QrScanResult> scanQr();

  Future<void> playFeedback(QrFeedbackTone tone);
}

final class MethodChannelQrScannerService implements QrScannerService {
  const MethodChannelQrScannerService({
    MethodChannel? channel,
    bool? cameraSupportedOverride,
  })  : _channel = channel ?? defaultChannel,
        _cameraSupportedOverride = cameraSupportedOverride;

  static const MethodChannel defaultChannel =
      MethodChannel('com.inviteme.app/qr_scanner');

  final MethodChannel _channel;
  final bool? _cameraSupportedOverride;

  @override
  bool get isCameraSupported {
    final override = _cameraSupportedOverride;
    if (override != null) return override;
    return !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  }

  @override
  Future<QrScanResult> scanQr() async {
    if (!isCameraSupported) {
      return const QrScanResult.unsupported();
    }

    try {
      final raw = await _channel.invokeMethod<String>('scanQr');
      final trimmed = raw?.trim() ?? '';
      if (trimmed.isEmpty) {
        return const QrScanResult.cancelled();
      }
      return QrScanResult.scanned(trimmed);
    } on MissingPluginException {
      return const QrScanResult.unsupported();
    } on PlatformException catch (e) {
      if (e.code == 'SCAN_IN_PROGRESS') {
        return const QrScanResult.failed('Camera quét QR đang mở.');
      }
      final details = '${e.code} ${e.message ?? ''}'.toLowerCase();
      if (details.contains('module') ||
          details.contains('download') ||
          details.contains('unavailable') ||
          details.contains('play services')) {
        return const QrScanResult.failed(
          'Đang tải bộ quét QR từ Google Play Services. Thử lại sau vài giây hoặc nhập mã thủ công.',
        );
      }
      return const QrScanResult.failed(
        'Không thể mở camera quét QR. Bạn có thể dán mã thủ công.',
      );
    } catch (_) {
      return const QrScanResult.failed(
        'Không thể mở camera quét QR. Bạn có thể dán mã thủ công.',
      );
    }
  }

  @override
  Future<void> playFeedback(QrFeedbackTone tone) async {
    try {
      switch (tone) {
        case QrFeedbackTone.success:
          unawaited(HapticFeedback.mediumImpact());
        case QrFeedbackTone.warning:
          unawaited(HapticFeedback.heavyImpact());
        case QrFeedbackTone.error:
          unawaited(HapticFeedback.vibrate());
      }
    } catch (_) {
      // Ignore haptic failures on unsupported platforms/tests.
    }

    if (!isCameraSupported) return;
    try {
      await _channel.invokeMethod<void>('playFeedback', {'tone': tone.name});
    } catch (_) {
      // Never block check-in flow if native audio feedback fails.
    }
  }
}

final qrScannerServiceProvider = Provider<QrScannerService>(
  (ref) => const MethodChannelQrScannerService(),
);
