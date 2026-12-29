import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invite_me/core/theme/app_theme.dart';
import 'package:invite_me/features/ops/data/ops_repository.dart';
import 'package:invite_me/features/ops/domain/ops_models.dart';
import 'package:invite_me/features/ops/presentation/providers/ops_providers.dart';
import 'package:invite_me/features/ops/presentation/screens/seating_studio_screen.dart';
import 'package:invite_me/features/ops/presentation/widgets/checkin_hub/checkin_assign_seat_sheet.dart';
import 'package:invite_me/features/ops/presentation/widgets/checkin_hub/checkin_table_editor_sheets.dart';
import 'package:invite_me/features/ops/presentation/widgets/checkin_hub/checkin_tables_tab.dart';
import 'package:invite_me/features/ops/presentation/widgets/checkin_hub/host_floor_map_canvas.dart';
import 'package:invite_me/features/weddings/domain/wedding_models.dart';

OpsSeatingPlan _samplePlan() {
  return const OpsSeatingPlan(
    version: 3,
    totalAssigned: 2,
    totalArrived: 1,
    arrivedUnseatedCount: 0,
    places: [
      OpsSeatingPlaceItem(
        placeId: 'p1',
        guestId: 'g1',
        groupName: 'Gia đình A',
        personName: 'Nguyễn Văn An',
        position: 1,
        rsvpStatus: 'ATTENDING',
        isCheckedIn: true,
        isDeclined: false,
        tableId: 't1',
        seatNumber: 1,
      ),
      OpsSeatingPlaceItem(
        placeId: 'p2',
        guestId: 'g1',
        groupName: 'Gia đình A',
        personName: 'Trần Thị Bình',
        position: 2,
        rsvpStatus: 'ATTENDING',
        isCheckedIn: false,
        isDeclined: false,
        tableId: 't1',
        seatNumber: 2,
      ),
      OpsSeatingPlaceItem(
        placeId: 'p3',
        guestId: 'g2',
        groupName: 'Bạn bè',
        personName: 'Phạm Minh Châu',
        position: 1,
        rsvpStatus: 'ATTENDING',
        isCheckedIn: false,
        isDeclined: false,
      ),
    ],
    tables: [
      OpsSeatingTable(
        id: 't1',
        name: 'G01',
        capacity: 10,
        side: 'BRIDE',
        row: 1,
        column: 1,
        isReserve: false,
        isOpen: true,
        isExtraEmergency: false,
        assignedCount: 2,
        arrivedCount: 1,
        guests: [
          OpsSeatedGuest(
            placeId: 'p1',
            guestId: 'g1',
            seatNumber: 1,
            name: 'Nguyễn Văn An',
            checkedIn: true,
            isWalkIn: false,
          ),
          OpsSeatedGuest(
            placeId: 'p2',
            guestId: 'g1',
            seatNumber: 2,
            name: 'Trần Thị Bình',
            checkedIn: false,
            isWalkIn: false,
          ),
        ],
      ),
      OpsSeatingTable(
        id: 't2',
        name: 'T01',
        capacity: 10,
        side: 'GROOM',
        row: 1,
        column: 1,
        isReserve: false,
        isOpen: true,
        isExtraEmergency: false,
        assignedCount: 0,
        arrivedCount: 0,
        guests: [],
      ),
    ],
  );
}

