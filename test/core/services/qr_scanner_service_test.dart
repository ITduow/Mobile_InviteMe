import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:invite_me/core/services/qr_scanner_service.dart';
import 'package:invite_me/features/guest/data/guest_repository.dart';
import 'package:invite_me/features/guest/presentation/providers/guest_providers.dart';
import 'package:invite_me/features/guest/presentation/screens/guest_wallet_screen.dart';
import 'package:invite_me/features/ops/presentation/widgets/checkin_hub/checkin_walkin_and_companion_sheets.dart';

final class _FakeQrScannerService implements QrScannerService {
  _FakeQrScannerService({
    required this.result,
    this.isCameraSupported = true,
  });

  final QrScanResult result;

  @override
  final bool isCameraSupported;

  int scanCount = 0;
  final List<QrFeedbackTone> tones = [];

  @override
  Future<QrScanResult> scanQr() async {
    scanCount++;
    return result;
  }

  @override
  Future<void> playFeedback(QrFeedbackTone tone) async {
    tones.add(tone);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MethodChannelQrScannerService', () {
    const channel = MethodChannel('test.inviteme.app/qr_scanner');

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('returns scanned result trimmed when native channel returns value',
        () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'scanQr');
        return '  https://inviteme.vn/invite/abc-123  ';
      });

      const service = MethodChannelQrScannerService(
        channel: channel,
        cameraSupportedOverride: true,
      );

      final result = await service.scanQr();
      expect(result.status, QrScanStatus.scanned);
      expect(result.rawValue, 'https://inviteme.vn/invite/abc-123');
    });

    test('returns cancelled when native channel returns null or whitespace',
        () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async => '   ');

      const service = MethodChannelQrScannerService(
        channel: channel,
        cameraSupportedOverride: true,
      );

      final result = await service.scanQr();
      expect(result.status, QrScanStatus.cancelled);
    });

    test('returns unsupported when cameraSupportedOverride is false', () async {
      var invoked = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async {
        invoked = true;
        return 'should-not-run';
      });

      const service = MethodChannelQrScannerService(
        channel: channel,
        cameraSupportedOverride: false,
      );

      final result = await service.scanQr();
      expect(result.status, QrScanStatus.unsupported);
      expect(invoked, isFalse);
    });

    test('returns unsupported on MissingPluginException', () async {
      const service = MethodChannelQrScannerService(
        channel: MethodChannel('test.inviteme.app/unregistered_qr_channel'),
        cameraSupportedOverride: true,
      );

      final result = await service.scanQr();
      expect(result.status, QrScanStatus.unsupported);
    });

    test('maps Google Play Services module downloading PlatformException',
        () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async {
        throw PlatformException(
          code: 'MlKitException',
          message: 'Waiting for the barcode module to be downloaded.',
        );
      });

      const service = MethodChannelQrScannerService(
        channel: channel,
        cameraSupportedOverride: true,
      );

      final result = await service.scanQr();
      expect(result.status, QrScanStatus.failed);
      expect(result.errorMessage, contains('Google Play Services'));
    });

    test('maps SCAN_IN_PROGRESS PlatformException', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async {
        throw PlatformException(code: 'SCAN_IN_PROGRESS');
      });

      const service = MethodChannelQrScannerService(
        channel: channel,
        cameraSupportedOverride: true,
      );

      final result = await service.scanQr();
      expect(result.status, QrScanStatus.failed);
      expect(result.errorMessage, contains('đang mở'));
    });
  });

  group('QR Scanner UI Integration', () {
    testWidgets(
        'GuestWalletScreen scans QR link via camera and navigates directly',
        (tester) async {
      final fakeScanner = _FakeQrScannerService(
        result: const QrScanResult.scanned(
          'https://inviteme.vn/invite/guest-token-999',
        ),
      );

      final router = GoRouter(
        initialLocation: '/guest',
        routes: [
          GoRoute(
            path: '/guest',
            builder: (_, _) => const GuestWalletScreen(),
          ),
          GoRoute(
            path: '/guest/invite/:token',
            builder: (_, state) => Scaffold(
              body: Text('OPENED:${state.pathParameters['token']}'),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            qrScannerServiceProvider.overrideWithValue(fakeScanner),
            guestRepositoryProvider.overrideWithValue(
              GuestRepository(dio: Dio()),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );

      await tester.tap(find.text('Quét mã QR trên thiệp'));
      await tester.pumpAndSettle();

      expect(fakeScanner.scanCount, 1);
      expect(find.text('OPENED:guest-token-999'), findsOneWidget);
    });

    testWidgets(
        'GuestWalletScreen shows guidance when camera QR is unsupported',
        (tester) async {
      final fakeScanner = _FakeQrScannerService(
        result: const QrScanResult.unsupported(),
        isCameraSupported: false,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            qrScannerServiceProvider.overrideWithValue(fakeScanner),
            guestRepositoryProvider.overrideWithValue(
              GuestRepository(dio: Dio()),
            ),
          ],
          child: const MaterialApp(home: GuestWalletScreen()),
        ),
      );

      await tester.tap(find.text('Quét mã QR trên thiệp'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('ứng dụng điện thoại'),
        findsOneWidget,
      );
    });

    testWidgets(
        'showCheckInQrLookupSheet returns value from camera scan button',
        (tester) async {
      String? resolvedCode;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  resolvedCode = await showCheckInQrLookupSheet(
                    context,
                    onScanCamera: () async =>
                        const QrScanResult.scanned('QR-CHECKIN-42'),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mở camera quét QR'));
      await tester.pumpAndSettle();

      expect(resolvedCode, 'QR-CHECKIN-42');
    });
  });
}
