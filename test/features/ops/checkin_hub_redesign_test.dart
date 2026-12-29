import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invite_me/features/ops/domain/ops_models.dart';
import 'package:invite_me/features/ops/presentation/providers/ops_providers.dart';
import 'package:invite_me/features/ops/presentation/widgets/checkin_hub/checkin_all_guests_tab.dart';
import 'package:invite_me/features/ops/presentation/widgets/checkin_hub/checkin_assign_seat_sheet.dart';
import 'package:invite_me/features/ops/presentation/widgets/checkin_hub/checkin_hub_view.dart';
import 'package:invite_me/features/ops/presentation/widgets/checkin_hub/checkin_walkin_and_companion_sheets.dart';
import 'package:invite_me/features/ops/presentation/widgets/checkin_hub/host_floor_map_canvas.dart';
import 'package:invite_me/features/weddings/domain/wedding_models.dart';

OpsSeatingPlan _samplePlan() {
  return OpsSeatingPlan.fromJson({
    'version': 7,
    'tables': [
      {
        'id': 't1',
        'name': 'Bàn Gia Đình Nội',
        'capacity': 10,
        'side': 'GROOM',
        'group': 'FAMILY',
        'isReserve': false,
      },
      {
        'id': 't2',
        'name': 'Bàn Gia Đình Ngoại',
        'capacity': 10,
        'side': 'BRIDE',
        'group': 'FAMILY',
        'isReserve': false,
      },
      {
        'id': 'dp1',
        'name': 'DP 01',
        'capacity': 8,
        'isReserve': true,
        'reserveOpenedAt': null,
      },
    ],
    'guests': [
      {
        'id': 'grp_noi',
        'recipientName': 'Gia đình ông bà nội',
        'side': 'GROOM',
        'expectedPeople': 3,
        'note': 'Ăn chay',
      },
      {
        'id': 'grp_ngoai',
        'recipientName': 'Gia đình ngoại',
        'side': 'BRIDE',
        'expectedPeople': 1,
      },
    ],
    'places': [
      {
        'id': 'p1',
        'guestId': 'grp_noi',
        'position': 1,
        'isCheckedIn': true,
        'isDeclined': false,
        'person': {
          'fullName': 'Ông Nguyễn Văn Hùng',
          'attendanceStatus': 'ATTENDING',
          'dietaryNote': 'Ít đường',
        },
      },
      {
        'id': 'p2',
        'guestId': 'grp_noi',
        'position': 2,
        'isCheckedIn': false,
        'isDeclined': false,
        'person': {
          'fullName': 'Bác gái Lê Thị Mai',
          'attendanceStatus': 'ATTENDING',
        },
      },
      {
        'id': 'p3',
        'guestId': 'grp_noi',
        'position': 3,
        'isCheckedIn': false,
        'isDeclined': true,
        'person': {
          'fullName': 'Em Nguyễn Thành Đạt',
          'attendanceStatus': 'DECLINED',
        },
      },
      {
        'id': 'p4',
        'guestId': 'grp_ngoai',
        'position': 1,
        'isCheckedIn': false,
        'isDeclined': false,
        'person': {
          'fullName': 'Cậu Lê Văn Bình',
          'attendanceStatus': 'ATTENDING',
          'dietaryNote': 'Không rượu',
        },
      },
    ],
    'assignments': [
      {'placeId': 'p1', 'tableId': 't1', 'seatNumber': 1},
      {'placeId': 'p2', 'tableId': 't1', 'seatNumber': 2},
      {'placeId': 'p4', 'tableId': 't2', 'seatNumber': 1},
    ],
    'arrivalSeats': [
      {
        'arrivalId': 'arr1',
        'tableId': 't2',
        'seatNumber': 2,
        'guestName': 'Khách vãng lai 1',
      },
    ],
  });
}

