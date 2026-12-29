import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invite_me/features/guest/domain/entities/guest_models.dart';
import 'package:invite_me/features/guest/presentation/providers/guest_providers.dart';
import 'package:invite_me/features/guest/presentation/screens/guest_invitation_shell_screen.dart';
import 'package:invite_me/features/ops/domain/ops_models.dart';
import 'package:invite_me/features/ops/presentation/providers/ops_providers.dart';
import 'package:invite_me/features/ops/presentation/widgets/checkin_hub/checkin_all_guests_tab.dart';
import 'package:invite_me/features/ops/presentation/widgets/checkin_hub/checkin_group_detail_view.dart';
import 'package:invite_me/features/ops/presentation/widgets/checkin_hub/checkin_tables_tab.dart';
import 'package:invite_me/features/ops/presentation/widgets/ops_owner_tools_section.dart';
import 'package:invite_me/features/weddings/domain/wedding_models.dart';

// 1x1 transparent PNG
final _tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

void main() {
  group('New Ops & Guest Models Parsing', () {
    test('OpsSeatingArrangePreview parses counts and warnings', () {
      final preview = OpsSeatingArrangePreview.fromJson({
        'sourceVersion': 9,
        'sourceFingerprint': 'fp-abc',
        'algorithmVersion': 'existing-party-pack-v3',
        'newlyAssignedCount': 14,
        'preservedCount': 80,
        'unassigned': [
          {'guestId': 'g-1', 'placeIds': ['p-1'], 'code': 'NO_SPACE'},
        ],
        'releasedAssignments': [
          {'tableId': 't-1', 'placeId': 'p-2', 'seatNumber': 3},
        ],
        'warnings': ['Cần mở thêm 1 bàn dự phòng'],
      });

      expect(preview.sourceVersion, 9);
      expect(preview.newlyAssignedCount, 14);
      expect(preview.preservedCount, 80);
      expect(preview.unassignedCount, 1);
      expect(preview.releasedCount, 1);
      expect(preview.warnings, ['Cần mở thêm 1 bàn dự phòng']);
    });

    test('OpsRsvpDashboard computes allLocked and parses side stats', () {
      final d = OpsRsvpDashboard.fromJson({
        'invitations': {
          'invited': 50,
          'attending': 38,
          'maybe': 4,
          'declined': 3,
          'notResponded': 5,
          'responseRate': 0.9,
        },
        'people': {'expected': 92, 'companions': 42, 'maybe': 6},
        'needsAction': {'invitations': 2},
        'lockedGuests': 50,
        'bySide': [
          {'side': 'BRIDE', 'invited': 25, 'responded': 23, 'expected': 45},
          {'side': 'GROOM', 'invited': 25, 'responded': 22, 'expected': 47},
        ],
      });

      expect(d.attending, 38);
      expect(d.expectedPeople, 92);
      expect(d.allLocked, isTrue);
      expect(d.bySide.length, 2);
    });

    test('GuestRsvpHubData parses multi-reception invitations cleanly', () {
      final hub = GuestRsvpHubData.fromJson({
        'weddingTitle': 'Đám cưới C & D',
        'recipientName': 'Anh Minh',
        'receptions': [
          {
            'receptionInvitationId': 'ri-1',
            'receptionId': 'r-1',
            'receptionName': 'Tiệc nhà gái',
            'rsvp': {'status': 'ATTENDING', 'version': 2, 'expectedPeople': 2},
          },
          {
            'receptionInvitationId': 'ri-2',
            'receptionId': 'r-2',
            'receptionName': 'Lễ Thành Hôn',
            'rsvp': {'status': 'PENDING', 'version': 0, 'expectedPeople': 2},
          },
        ],
      });

      expect(hub.receptions.length, 2);
      expect(hub.receptions.first.label, 'Tiệc nhà gái');
      expect(hub.receptions.first.rsvp.hasResponded, isTrue);
      expect(hub.receptions.last.rsvp.hasResponded, isFalse);
    });
  });

  group('Check-in UX & RBAC Upgrades', () {
    test('CheckInAllGuestsTab.filterPlaces filters by hasNote accurately', () {
      const places = [
        OpsSeatingPlaceItem(
          placeId: 'p-1',
          guestId: 'g-1',
          groupName: 'Nhóm A',
          personName: 'Cô Mai',
          position: 1,
          rsvpStatus: 'ATTENDING',
          isCheckedIn: false,
          isDeclined: false,
          note: 'Ăn chay trường',
        ),
        OpsSeatingPlaceItem(
          placeId: 'p-2',
          guestId: 'g-2',
          groupName: 'Nhóm B',
          personName: 'Chú Hùng',
          position: 1,
          rsvpStatus: 'ATTENDING',
          isCheckedIn: false,
          isDeclined: false,
        ),
      ];

      final noted = CheckInAllGuestsTab.filterPlaces(
        places,
        filter: CheckInGuestFilter.hasNote,
        query: '',
      );
      expect(noted.length, 1);
      expect(noted.first.personName, 'Cô Mai');
    });

    testWidgets(
        'CheckInGroupDetailView shows 1-tap Call pill and Dietary/Note banner',
        (tester) async {
      const plan = OpsSeatingPlan(
        version: 1,
        tables: [],
        totalAssigned: 0,
        totalArrived: 0,
        arrivedUnseatedCount: 0,
        guests: [
          OpsGuestGroup(
            id: 'g-1',
            recipientName: 'Gia đình Cô Lan',
            phone: '0909888777',
            note: '1 suất ăn chay, cần ghế trẻ em',
          ),
        ],
        places: [
          OpsSeatingPlaceItem(
            placeId: 'p-1',
            guestId: 'g-1',
            groupName: 'Gia đình Cô Lan',
            personName: 'Cô Lan',
            position: 1,
            rsvpStatus: 'ATTENDING',
            isCheckedIn: false,
            isDeclined: false,
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CheckInGroupDetailView(
                plan: plan,
                guestId: 'g-1',
                busy: false,
                canCheckIn: true,
                canEditSeating: true,
                onCheckInGroup: () {},
                onCheckInPlace: (_) {},
                onUndoPlace: (_) {},
                onMovePlace: (_) {},
                onReleaseSeat: (_) {},
                onAssignAndCheckIn: (_) {},
                onAddCompanion: () {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('Gọi 0909888777'), findsOneWidget);
      expect(
        find.textContaining('1 suất ăn chay, cần ghế trẻ em'),
        findsOneWidget,
      );
    });

    testWidgets(
        'CheckInTablesTab shows Gợi ý xếp bàn only when canEditSeating is true',
        (tester) async {
      const emptyPlan = OpsSeatingPlan(
        version: 1,
        tables: [],
        totalAssigned: 0,
        totalArrived: 0,
        arrivedUnseatedCount: 0,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CheckInTablesTab(
              plan: emptyPlan,
              isMapMode: false,
              onToggleMode: () {},
              onInspectTable: (_) {},
              canEditSeating: true,
              onAutoArrange: () {},
            ),
          ),
        ),
      );
      expect(find.text('Gợi ý xếp bàn'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CheckInTablesTab(
              plan: emptyPlan,
              isMapMode: false,
              onToggleMode: () {},
              onInspectTable: (_) {},
              canEditSeating: false,
              onAutoArrange: () {},
            ),
          ),
        ),
      );
      expect(find.text('Gợi ý xếp bàn'), findsNothing);
    });
  });

  group('Guest Multi-Reception Hub, Thank You Letter & QR Fullscreen Modal', () {
    testWidgets(
        'renders Thank You card, Multi-Reception RSVP pills, and Fullscreen QR modal',
        (tester) async {
      const token = 'guest-ux-tok';

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            guestInvitationProvider(token).overrideWith(
              (_) async => const GuestInvitationDetail(
                token: token,
                weddingTitle: 'Đám cưới Minh & Lan',
                recipientName: 'Anh Hoàng',
                honorific: 'Anh',
                receptionName: 'Tiệc nhà trai',
                venueName: 'Mộc Garden',
                startsAt: '2027-01-08T11:00:00Z',
              ),
            ),
            guestThankYouLetterProvider(token).overrideWith(
              (_) async => const GuestThankYouLetter(
                guestName: 'Anh Hoàng',
                weddingTitle: 'Đám cưới Minh & Lan',
                content: 'Cảm ơn anh Hoàng đã chung vui cùng gia đình hai bên!',
              ),
            ),
            guestRsvpProvider(token).overrideWith(
              (_) async => const GuestRsvpData(
                version: 1,
                status: 'PENDING',
                expectedPeople: 2,
                confirmedPartySize: 2,
              ),
            ),
            guestRsvpHubProvider(token).overrideWith(
              (_) async => const GuestRsvpHubData(
                weddingTitle: 'Đám cưới Minh & Lan',
                recipientName: 'Anh Hoàng',
                receptions: [
                  GuestRsvpHubReception(
                    receptionInvitationId: 'ri-1',
                    receptionId: 'r-1',
                    label: 'Tiệc nhà gái',
                    rsvp: GuestRsvpData(
                      version: 2,
                      status: 'ATTENDING',
                      expectedPeople: 2,
                      confirmedPartySize: 2,
                      hasResponded: true,
                    ),
                  ),
                  GuestRsvpHubReception(
                    receptionInvitationId: 'ri-2',
                    receptionId: 'r-2',
                    label: 'Lễ Thành Hôn',
                    rsvp: GuestRsvpData(
                      version: 0,
                      status: 'PENDING',
                      expectedPeople: 2,
                      confirmedPartySize: 2,
                    ),
                  ),
                ],
              ),
            ),
            guestQrBytesProvider(token).overrideWith((_) async => _tinyPng),
            guestSeatingMapProvider(token).overrideWith(
              (_) async => const GuestSeatingMapResponse(
                published: false,
                recipientName: 'Anh Hoàng',
                receptions: [],
              ),
            ),
          ],
          child: const MaterialApp(
            home: GuestInvitationShellScreen(token: token),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Thank you card on Overview tab
      expect(find.text('THIỆP CẢM ƠN TỪ CÔ DÂU & CHÚ RỂ'), findsOneWidget);
      expect(
        find.textContaining('Cảm ơn anh Hoàng đã chung vui'),
        findsOneWidget,
      );

      // Switch to RSVP tab -> multi-reception hub pills appear
      await tester.tap(find.text('RSVP'));
      await tester.pumpAndSettle();
      expect(find.text('CHỌN BUỔI TIỆC ĐỂ XÁC NHẬN'), findsOneWidget);
      expect(find.text('Tiệc nhà gái ✓'), findsOneWidget);
      expect(find.text('Lễ Thành Hôn'), findsOneWidget);

      // Switch to Vé QR tab -> tap QR image to open fullscreen modal
      await tester.tap(find.text('Vé QR'));
      await tester.pumpAndSettle();
      expect(find.text('Chia sẻ'), findsOneWidget);
      expect(find.text('Thêm lịch'), findsOneWidget);

      await tester.tap(find.byType(Image).first);
      await tester.pumpAndSettle();
      expect(
        find.text('Đưa sát máy quét lễ tân để nhận diện ngay'),
        findsOneWidget,
      );
    });
  });

  group('Host Owner Tools — RSVP Dashboard, Reminders & Thank You', () {
    testWidgets('Owner sees RSVP Dashboard, Lock toggle, Reminders & Thank You',
        (tester) async {
      const weddingId = 'w-host-1';
      const rec = ReceptionSummary(
        id: 'r-1',
        name: 'Tiệc tối',
        status: 'ACTIVE',
      );
      const ownerAccess = WeddingAccess(
        weddingId: weddingId,
        isOwner: true,
        permissions: {
          WeddingPermissions.guestEdit,
          WeddingPermissions.rsvpView,
        },
        receptionIds: ['r-1'],
        scopes: [],
      );
      const key = (weddingId: weddingId, receptionId: 'r-1');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            opsRsvpDashboardProvider(key).overrideWith(
              (_) async => const OpsRsvpDashboard(
                invited: 40,
                attending: 30,
                maybe: 4,
                declined: 2,
                notResponded: 4,
                responseRate: 0.9,
                expectedPeople: 72,
                companions: 32,
                maybePeople: 6,
                lockedGuests: 0,
                needsActionCount: 1,
                bySide: [
                  OpsRsvpSideStat(
                    side: 'BRIDE',
                    invited: 20,
                    responded: 18,
                    expected: 36,
                  ),
                ],
              ),
            ),
            opsRsvpReminderSummaryProvider(key).overrideWith(
              (_) async => const OpsRsvpReminderSummary(
                notResponded: 4,
                canRemindNow: 3,
                autoEnabled: true,
                sentCount: 10,
                pendingCount: 0,
                failedCount: 0,
              ),
            ),
            opsRsvpRequestsProvider(key).overrideWith((_) async => const []),
            opsPostReceptionSummaryProvider(
              (weddingId: weddingId, receptionId: 'r-1'),
            ).overrideWith(
              (_) async => const OpsPostReceptionSummary(
                receptionName: 'Tiệc tối',
                status: 'ACTIVE',
                invitedPlaces: 80,
                rsvpConfirmedPlaces: 72,
                actualEnteredTotal: 60,
                configuredTables: 8,
                reserveTables: 2,
                openReserveTables: 0,
                extraEmergencyReserveTables: 0,
                emergencyReasons: [],
              ),
            ),
            opsThankYouTemplatesProvider(weddingId).overrideWith(
              (_) async => const [
                OpsThankYouTemplate(
                  id: 'tpl-1',
                  title: 'Mẫu cảm ơn trang trọng',
                  status: 'APPROVED',
                  tone: 'FORMAL',
                ),
              ],
            ),
            opsThankYouRecipientsProvider(key).overrideWith(
              (_) async => const [
                OpsThankYouRecipient(
                  guestId: 'g-1',
                  name: 'Anh An',
                  email: 'an@example.com',
                  attended: true,
                ),
              ],
            ),
            opsThankYouBatchesProvider(weddingId)
                .overrideWith((_) async => const []),
            opsCoHostsProvider(weddingId).overrideWith((_) async => const []),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: OpsOwnerToolsSection(
                  weddingId: weddingId,
                  reception: rec,
                  access: ownerAccess,
                  mode: OpsOwnerToolsMode.all,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('TỔNG QUAN RSVP (90% PHẢN HỒI)'), findsOneWidget);
      expect(find.text('Khóa RSVP'), findsOneWidget);
      expect(find.text('Nhắc lịch RSVP'), findsOneWidget);
      expect(find.text('THIỆP CẢM ƠN SAU TIỆC'), findsOneWidget);
      expect(find.text('Gửi thiệp cảm ơn'), findsOneWidget);
    });
  });
}
