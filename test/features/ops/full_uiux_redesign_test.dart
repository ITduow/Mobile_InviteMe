import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invite_me/core/theme/app_theme.dart';
import 'package:invite_me/features/guest/domain/entities/guest_models.dart';
import 'package:invite_me/features/guest/presentation/providers/guest_providers.dart';
import 'package:invite_me/features/guest/presentation/screens/guest_invitation_shell_screen.dart';
import 'package:invite_me/features/ops/domain/ops_models.dart';
import 'package:invite_me/features/ops/presentation/providers/ops_providers.dart';
import 'package:invite_me/features/ops/presentation/screens/wedding_ops_shell_screen.dart';
import 'package:invite_me/features/weddings/domain/wedding_models.dart';
import 'package:invite_me/features/weddings/presentation/providers/wedding_providers.dart';
import 'package:invite_me/shared/ui/app_ui_tokens.dart';

void main() {
  group('Unified AppTheme & AppUiTokens', () {
    test('light and dark themes register distinct AppUiTokens extensions', () {
      final lightTokens = AppTheme.light.extension<AppUiTokens>();
      final darkTokens = AppTheme.dark.extension<AppUiTokens>();

      expect(lightTokens, isNotNull);
      expect(darkTokens, isNotNull);
      expect(lightTokens!.bg, const Color(0xFFFFFFFF));
      expect(lightTokens.ctaBg, const Color(0xFF111827));
      expect(darkTokens!.bg, const Color(0xFF0B0F17));
      expect(darkTokens.ctaBg, const Color(0xFFF9FAFB));
    });
  });

  group('Redesigned Ops Shell — Gift Desk & Control Center Segments', () {
    const weddingId = 'w-ui';
    const reception = ReceptionSummary(
      id: 'r-ui',
      name: 'Tiệc nhà trai',
      status: 'ACTIVE',
    );

    Widget buildShell(WeddingAccess access) {
      return ProviderScope(
        overrides: [
          receptionsListProvider(weddingId)
              .overrideWith((ref) async => [reception]),
          weddingAccessProvider((weddingId: weddingId, receptionId: 'r-ui'))
              .overrideWith((ref) async => access),
          opsSeatingPlanProvider((weddingId: weddingId, receptionId: 'r-ui'))
              .overrideWith(
            (ref) async => const OpsSeatingPlan(
              version: 1,
              tables: [],
              totalAssigned: 0,
              totalArrived: 0,
              arrivedUnseatedCount: 0,
            ),
          ),
          opsUnreadCountProvider(weddingId).overrideWith((ref) async => 1),
          opsNotificationsProvider(weddingId).overrideWith((ref) async => const []),
          opsRsvpRequestsProvider((weddingId: weddingId, receptionId: 'r-ui'))
              .overrideWith((ref) async => const []),
          opsPostReceptionSummaryProvider(
            (weddingId: weddingId, receptionId: 'r-ui'),
          ).overrideWith(
            (ref) async => const OpsPostReceptionSummary(
              receptionName: 'Tiệc nhà trai',
              status: 'ACTIVE',
              invitedPlaces: 120,
              rsvpConfirmedPlaces: 100,
              actualEnteredTotal: 80,
              configuredTables: 10,
              reserveTables: 2,
              openReserveTables: 1,
              extraEmergencyReserveTables: 0,
              emergencyReasons: [],
            ),
          ),
          opsCoHostsProvider(weddingId).overrideWith((ref) async => const []),
          opsGiftSummaryProvider(weddingId).overrideWith(
            (ref) async => const OpsGiftSummary(
              totalReceived: 25000000,
              receivedCount: 18,
              cashTotal: 15000000,
              qrTotal: 10000000,
              transferTotal: 0,
              claimed: 2,
              needsReview: 1,
              envelopesToCount: 0,
            ),
          ),
          opsGiftListProvider(weddingId).overrideWith((ref) async => const []),
          opsUnmatchedTxProvider(weddingId)
              .overrideWith((ref) async => const []),
          opsDeliverySummaryProvider(
            (weddingId: weddingId, receptionId: 'r-ui'),
          ).overrideWith(
            (ref) async => const OpsDeliverySummary(
              totalInvitations: 50,
              printedExportedCount: 25,
              handDeliveredCount: 20,
              onlineTotalCount: 25,
              notSentAnyCount: 5,
            ),
          ),
          opsDeliveryGuestsProvider(
            (weddingId: weddingId, receptionId: 'r-ui'),
          ).overrideWith((ref) async => const []),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const WeddingOpsShellScreen(weddingId: weddingId),
        ),
      );
    }

    testWidgets(
        'Owner navigates Gift Desk (2 segments) and Control Center (3 segments) cleanly',
        (tester) async {
      const owner = WeddingAccess(
        weddingId: weddingId,
        isOwner: true,
        permissions: <String>{},
        scopes: [],
        receptionIds: [],
      );
      await tester.pumpWidget(buildShell(owner));
      await tester.pumpAndSettle();

      // Switch to Quà mừng tab -> sees Ghi nhận nhanh & Sổ & Đối soát
      await tester.tap(find.text('Quà mừng'));
      await tester.pumpAndSettle();
      expect(find.text('Bàn lễ tân & Quà mừng'), findsOneWidget);
      expect(find.text('Ghi nhận nhanh'), findsOneWidget);
      expect(find.text('Sổ & Đối soát'), findsOneWidget);

      await tester.tap(find.text('Sổ & Đối soát'));
      await tester.pumpAndSettle();
      expect(find.text('25tr'), findsOneWidget);
      expect(find.text('Tổng đã nhận'), findsOneWidget);

      // Switch to Điều hành tab -> sees 3 segments: Tổng quan / Duyệt & Thiệp / Thông báo
      await tester.tap(find.text('Điều hành'));
      await tester.pumpAndSettle();
      expect(find.text('Trung tâm điều hành'), findsOneWidget);
      expect(find.text('Tổng quan'), findsOneWidget);
      expect(find.text('Duyệt & Thiệp'), findsOneWidget);
      expect(find.text('Thông báo'), findsOneWidget);

      await tester.tap(find.text('Duyệt & Thiệp'));
      await tester.pumpAndSettle();
      expect(find.text('TRAO THIỆP GIẤY TẬN TAY'), findsOneWidget);

      await tester.tap(find.text('Thông báo'));
      await tester.pumpAndSettle();
      expect(find.text('THÔNG BÁO VẬN HÀNH'), findsOneWidget);
      expect(find.text('+ Mời Đồng tổ chức'), findsOneWidget);
    });

    testWidgets(
        'Blind GIFT_RECORD Co-host sees Ẩn tổng pill and never sees Sổ & Đối soát',
        (tester) async {
      const blindGiftHost = WeddingAccess(
        weddingId: weddingId,
        isOwner: false,
        permissions: {WeddingPermissions.giftRecord},
        scopes: [],
        receptionIds: [],
      );
      await tester.pumpWidget(buildShell(blindGiftHost));
      await tester.pumpAndSettle();

      expect(find.text('Ẩn tổng'), findsOneWidget);
      expect(find.text('Sổ & Đối soát'), findsNothing);
      expect(find.text('Lưu quà mừng'), findsOneWidget);
    });
  });

  group('Redesigned GuestInvitationShellScreen 5-Tab Minimalist Flow', () {
    const tok = 'guest-tok-1';

    testWidgets('renders 5 minimal tabs, countdown, per-member RSVP, and VietQR/Wishes segments',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            guestInvitationProvider(tok).overrideWith(
              (ref) async => GuestInvitationDetail(
                token: tok,
                weddingTitle: 'Đám cưới Khôi & My',
                recipientName: 'Nguyễn Văn An',
                honorific: 'Anh',
                weddingSlug: 'khoi-my',
                receptionName: 'Tiệc nhà trai',
                venueName: 'Mộc Garden',
                venueAddress: '123 Lê Lợi, Q.1',
                startsAt:
                    DateTime.now().add(const Duration(days: 5)).toIso8601String(),
              ),
            ),
            guestRsvpProvider(tok).overrideWith(
              (ref) async => const GuestRsvpData(
                version: 1,
                status: 'PENDING',
                expectedPeople: 2,
                confirmedPartySize: 2,
                autoApproveExtraRemaining: 1,
                participants: [
                  GuestRsvpParticipant(
                    id: 'p1',
                    fullName: 'Nguyễn Văn An',
                    attendanceStatus: 'ATTENDING',
                  ),
                ],
              ),
            ),
            guestSeatingMapProvider(tok).overrideWith(
              (ref) async => const GuestSeatingMapResponse(
                published: false,
                recipientName: 'Nguyễn Văn An',
                receptions: [],
              ),
            ),
            guestGiftPageProvider(tok).overrideWith(
              (ref) async => const GuestGiftPageData(
                weddingTitle: 'Đám cưới Khôi & My',
                recipientName: 'Nguyễn Văn An',
                qrEnabled: false,
                accounts: [],
                suggestedAmounts: [],
                myGifts: [],
              ),
            ),
            guestWishesProvider('khoi-my')
                .overrideWith((ref) async => const []),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const GuestInvitationShellScreen(token: tok),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Đám cưới Khôi & My'), findsOneWidget);
      expect(find.text('Anh Nguyễn Văn An'), findsOneWidget);
      expect(find.text('Thêm vào lịch'), findsOneWidget);

      // Switch to RSVP tab
      await tester.tap(find.text('RSVP'));
      await tester.pumpAndSettle();
      expect(find.text('THÀNH VIÊN TRONG THIỆP MỜI'), findsOneWidget);
      expect(find.text('Thêm người đi cùng'), findsOneWidget);

      // Switch to Mừng & Chúc tab -> 2 segments
      await tester.tap(find.text('Mừng & Chúc'));
      await tester.pumpAndSettle();
      expect(find.text('Mừng cưới VietQR'), findsOneWidget);
      expect(find.text('Sổ lưu bút'), findsOneWidget);

      await tester.tap(find.text('Sổ lưu bút'));
      await tester.pumpAndSettle();
      expect(find.text('+ Gửi lời chúc mừng lên sổ lưu bút'), findsOneWidget);
    });
  });
}