void main() {
  group('OpsSeatingPlan Check-in Hub Domain Logic', () {
    test('parses groups, places, stats, empty seats, and family table suggestion', () {
      final plan = _samplePlan();

      expect(plan.arrivedCount, 2); // p1 + arrivalSeats walk-in
      expect(plan.seatedPendingCount, 2); // p2 + p4
      expect(plan.unseatedCount, 1); // p3 declined unseated
      expect(plan.mainFreeSeats, 16); // (10-2) + (10-2)
      expect(plan.reserveFreeSeats, 8);
      expect(plan.capacityLevel, OpsCapacityLevel.normal);
      expect(plan.capacitySummaryText, 'Còn trống: 16 chính · 8 dự phòng');

      final t1 = plan.tableById('t1')!;
      expect(plan.emptySeatNumbers(t1), [3, 4, 5, 6, 7, 8, 9, 10]);

      // p3 belongs to grp_noi whose members sit at t1 -> suggests t1
      final suggested = plan.suggestedTablesForGroup('grp_noi');
      expect(suggested.map((t) => t.id), ['t1']);
      // Excluding t1 yields empty
      expect(
        plan.suggestedTablesForGroup('grp_noi', excludeTableId: 't1'),
        isEmpty,
      );
    });

    test('computes warning, reserveOnly, and full capacity levels accurately', () {
      const warningPlan = OpsSeatingPlan(
        version: 1,
        tables: [
          OpsSeatingTable(
            id: 't1',
            name: 'Bàn 1',
            capacity: 10,
            isReserve: false,
            isOpen: false,
            isExtraEmergency: false,
            assignedCount: 7,
            arrivedCount: 5,
            guests: [],
          ),
          OpsSeatingTable(
            id: 'dp1',
            name: 'DP 01',
            capacity: 8,
            isReserve: true,
            isOpen: false,
            isExtraEmergency: false,
            assignedCount: 0,
            arrivedCount: 0,
            guests: [],
          ),
        ],
        totalAssigned: 7,
        totalArrived: 5,
        arrivedUnseatedCount: 0,
      );
      expect(warningPlan.capacityLevel, OpsCapacityLevel.warning);
      expect(
        warningPlan.capacitySummaryText,
        'Bàn chính sắp đầy (3) · 8 dự phòng',
      );

      const reserveOnlyPlan = OpsSeatingPlan(
        version: 1,
        tables: [
          OpsSeatingTable(
            id: 't1',
            name: 'Bàn 1',
            capacity: 10,
            isReserve: false,
            isOpen: false,
            isExtraEmergency: false,
            assignedCount: 10,
            arrivedCount: 10,
            guests: [],
          ),
          OpsSeatingTable(
            id: 'dp1',
            name: 'DP 01',
            capacity: 8,
            isReserve: true,
            isOpen: false,
            isExtraEmergency: false,
            assignedCount: 0,
            arrivedCount: 0,
            guests: [],
          ),
        ],
        totalAssigned: 10,
        totalArrived: 10,
        arrivedUnseatedCount: 0,
      );
      expect(reserveOnlyPlan.capacityLevel, OpsCapacityLevel.reserveOnly);
      expect(
        reserveOnlyPlan.capacitySummaryText,
        'Hết bàn chính · Còn 8 chỗ dự phòng',
      );

      const fullPlan = OpsSeatingPlan(
        version: 1,
        tables: [
          OpsSeatingTable(
            id: 't1',
            name: 'Bàn 1',
            capacity: 10,
            isReserve: false,
            isOpen: false,
            isExtraEmergency: false,
            assignedCount: 10,
            arrivedCount: 10,
            guests: [],
          ),
        ],
        totalAssigned: 10,
        totalArrived: 10,
        arrivedUnseatedCount: 0,
      );
      expect(fullPlan.capacityLevel, OpsCapacityLevel.full);
      expect(fullPlan.capacitySummaryText, 'Đã kín toàn bộ chỗ ngồi');
    });

    test('CheckInAllGuestsTab.filterPlaces supports 5 filters + accent-insensitive search', () {
      final plan = _samplePlan();

      expect(
        CheckInAllGuestsTab.filterPlaces(
          plan.places,
          filter: CheckInGuestFilter.arrived,
          query: '',
        ).length,
        2,
      );
      expect(
        CheckInAllGuestsTab.filterPlaces(
          plan.places,
          filter: CheckInGuestFilter.pending,
          query: '',
        ).length,
        2,
      );
      expect(
        CheckInAllGuestsTab.filterPlaces(
          plan.places,
          filter: CheckInGuestFilter.unseated,
          query: '',
        ).map((e) => e.placeId),
        ['p3'],
      );
      expect(
        CheckInAllGuestsTab.filterPlaces(
          plan.places,
          filter: CheckInGuestFilter.extra,
          query: '',
        ).length,
        1,
      );
      expect(
        CheckInAllGuestsTab.filterPlaces(
          plan.places,
          filter: CheckInGuestFilter.all,
          query: 'nguyen thanh dat',
        ).map((e) => e.placeId),
        ['p3'],
      );
    });
  });

  group('CheckInHubView Widget Tests (1:1 Prototype UX)', () {
    const ownerAccess = WeddingAccess(
      weddingId: 'w-1',
      isOwner: true,
      permissions: <String>{},
      scopes: [],
      receptionIds: [],
    );
    const reception = ReceptionSummary(
      id: 'r-1',
      name: 'Tiệc nhà trai',
      status: 'ACTIVE',
    );

    Widget buildHub(OpsSeatingPlan plan) {
      return ProviderScope(
        overrides: [
          opsSeatingPlanProvider((weddingId: 'w-1', receptionId: 'r-1'))
              .overrideWith((ref) async => plan),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: CheckInHubView(
              weddingId: 'w-1',
              reception: reception,
              access: ownerAccess,
            ),
          ),
        ),
      );
    }

    testWidgets('switches between Đón khách, Bàn (List & Sơ đồ), and Khách tabs',
        (tester) async {
      final plan = _samplePlan();
      await tester.pumpWidget(buildHub(plan));
      await tester.pumpAndSettle();

      expect(find.text('Đón khách / Check-in'), findsOneWidget);
      expect(find.text('ACTIVE'), findsOneWidget);
      expect(find.text('Quét QR'), findsOneWidget);
      expect(find.text('Còn trống: 16 chính · 8 dự phòng'), findsOneWidget);
      expect(find.text('Gia đình ông bà nội'), findsOneWidget);

      // Switch to Bàn tab
      await tester.tap(find.text('Bàn (3)'));
      await tester.pumpAndSettle();
      expect(find.text('Bàn tiệc (3)'), findsOneWidget);
      expect(find.text('Bàn Gia Đình Nội'), findsOneWidget);

      // Toggle to Interactive Host Floor Map view
      await tester.tap(find.text('Sơ đồ'));
      await tester.pumpAndSettle();
      final mapFinder = find.byType(HostFloorMapCanvas);
      expect(mapFinder, findsOneWidget);
      expect(
        find.descendant(of: mapFinder, matching: find.text('Đã đến')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: mapFinder, matching: find.text('Đã xếp chỗ')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: mapFinder, matching: find.text('Ghế trống')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: mapFinder, matching: find.text('Dự phòng')),
        findsOneWidget,
      );

      // Switch to Khách tab
      await tester.tap(find.text('Khách (5)'));
      await tester.pumpAndSettle();
      expect(find.text('Tất cả (5)'), findsOneWidget);
      expect(find.text('Chưa có bàn (1)'), findsOneWidget);
    });

    testWidgets('opens Group Detail view with seated + unseated sections and release modal',
        (tester) async {
      final plan = _samplePlan();
      await tester.pumpWidget(buildHub(plan));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Gia đình ông bà nội'));
      await tester.pumpAndSettle();

      expect(find.text('Quay lại'), findsOneWidget);
      expect(find.text('Điểm danh bàn có sẵn'), findsOneWidget);
      expect(find.text('ĐÃ XẾP BÀN (2)'), findsOneWidget);
      expect(find.text('CHƯA CÓ BÀN · TỪ CHỐI / PHÂN VÂN (1)'), findsOneWidget);
      expect(find.text('Ông Nguyễn Văn Hùng'), findsOneWidget);
      expect(find.text('Em Nguyễn Thành Đạt'), findsOneWidget);
      expect(find.text('+ Thêm người đi kèm (+1)'), findsOneWidget);

      // Tap "Báo vắng & nhả ghế" on pending guest Bác gái Lê Thị Mai
      await tester.tap(find.text('Báo vắng & nhả ghế'));
      await tester.pumpAndSettle();
      expect(find.text('Báo vắng & nhả ghế?'), findsOneWidget);
      expect(find.text('Xác nhận nhả ghế'), findsOneWidget);
    });

    testWidgets(
        '2-Step Seat Sheet shows family suggestion, seat picker, and swap vs bump options with dietary alert',
        (tester) async {
      final plan = _samplePlan();
      final unseatedGuest = plan.places.firstWhere((p) => p.placeId == 'p3');

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) => Scaffold(
              body: Column(
                children: [
                  ElevatedButton(
                    onPressed: () => showCheckInAssignSeatSheet(
                      context: ctx,
                      plan: plan,
                      mode: SeatSheetMode.assign,
                      subject: unseatedGuest,
                      canEditSeating: true,
                      canOpenReserve: true,
                    ),
                    child: const Text('OPEN_ASSIGN'),
                  ),
                  ElevatedButton(
                    onPressed: () => showCheckInAssignSeatSheet(
                      context: ctx,
                      plan: plan,
                      mode: SeatSheetMode.move,
                      subject: plan.places.firstWhere((p) => p.placeId == 'p1'),
                      initialTable: plan.tableById('t2'),
                      canEditSeating: true,
                      canOpenReserve: true,
                    ),
                    child: const Text('OPEN_MOVE'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // 1. Test Assign 2-step flow with Family Suggestion
      await tester.tap(find.text('OPEN_ASSIGN'));
      await tester.pumpAndSettle();
      expect(find.text('GỢI Ý · CÙNG NHÓM GIA ĐÌNH'), findsOneWidget);
      expect(find.text('Bàn Gia Đình Nội · Gia đình ông bà nội'), findsOneWidget);

      await tester.tap(find.text('Bàn Gia Đình Nội · Gia đình ông bà nội'));
      await tester.pumpAndSettle();
      expect(find.text('Chọn bàn khác'), findsOneWidget);
      expect(find.text('CHỌN GHẾ TRỐNG'), findsOneWidget);
      expect(find.text('G3'), findsOneWidget);
      expect(find.text('Xếp vào Bàn Gia Đình Nội · G3 & Check-in'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      // 2. Test Move flow -> tapping pending occupant Cậu Lê Văn Bình shows Swap vs Bump + dietary alert
      await tester.tap(find.text('OPEN_MOVE'));
      await tester.pumpAndSettle();
      expect(find.text('Chạm để đổi chỗ'), findsOneWidget);
      await tester.tap(find.text('Cậu Lê Văn Bình'));
      await tester.pumpAndSettle();

      expect(find.text('Đổi chéo chỗ'), findsOneWidget);
      expect(find.text('Lấy ghế G1 cho Ông Nguyễn Văn Hùng'), findsOneWidget);
      expect(
        find.textContaining('Ghi chú ăn uống: Ít đường, Không rượu'),
        findsOneWidget,
      );
    });

    testWidgets('Walk-in Sheet detects duplicate guest name and offers force create',
        (tester) async {
      final plan = _samplePlan();
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showCheckInWalkInSheet(
                  context: ctx,
                  existingPlaces: plan.places,
                ),
                child: const Text('OPEN_WALKIN'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('OPEN_WALKIN'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).first,
        'Ong Nguyen Van Hung',
      );
      await tester.tap(find.text('Tiếp tục chọn bàn & ghế'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('"Ông Nguyễn Văn Hùng" đã có trong danh sách'),
        findsOneWidget,
      );
      expect(find.text('Vẫn tạo khách mới'), findsOneWidget);
    });
  });
}
