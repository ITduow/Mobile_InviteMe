import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invite_me/core/config/app_flavor.dart';
import 'package:invite_me/core/config/env_config.dart';
import 'package:invite_me/core/error/app_failure.dart';
import 'package:invite_me/core/error/error_boundary.dart';
import 'package:invite_me/core/services/qr_image_saver_service.dart';
import 'package:invite_me/features/auth/presentation/screens/login_screen.dart';
import 'package:invite_me/features/guest/data/guest_repository.dart';
import 'package:invite_me/features/guest/presentation/providers/guest_providers.dart';
import 'package:invite_me/features/guest/presentation/screens/guest_wallet_screen.dart';
import 'package:invite_me/features/ops/domain/ops_models.dart';
import 'package:invite_me/features/ops/presentation/widgets/checkin_hub/fast_gate_result_sheet.dart';
import 'package:invite_me/features/ops/presentation/widgets/checkin_hub/ops_conflict_dialog.dart';

void main() {
  group('Multi-device 409 Conflict Handling', () {
    test('isVersionConflictFailure detects 409 status and conflict wording', () {
      expect(
        isVersionConflictFailure(
          const ServerFailure('Conflict', code: '409'),
        ),
        isTrue,
      );
      expect(
        isVersionConflictFailure(
          const ServerFailure('Phiên bản sơ đồ đã thay đổi bởi người khác'),
        ),
        isTrue,
      );
      expect(
        isVersionConflictFailure(
          const ValidationFailure('Tên bàn không được rỗng', code: '400'),
        ),
        isFalse,
      );
    });

    testWidgets('showSeatingConflictDialog returns true on reload tap',
        (tester) async {
      bool? shouldReload;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () async {
                  shouldReload = await showSeatingConflictDialog(
                    ctx,
                    detailMessage: 'Version mismatch',
                  );
                },
                child: const Text('Trigger'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Trigger'));
      await tester.pumpAndSettle();

      expect(find.text('Sơ đồ vừa được cập nhật'), findsOneWidget);
      await tester.tap(find.text('Tải bản mới ngay'));
      await tester.pumpAndSettle();

      expect(shouldReload, isTrue);
    });
  });

  group('Google Calendar URI Helper', () {
    test('builds valid UTC Google Calendar template URI', () {
      final uri = buildGoogleCalendarEventUri(
        weddingTitle: 'Đám cưới Minh & Lan',
        addressedName: 'Anh Hoàng',
        receptionName: 'Tiệc nhà gái',
        startsAtIso: '2027-01-08T11:00:00Z',
        venueName: 'Mộc Garden',
        venueAddress: '123 Lê Lợi, Q1',
      );

      expect(uri, isNotNull);
      expect(uri!.host, 'calendar.google.com');
      expect(uri.queryParameters['action'], 'TEMPLATE');
      expect(uri.queryParameters['text'], 'Đám cưới Minh & Lan · Tiệc nhà gái');
      expect(
        uri.queryParameters['dates'],
        '20270108T110000Z/20270108T140000Z',
      );
      expect(uri.queryParameters['location'], 'Mộc Garden - 123 Lê Lợi, Q1');
    });

    test('returns null when startsAtIso is null or invalid', () {
      expect(
        buildGoogleCalendarEventUri(
          weddingTitle: 'Test',
          addressedName: 'Khách',
          startsAtIso: null,
        ),
        isNull,
      );
      expect(
        buildGoogleCalendarEventUri(
          weddingTitle: 'Test',
          addressedName: 'Khách',
          startsAtIso: 'not-a-date',
        ),
        isNull,
      );
    });
  });

  group('Error Boundary & PII-Safe Diagnostic Log', () {
    test('scrubSensitiveData redacts JWT, Bearer, invite tokens, email & phone',
        () {
      const raw =
          'Auth failed Bearer abc.def.ghi eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxIn0.sig '
          'https://inviteme.vn/invite/secretToken999 guest.vip@example.com 0909123456 +84912345678';
      final scrubbed = scrubSensitiveData(raw);

      expect(scrubbed, isNot(contains('abc.def.ghi')));
      expect(scrubbed, isNot(contains('eyJhbGciOiJIUzI1NiJ9')));
      expect(scrubbed, isNot(contains('secretToken999')));
      expect(scrubbed, isNot(contains('guest.vip@example.com')));
      expect(scrubbed, isNot(contains('0909123456')));
      expect(scrubbed, isNot(contains('+84912345678')));
      expect(scrubbed, contains('[REDACTED]'));
      expect(scrubbed, contains('[JWT_REDACTED]'));
      expect(scrubbed, contains('[TOKEN_REDACTED]'));
      expect(scrubbed, contains('[EMAIL_REDACTED]'));
      expect(scrubbed, contains('[PHONE_REDACTED]'));
    });

    test('DiagnosticLogBuffer keeps bounded ring buffer', () {
      final buffer = DiagnosticLogBuffer(maxEntries: 3);
      for (var i = 1; i <= 5; i++) {
        buffer.record(source: 'Test', error: 'Error #$i');
      }
      expect(buffer.entries.length, 3);
      expect(buffer.entries.first.message, 'Error #3');
      expect(buffer.entries.last.message, 'Error #5');
    });

    testWidgets('AppErrorFallbackWidget renders friendly Vietnamese copy',
        (tester) async {
      await tester.pumpWidget(const AppErrorFallbackWidget());
      expect(find.text('Đã xảy ra sự cố hiển thị'), findsOneWidget);
    });
  });

  group('Small Screen (360x640) + Large Text (1.4x) Accessibility Resilience',
      () {
    Future<void> pumpScaled(
      WidgetTester tester,
      Widget child,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 640),
            textScaler: TextScaler.linear(1.4),
          ),
          child: child,
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('LoginScreen renders both tabs without overflow at 1.4x text',
        (tester) async {
      await pumpScaled(
        tester,
        ProviderScope(
          overrides: [
            envConfigProvider.overrideWithValue(
              const EnvConfig(
                flavor: AppFlavor.prod,
                apiBaseUrl: 'https://api.inviteme.vn/api',
                connectTimeout: Duration(seconds: 10),
                receiveTimeout: Duration(seconds: 10),
                enableNetworkLogs: false,
              ),
            ),
          ],
          child: const MaterialApp(home: LoginScreen()),
        ),
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Khách mời'));
      await tester.pumpAndSettle();
      expect(find.text('Quét mã QR trên thiệp'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('GuestWalletScreen renders cleanly without overflow at 1.4x text',
        (tester) async {
      await pumpScaled(
        tester,
        ProviderScope(
          overrides: [
            guestRepositoryProvider.overrideWithValue(
              GuestRepository(dio: Dio()),
            ),
          ],
          child: const MaterialApp(home: GuestWalletScreen()),
        ),
      );
      expect(find.text('Mở thiệp mời'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'FastGateResultSheet renders cleanly without overflow at 1.4x text',
        (tester) async {
      const lookup = OpsSeatLookupResult(
        guestId: 'g-1',
        recipientName: 'Gia đình Cô Chú Nguyễn Văn An',
        places: [
          OpsLookupPlace(
            placeId: 'p-1',
            position: 1,
            personName: 'Chú Nguyễn Văn An',
            tableName: 'Bàn G05',
            seatNumber: 4,
            rsvpStatus: 'ATTENDING',
            checkedIn: false,
            eligible: true,
          ),
        ],
      );

      await pumpScaled(
        tester,
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => showFastGateResultSheet(
                  context: ctx,
                  lookup: lookup,
                  continuousMode: true,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Sẵn sàng đón khách'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
