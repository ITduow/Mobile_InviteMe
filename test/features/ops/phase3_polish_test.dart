import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:invite_me/core/offline/offline_queue_service.dart';
import 'package:invite_me/core/router/route_names.dart';
import 'package:invite_me/core/storage/local_storage_service.dart';
import 'package:invite_me/core/theme/theme_mode_provider.dart';
import 'package:invite_me/core/utils/vietnamese_text.dart';
import 'package:invite_me/features/guest/data/guest_repository.dart';
import 'package:invite_me/features/guest/domain/entities/guest_models.dart';
import 'package:invite_me/features/guest/presentation/providers/guest_providers.dart';
import 'package:invite_me/features/guest/presentation/screens/guest_wallet_screen.dart';
import 'package:invite_me/features/ops/domain/ops_models.dart';
import 'package:invite_me/features/ops/presentation/providers/ops_providers.dart';
import 'package:invite_me/features/ops/presentation/screens/wedding_ops_shell_screen.dart';
import 'package:invite_me/features/weddings/domain/wedding_models.dart';
import 'package:invite_me/features/weddings/presentation/providers/wedding_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('vietnamese_text helpers', () {
    test('removeDiacritics strips Vietnamese tones and đ/Đ', () {
      expect(
        removeDiacritics('Nguyễn Thị Ánh Điệp'),
        'nguyen thi anh diep',
      );
      expect(
        removeDiacritics('ĐẶNG HOÀNG ỨNG - Bàn 01'),
        'dang hoang ung - ban 01',
      );
    });

    test('matchesVietnameseQuery matches accent-insensitive and trims', () {
      expect(matchesVietnameseQuery('Nguyễn Văn An', 'nguyen van'), isTrue);
      expect(matchesVietnameseQuery('Trần Thị Bình', 'TRAN THI B'), isTrue);
      expect(matchesVietnameseQuery('Bàn Dự Phòng 1', 'du phong'), isTrue);
      expect(matchesVietnameseQuery('Nguyễn Văn An', ''), isTrue);
      expect(matchesVietnameseQuery('Nguyễn Văn An', 'pham minh'), isFalse);
    });
  });

  group('GuestRsvpData & GuestRsvpAttendeeInput (BE Parity)', () {
    test('parses participants, pending extra names, dietary and auto-approve info', () {
      final data = GuestRsvpData.fromJson({
        'version': 4,
        'rsvpId': 'rsvp-1',
        'status': 'ATTENDING',
        'maxPeople': 2,
        'confirmedPartySize': 2,
        'recipientName': 'Nguyễn Văn An',
        'dietaryNote': '1 suất ăn chay',
        'note': 'Cần ghế trẻ em',
        'autoApproveExtraRemaining': 1,
        'allowExtraSlotRequests': true,
        'thankYouMessage': 'Cảm ơn gia đình anh An đã xác nhận!',
        'participants': [
          {
            'id': 'p1',
            'guestId': 'g1',
            'fullName': 'Nguyễn Văn An',
            'attendanceStatus': 'ATTENDING',
          },
          {
            'id': 'p2',
            'guestId': 'g1',
            'fullName': 'Trần Thị Hoa',
            'attendanceStatus': 'MAYBE',
          },
        ],
        'pendingRequest': {
          'extraAttendees': [
            {'fullName': 'Bé Mít'},
          ],
        },
      });

      expect(data.version, 4);
      expect(data.hasResponded, isTrue);
      expect(data.pendingApproval, isTrue);
      expect(data.dietaryNote, '1 suất ăn chay');
      expect(data.autoApproveExtraRemaining, 1);
      expect(data.allowExtraSlotRequests, isTrue);
      expect(data.thankYouMessage, 'Cảm ơn gia đình anh An đã xác nhận!');
      expect(data.participants.length, 2);
      expect(data.participants[1].attendanceStatus, 'MAYBE');
      expect(data.pendingExtraNames, ['Bé Mít']);
    });

    test('GuestRsvpAttendeeInput.toJson omits null IDs and trims fullName', () {
      const existing = GuestRsvpAttendeeInput(
        participantId: 'p1',
        guestId: 'g1',
        fullName: '  Nguyễn Văn An  ',
        decision: 'ATTENDING',
      );
      expect(existing.toJson(), {
        'participantId': 'p1',
        'guestId': 'g1',
        'fullName': 'Nguyễn Văn An',
        'decision': 'ATTENDING',
      });

      const extra = GuestRsvpAttendeeInput(
        fullName: '  Trần Thị Bình ',
        decision: 'ATTENDING',
      );
      expect(extra.toJson(), {
        'fullName': 'Trần Thị Bình',
        'decision': 'ATTENDING',
      });
    });
  });

  group('ThemeModeNotifier', () {
    test('defaults to ThemeMode.system and persists changes', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final local = LocalStorageService(prefs);

      final notifier = ThemeModeNotifier(local);
      expect(notifier.state, ThemeMode.system);

      await notifier.setMode(ThemeMode.dark);
      expect(notifier.state, ThemeMode.dark);

      final reloaded = ThemeModeNotifier(local);
      expect(reloaded.state, ThemeMode.dark);

      await reloaded.setMode(ThemeMode.light);
      expect(ThemeModeNotifier(local).state, ThemeMode.light);
    });
  });

  group('GuestWalletScreen widget tests', () {
    Widget buildHarness(List<String> navigatedPaths) {
      final router = GoRouter(
        initialLocation: RoutePaths.guestWallet,
        routes: [
          GoRoute(
            path: RoutePaths.guestWallet,
            builder: (_, _) => const GuestWalletScreen(),
          ),
          GoRoute(
            path: RoutePaths.guestInvite,
            builder: (_, state) {
              navigatedPaths.add(state.uri.path);
              return Scaffold(
                body: Text('INVITE:${state.pathParameters['token']}'),
              );
            },
          ),
          GoRoute(
            path: RoutePaths.guestAnnouncement,
            builder: (_, state) {
              navigatedPaths.add(state.uri.path);
              return Scaffold(
                body: Text('ANNOUNCEMENT:${state.pathParameters['slug']}'),
              );
            },
          ),
          GoRoute(
            path: RoutePaths.login,
            builder: (_, _) => const Scaffold(body: Text('LOGIN')),
          ),
        ],
      );
      return ProviderScope(
        overrides: [
          guestRepositoryProvider.overrideWithValue(
            GuestRepository(dio: Dio()),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      );
    }

    testWidgets('shows validation error when input is empty', (tester) async {
      final visited = <String>[];
      await tester.pumpWidget(buildHarness(visited));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mở thiệp mời'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Hãy dán đường link thiệp mời, thiệp báo hỷ hoặc mã thiệp hợp lệ.',
        ),
        findsOneWidget,
      );
      expect(visited, isEmpty);
    });

    testWidgets('routes announcement link to announcement screen',
        (tester) async {
      final visited = <String>[];
      await tester.pumpWidget(buildHarness(visited));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField),
        'https://inviteme.vn/announcements/khoi-my',
      );
      await tester.tap(find.text('Mở thiệp mời'));
      await tester.pumpAndSettle();

      expect(find.text('ANNOUNCEMENT:khoi-my'), findsOneWidget);
      expect(visited, ['/guest/announcement/khoi-my']);
    });

    testWidgets('routes invitation link to guest invite screen',
        (tester) async {
      final visited = <String>[];
      await tester.pumpWidget(buildHarness(visited));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField),
        'https://inviteme.vn/invite/tok-abc-123',
      );
      await tester.tap(find.text('Mở thiệp mời'));
      await tester.pumpAndSettle();

      expect(find.text('INVITE:tok-abc-123'), findsOneWidget);
      expect(visited, ['/guest/invite/tok-abc-123']);
    });
  });

  group('WeddingOpsShellScreen RBAC & Live/Offline UI', () {
    const weddingId = 'w-1';
    const reception = ReceptionSummary(
      id: 'r-1',
      name: 'Lễ Thành Hôn',
      status: 'ACTIVE',
    );

    Widget buildOpsHarness({
      required WeddingAccess access,
      List<OfflineOperation> initialQueue = const [],
    }) {
      return ProviderScope(
        overrides: [
          receptionsListProvider(weddingId)
              .overrideWith((ref) async => [reception]),
          weddingAccessProvider((weddingId: weddingId, receptionId: 'r-1'))
              .overrideWith((ref) async => access),
          opsSeatingPlanProvider((weddingId: weddingId, receptionId: 'r-1'))
              .overrideWith(
            (ref) async => const OpsSeatingPlan(
              version: 1,
              tables: [],
              totalAssigned: 0,
              totalArrived: 0,
              arrivedUnseatedCount: 0,
            ),
          ),
          opsUnreadCountProvider(weddingId).overrideWith((ref) async => 2),
          offlineQueueProvider.overrideWith((ref) {
            final notifier = OfflineQueueNotifier(const OfflineQueueService(null));
            for (final op in initialQueue) {
              notifier.enqueue(op);
            }
            return notifier;
          }),
        ],
        child: const MaterialApp(
          home: WeddingOpsShellScreen(weddingId: weddingId),
        ),
      );
    }

    testWidgets(
        'Owner sees consolidated 3 nav tabs (Đón khách, Quà mừng, Điều hành), Chủ tiệc badge, and toggleable Live chip',
        (tester) async {
      const ownerAccess = WeddingAccess(
        weddingId: weddingId,
        isOwner: true,
        permissions: <String>{},
        scopes: [],
        receptionIds: [],
      );

      await tester.pumpWidget(buildOpsHarness(access: ownerAccess));
      await tester.pumpAndSettle();

      expect(find.textContaining('Chủ tiệc'), findsOneWidget);
      expect(find.text('Live'), findsOneWidget);
      expect(find.text('Đón khách / Check-in'), findsOneWidget);
      expect(find.text('Quà mừng'), findsOneWidget);
      expect(find.text('Điều hành'), findsOneWidget);

      await tester.tap(find.text('Live'));
      await tester.pumpAndSettle();
      expect(find.text('Tạm dừng'), findsOneWidget);
    });

    testWidgets(
        'Check-in only Co-host sees 2 nav tabs (Đón khách, Điều hành), hides Quà mừng, and shows offline banner',
        (tester) async {
      const cohostAccess = WeddingAccess(
        weddingId: weddingId,
        isOwner: false,
        permissions: {WeddingPermissions.checkinManage},
        scopes: [],
        receptionIds: [],
      );
      final queuedOp = OfflineOperation(
        id: 'op-1',
        type: OfflineOpType.checkIn,
        weddingId: weddingId,
        receptionId: 'r-1',
        label: 'Check-in Nguyễn Văn A',
        payload: const {'guestId': 'g1', 'placeIds': ['p1']},
        createdAt: DateTime(2026, 12, 28),
      );

      await tester.pumpWidget(
        buildOpsHarness(access: cohostAccess, initialQueue: [queuedOp]),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Đồng tổ chức'), findsOneWidget);
      expect(find.text('Đón khách / Check-in'), findsOneWidget);
      expect(find.text('Điều hành'), findsOneWidget);
      expect(find.text('Quà mừng'), findsNothing);
      expect(find.text('Đồng bộ ngay'), findsOneWidget);
    });
  });
}