void main() {
  group('CheckInTablesTab & HostFloorMapCanvas (RBAC + Interactive Map)', () {
    testWidgets(
      'Couple / Co-host with SEATING_EDIT sees Thêm bàn, Publish toggle, and interactive HostFloorMapCanvas',
      (tester) async {
        var createTapped = false;
        var publishTapped = false;
        var isMap = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: StatefulBuilder(
              builder: (context, setState) => Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: CheckInTablesTab(
                    plan: _samplePlan(),
                    isMapMode: isMap,
                    canEditSeating: true,
                    isSeatingPublished: true,
                    onToggleMode: () => setState(() => isMap = !isMap),
                    onInspectTable: (_) {},
                    onCreateTable: () => createTapped = true,
                    onTogglePublish: () => publishTapped = true,
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.text('Thêm bàn'), findsOneWidget);
        expect(find.text('Đang công bố khách'), findsOneWidget);

        await tester.tap(find.text('Thêm bàn'));
        await tester.pump();
        expect(createTapped, isTrue);

        await tester.tap(find.text('Đang công bố khách'));
        await tester.pump();
        expect(publishTapped, isTrue);

        // Toggle to interactive Floor Map mode
        await tester.tap(find.text('Sơ đồ'));
        await tester.pumpAndSettle();
        expect(find.byType(HostFloorMapCanvas), findsOneWidget);
        expect(find.text('Đã đến'), findsOneWidget);
        expect(find.text('Ghế trống'), findsOneWidget);
      },
    );

    testWidgets(
      'Co-host without SEATING_EDIT cannot see Thêm bàn or Publish controls',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: CheckInTablesTab(
                  plan: _samplePlan(),
                  isMapMode: false,
                  canEditSeating: false,
                  isSeatingPublished: false,
                  onToggleMode: () {},
                  onInspectTable: (_) {},
                  onCreateTable: () {},
                  onTogglePublish: () {},
                ),
              ),
            ),
          ),
        );

        expect(find.text('Thêm bàn'), findsNothing);
        expect(find.text('Chưa công bố'), findsNothing);
        expect(find.text('Đang công bố khách'), findsNothing);
      },
    );
  });

  group('Table Inspect & Editor Bottom Sheets', () {
    testWidgets(
      'Inspect sheet shows Sửa bàn + Gộp bàn for occupied table and Sửa bàn + Xóa bàn for empty table',
      (tester) async {
        final plan = _samplePlan();
        SeatSheetOutcome? outcome;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Builder(
              builder: (context) => Scaffold(
                body: Column(
                  children: [
                    ElevatedButton(
                      onPressed: () async {
                        outcome = await showCheckInAssignSeatSheet(
                          context: context,
                          plan: plan,
                          mode: SeatSheetMode.inspect,
                          initialTable: plan.tables[0], // occupied G01
                          canEditSeating: true,
                          canOpenReserve: true,
                        );
                      },
                      child: const Text('Inspect G01'),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        outcome = await showCheckInAssignSeatSheet(
                          context: context,
                          plan: plan,
                          mode: SeatSheetMode.inspect,
                          initialTable: plan.tables[1], // empty T01
                          canEditSeating: true,
                          canOpenReserve: true,
                        );
                      },
                      child: const Text('Inspect T01'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        // Occupied table: Sửa bàn + Gộp bàn (no Xóa bàn)
        await tester.tap(find.text('Inspect G01'));
        await tester.pumpAndSettle();
        expect(find.text('Sửa bàn'), findsOneWidget);
        expect(find.text('Gộp bàn'), findsOneWidget);
        expect(find.text('Xóa bàn'), findsNothing);

        await tester.tap(find.text('Gộp bàn'));
        await tester.pumpAndSettle();
        expect(outcome, isA<SeatMergeTableOutcome>());

        // Empty table: Sửa bàn + Xóa bàn (no Gộp bàn)
        await tester.tap(find.text('Inspect T01'));
        await tester.pumpAndSettle();
        expect(find.text('Sửa bàn'), findsOneWidget);
        expect(find.text('Xóa bàn'), findsOneWidget);
        expect(find.text('Gộp bàn'), findsNothing);

        await tester.tap(find.text('Xóa bàn'));
        await tester.pumpAndSettle();
        expect(outcome, isA<SeatDeleteTableOutcome>());
      },
    );

    testWidgets('CreateTableSheet validates empty name and supports main & reserve tables',
        (tester) async {
      CreateTableDraft? draft;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  draft = await showCreateTableSheet(
                    context,
                    suggestedIndex: 9,
                  );
                },
                child: const Text('Open Create'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Create'));
      await tester.pumpAndSettle();

      // Clear name -> shows validation error
      await tester.enterText(find.byType(TextField).first, '   ');
      await tester.tap(find.text('Tạo bàn mới'));
      await tester.pump();
      expect(find.text('Vui lòng nhập tên bàn.'), findsOneWidget);
      expect(draft, isNull);

      // Valid main table
      await tester.enterText(find.byType(TextField).first, 'VIP 01');
      await tester.tap(find.text('Tạo bàn mới'));
      await tester.pumpAndSettle();
      expect(draft, isNotNull);
      expect(draft!.isReserve, isFalse);
      expect(draft!.name, 'VIP 01');
      expect(draft!.capacity, 10);
    });

    testWidgets('MergeTablesSheet selects eligible target table with enough seats',
        (tester) async {
      final plan = _samplePlan();
      MergeTablesDraft? draft;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  draft = await showMergeTablesSheet(
                    context,
                    sourceTable: plan.tables[0],
                    allTables: plan.tables,
                  );
                },
                child: const Text('Open Merge'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Merge'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('T01'));
      await tester.pump();
      await tester.tap(find.text('Gộp 2 khách sang T01'));
      await tester.pumpAndSettle();

      expect(draft, isNotNull);
      expect(draft!.targetTable.id, 't2');
      expect(draft!.arrivedOnly, isFalse);
    });
  });

  group('Full-Screen SeatingStudioScreen (Web Canvas 1:1 Parity)', () {
    testWidgets(
      'Owner opens SeatingStudioScreen in drag mode, adds a Hall Object, and activates Lưu bố cục',
      (tester) async {
        const key = (weddingId: 'w-1', receptionId: null);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              opsSeatingPlanProvider(key).overrideWith((_) async => _samplePlan()),
              opsSeatingPublicationProvider(key).overrideWith((_) async => true),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const SeatingStudioScreen(
                weddingId: 'w-1',
                reception: null,
                access: WeddingAccess(
                  weddingId: 'w-1',
                  isOwner: true,
                  permissions: {
                    WeddingPermissions.seatingView,
                    WeddingPermissions.seatingEdit,
                    WeddingPermissions.checkinManage,
                  },
                  scopes: [],
                  receptionIds: [],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Studio Sơ đồ bàn'), findsOneWidget);
        expect(find.text('Kéo ghế'), findsOneWidget);
        expect(find.text('Kéo bàn'), findsOneWidget);
        expect(find.byTooltip('Thêm bàn / Vật thể'), findsOneWidget);
        expect(find.byTooltip('Công cụ sơ đồ'), findsOneWidget);
        expect(find.text('Đã lưu'), findsOneWidget);

        // Kéo ghế mode is active by default: interactive seat circles + unseated guest tray visible
        expect(find.byKey(const Key('studio-seat-t1-1')), findsOneWidget);
        expect(find.byKey(const Key('studio-seat-t1-2')), findsOneWidget);
        expect(find.byKey(const Key('studio-seat-t2-1')), findsOneWidget);
        expect(find.text('Phạm Minh Châu'), findsOneWidget);

        // Collapse and re-expand the unseated guest tray
        await tester.tap(find.byTooltip('Thu gọn danh sách'));
        await tester.pump();
        expect(find.text('Phạm Minh Châu'), findsNothing);
        await tester.tap(find.byTooltip('Mở danh sách'));
        await tester.pump();
        expect(find.text('Phạm Minh Châu'), findsOneWidget);

        // Tap an unseated guest chip to pick them up for 2-tap seating
        await tester.tap(find.text('Phạm Minh Châu'));
        await tester.pump();
        expect(
          find.textContaining('Đang chọn: Phạm Minh Châu'),
          findsOneWidget,
        );
        await tester.tap(find.text('Bỏ chọn'));
        await tester.pump();

        // Open Công cụ sơ đồ sheet -> verifies Gợi ý xếp bàn, Dự trù bàn DP, Đang công bố
        await tester.tap(find.byTooltip('Công cụ sơ đồ'));
        await tester.pumpAndSettle();
        expect(find.text('Gợi ý xếp bàn'), findsOneWidget);
        expect(find.text('Dự trù bàn DP'), findsOneWidget);
        expect(find.text('Đang công bố'), findsOneWidget);

        // Open Palette via 'Thêm bàn / Vật thể' and drop a Hall Object ('Cửa vào') -> enables Lưu bố cục
        await tester.tap(find.text('Thêm bàn / Vật thể'));
        await tester.pumpAndSettle();
        expect(find.text('Bàn tròn'), findsOneWidget);
        expect(find.text('Dài 2 mặt'), findsOneWidget);
        expect(find.text('Dài 4 mặt'), findsOneWidget);
        expect(find.text('Cửa vào'), findsOneWidget);

        await tester.tap(find.text('Cửa vào'));
        await tester.pumpAndSettle();

        expect(find.text('Lưu bố cục'), findsOneWidget);
        expect(find.text('Cửa vào'), findsWidgets);
      },
    );

    testWidgets(
      'Co-host without SEATING_EDIT sees read-only Studio without drag/save tools',
      (tester) async {
        const key = (weddingId: 'w-2', receptionId: null);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              opsSeatingPlanProvider(key).overrideWith((_) async => _samplePlan()),
              opsSeatingPublicationProvider(key).overrideWith((_) async => false),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const SeatingStudioScreen(
                weddingId: 'w-2',
                reception: null,
                access: WeddingAccess(
                  weddingId: 'w-2',
                  isOwner: false,
                  permissions: {WeddingPermissions.seatingView},
                  scopes: [],
                  receptionIds: [],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Studio Sơ đồ bàn'), findsOneWidget);
        expect(find.text('Kéo ghế'), findsNothing);
        expect(find.text('Kéo bàn'), findsNothing);
        expect(find.byTooltip('Thêm bàn / Vật thể'), findsNothing);
        expect(find.byTooltip('Công cụ sơ đồ'), findsNothing);
        expect(find.text('Lưu bố cục'), findsNothing);
        expect(find.text('Phạm Minh Châu'), findsNothing);
      },
    );

    testWidgets(
      'Seat drag/tap interactions emit exact MOVE_PLACES, SWAP_PLACES, unassign payloads and block replacing checked-in guest',
      (tester) async {
        final recordedPatches = <Map<String, dynamic>>[];
        final dio = Dio(BaseOptions(baseUrl: 'http://test.local/api'));
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              if (options.method == 'PATCH' && options.data is Map) {
                recordedPatches.add(
                  Map<String, dynamic>.from(options.data as Map),
                );
              }
              handler.resolve(
                Response<Map<String, dynamic>>(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'version': 4,
                    'totalAssigned': 2,
                    'totalArrived': 1,
                    'arrivedUnseatedCount': 0,
                    'tables': const <dynamic>[],
                    'places': const <dynamic>[],
                  },
                ),
              );
            },
          ),
        );

        const key = (weddingId: 'w-3', receptionId: null);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              opsRepositoryProvider.overrideWithValue(OpsRepository(dio)),
              opsSeatingPlanProvider(key).overrideWith((_) async => _samplePlan()),
              opsSeatingPublicationProvider(key).overrideWith((_) async => true),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const SeatingStudioScreen(
                weddingId: 'w-3',
                reception: null,
                access: WeddingAccess(
                  weddingId: 'w-3',
                  isOwner: true,
                  permissions: {
                    WeddingPermissions.seatingView,
                    WeddingPermissions.seatingEdit,
                    WeddingPermissions.checkinManage,
                  },
                  scopes: [],
                  receptionIds: [],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Move unseated guest (p3: Phạm Minh Châu) to empty seat T01 seat 1
        await tester.tap(find.text('Phạm Minh Châu'));
        await tester.pump();
        await tester.tap(find.byKey(const Key('studio-seat-t2-1')));
        await tester.pumpAndSettle();

        expect(recordedPatches.length, 1);
        expect(recordedPatches.last['action'], 'MOVE_PLACES');
        expect(recordedPatches.last['tableId'], 't2');
        expect(recordedPatches.last['placeIds'], ['p3']);
        expect(recordedPatches.last['expectedVersion'], 3);

        // 2. Swap two seated guests (p2 on G01#2 -> p1 on G01#1)
        await tester.tap(find.byKey(const Key('studio-seat-t1-2')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('studio-seat-t1-1')));
        await tester.pumpAndSettle();

        expect(recordedPatches.length, 2);
        expect(recordedPatches.last['action'], 'SWAP_PLACES');
        expect(recordedPatches.last['placeIds'], ['p2', 'p1']);
        expect(recordedPatches.last['expectedVersion'], 3);

        // 3. Unassign a non-checked-in guest (p2) via 'Gỡ ghế' -> MOVE_PLACES without tableId
        await tester.tap(find.byKey(const Key('studio-seat-t1-2')));
        await tester.pump();
        expect(find.text('Gỡ ghế'), findsOneWidget);
        await tester.tap(find.text('Gỡ ghế'));
        await tester.pumpAndSettle();

        expect(recordedPatches.length, 3);
        expect(recordedPatches.last['action'], 'MOVE_PLACES');
        expect(recordedPatches.last.containsKey('tableId'), isFalse);
        expect(recordedPatches.last['placeIds'], ['p2']);

        // 4. Boundary/guard: checked-in guest (p1) hides 'Gỡ ghế' and cannot be replaced by unseated guest (p3)
        await tester.tap(find.byKey(const Key('studio-seat-t1-1')));
        await tester.pump();
        expect(find.text('Gỡ ghế'), findsNothing);
        await tester.tap(find.text('Bỏ chọn'));
        await tester.pump();

        await tester.tap(find.text('Phạm Minh Châu'));
        await tester.pump();
        await tester.tap(find.byKey(const Key('studio-seat-t1-1')));
        await tester.pumpAndSettle();

        expect(recordedPatches.length, 3); // No extra PATCH sent
        expect(
          find.textContaining('đã check-in — hãy chọn ghế trống'),
          findsOneWidget,
        );
      },
    );
  });
}
