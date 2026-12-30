import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invite_me/core/theme/app_theme.dart';
import 'package:invite_me/features/guest/domain/entities/guest_models.dart';
import 'package:invite_me/features/ops/domain/ops_models.dart';
import 'package:invite_me/features/ops/presentation/providers/ops_providers.dart';
import 'package:invite_me/features/ops/presentation/widgets/checkin_hub/fast_gate_result_sheet.dart';
import 'package:invite_me/features/ops/presentation/widgets/checkin_hub/ops_seating_comparison_sheet.dart';

void main() {
  group('Seating Baseline & Comparison Models', () {
    test('parses baseline meta, comparison DTO, and table move detection', () {
      final plan = OpsSeatingPlan.fromJson({
        'version': 5,
        'tables': <dynamic>[],
        'guests': <dynamic>[],
        'places': <dynamic>[],
        'assignments': <dynamic>[],
        'baseline': {
          'capturedAt': '2026-12-30T10:00:00Z',
          'trigger': 'AUTO_ON_RECEPTION_START',
          'sourcePlanVersion': 3,
        },
      });
      expect(plan.hasBaseline, isTrue);
      expect(plan.baseline?.sourcePlanVersion, 3);

      final lookupMoved = OpsLookupPlace.fromJson({
        'placeId': 'p-1',
        'position': 1,
        'personName': 'Nguyễn Văn An',
        'table': 'T05',
        'seatNumber': 2,
        'plannedTable': 'T02',
        'plannedSeatNumber': 4,
        'status': 'USED',
        'checkedIn': true,
      });
      expect(lookupMoved.movedFromPlannedTable, isTrue);

      final guestSeatMoved = GuestMapSeatAssignment.fromJson({
        'position': 1,
        'personName': 'Trần Thị Bình',
        'status': 'USED',
        'tableId': 't-5',
        'tableName': 'G05',
        'seatNumber': 1,
        'plannedTableName': 'G02',
        'plannedSeatNumber': 3,
      });
      expect(guestSeatMoved.movedFromPlannedTable, isTrue);
    });
  });

  group('OpsSeatingComparisonSheet & FastGateResultSheet', () {
    testWidgets(
      'renders comparison KPIs, filters moved guests, and avoids overflow on 360x640',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final comp = OpsSeatingComparison.fromJson({
          'weddingId': 'w-1',
          'baseline': {
            'capturedAt': '2026-12-30T10:00:00Z',
            'trigger': 'AUTO_ON_RECEPTION_START',
            'sourcePlanVersion': 2,
          },
          'summary': {
            'hasBaseline': true,
            'plannedSeatedCount': 10,
            'officialSeatedCount': 11,
            'actualCheckedInCount': 9,
            'stayedAtPlannedTableCount': 8,
            'adherenceRate': 80.0,
            'movedTableCount': 2,
            'newlySeatedCount': 1,
            'removedOrReleasedCount': 0,
            'noShowCount': 1,
            'plannedActiveTables': 2,
            'officialActiveTables': 3,
            'openedReserveTables': 1,
            'mergedEmptyTables': 0,
          },
          'tables': const <dynamic>[],
          'guests': const [
            {
              'placeId': 'p-1',
              'displayName': 'Nguyễn Văn An',
              'invitationName': 'Anh An',
              'plannedTableName': 'T02',
              'plannedSeatNumber': 3,
              'officialTableName': 'T05',
              'officialSeatNumber': 1,
              'isCheckedIn': true,
              'isWalkIn': false,
              'changeKind': 'MOVED_TABLE',
            },
            {
              'placeId': 'p-2',
              'displayName': 'Lê Thị Hoa',
              'invitationName': 'Chị Hoa',
              'plannedTableName': 'T01',
              'plannedSeatNumber': 1,
              'officialTableName': 'T01',
              'officialSeatNumber': 1,
              'isCheckedIn': true,
              'isWalkIn': false,
              'changeKind': 'UNCHANGED',
            },
          ],
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              opsSeatingComparisonProvider(
                (weddingId: 'w-1', receptionId: 'r-1'),
              ).overrideWith((ref) async => comp),
              opsSeatingPlanProvider(
                (weddingId: 'w-1', receptionId: 'r-1'),
              ).overrideWith(
                (ref) async => const OpsSeatingPlan(
                  version: 2,
                  tables: <OpsSeatingTable>[],
                  totalAssigned: 0,
                  totalArrived: 0,
                  arrivedUnseatedCount: 0,
                ),
              ),
              opsSeatingBaselineProvider(
                (weddingId: 'w-1', receptionId: 'r-1'),
              ).overrideWith((ref) async => null),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const Scaffold(
                body: SingleChildScrollView(
                  child: OpsSeatingComparisonSheet(
                    weddingId: 'w-1',
                    receptionId: 'r-1',
                    canCaptureBaseline: true,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('80.0%'), findsOneWidget);
        expect(find.text('Nguyễn Văn An'), findsOneWidget);
        expect(find.textContaining('T02 · G3 → Chính thức T05 · G1'), findsOneWidget);
        // Unchanged guest hidden under default 'Có thay đổi' filter
        expect(find.text('Lê Thị Hoa'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'showFastGateResultSheet displays table change badge when guest moved from planned table',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    showFastGateResultSheet(
                      context: context,
                      lookup: const OpsSeatLookupResult(
                        guestId: 'g-1',
                        recipientName: 'Anh Nguyễn Văn An',
                        places: [
                          OpsLookupPlace(
                            placeId: 'p-1',
                            position: 1,
                            personName: 'Nguyễn Văn An',
                            tableName: 'T05',
                            seatNumber: 2,
                            plannedTable: 'T02',
                            plannedSeatNumber: 4,
                            rsvpStatus: 'ATTENDING',
                            checkedIn: false,
                            eligible: true,
                          ),
                        ],
                      ),
                      continuousMode: false,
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

        expect(find.byKey(const Key('fast-gate-table-moved-pill')), findsOneWidget);
        expect(find.textContaining('Đổi từ T02 → T05'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'OpsSeatingComparisonSheet visual map mode renders tables, switches lens, and inspects selected table on 360x640',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final comp = OpsSeatingComparison.fromJson({
          'weddingId': 'w-1',
          'baseline': {
            'capturedAt': '2026-12-30T10:00:00Z',
            'trigger': 'AUTO_ON_RECEPTION_START',
            'sourcePlanVersion': 2,
          },
          'summary': {
            'hasBaseline': true,
            'plannedSeatedCount': 10,
            'officialSeatedCount': 10,
            'actualCheckedInCount': 8,
            'stayedAtPlannedTableCount': 8,
            'adherenceRate': 80.0,
            'movedTableCount': 2,
            'newlySeatedCount': 0,
            'removedOrReleasedCount': 0,
            'noShowCount': 2,
            'plannedActiveTables': 2,
            'officialActiveTables': 2,
            'openedReserveTables': 0,
            'mergedEmptyTables': 0,
          },
          'tables': const <Map<String, dynamic>>[
            {
              'tableId': 't-2',
              'tableName': 'T02',
              'capacity': 10,
              'isReserve': false,
              'isExtraEmergency': false,
              'plannedCount': 6,
              'officialCount': 4,
              'checkedInCount': 4,
              'stayedCount': 4,
              'movedInCount': 0,
              'movedOutCount': 2,
              'newlyAddedCount': 0,
              'status': 'MODIFIED',
            },
            {
              'tableId': 't-5',
              'tableName': 'T05',
              'capacity': 10,
              'isReserve': true,
              'isExtraEmergency': false,
              'plannedCount': 0,
              'officialCount': 2,
              'checkedInCount': 2,
              'stayedCount': 0,
              'movedInCount': 2,
              'movedOutCount': 0,
              'newlyAddedCount': 0,
              'status': 'OPENED_RESERVE',
            },
          ],
          'guests': const <Map<String, dynamic>>[
            {
              'placeId': 'p-1',
              'displayName': 'Nguyễn Văn An',
              'invitationName': 'Anh An',
              'plannedTableId': 't-2',
              'plannedTableName': 'T02',
              'plannedSeatNumber': 3,
              'officialTableId': 't-5',
              'officialTableName': 'T05',
              'officialSeatNumber': 1,
              'isCheckedIn': true,
              'isWalkIn': false,
              'changeKind': 'MOVED_TABLE',
            },
          ],
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              opsSeatingComparisonProvider(
                (weddingId: 'w-1', receptionId: 'r-1'),
              ).overrideWith((ref) async => comp),
              opsSeatingPlanProvider(
                (weddingId: 'w-1', receptionId: 'r-1'),
              ).overrideWith(
                (ref) async => const OpsSeatingPlan(
                  version: 3,
                  tables: <OpsSeatingTable>[],
                  totalAssigned: 6,
                  totalArrived: 6,
                  arrivedUnseatedCount: 0,
                ),
              ),
              opsSeatingBaselineProvider(
                (weddingId: 'w-1', receptionId: 'r-1'),
              ).overrideWith((ref) async => null),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const Scaffold(
                body: SingleChildScrollView(
                  child: OpsSeatingComparisonSheet(
                    weddingId: 'w-1',
                    receptionId: 'r-1',
                    canCaptureBaseline: false,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Map view opens by default when tables exist
        expect(find.byKey(const Key('mobile-comp-table-t-5')), findsOneWidget);
        expect(find.byKey(const Key('map-lens-diff')), findsOneWidget);
        expect(find.byKey(const Key('map-lens-baseline')), findsOneWidget);

        // Tap table T05 -> shows inline selected table diff card with moved-in guest
        await tester.ensureVisible(find.byKey(const Key('mobile-comp-table-t-5')));
        await tester.tap(find.byKey(const Key('mobile-comp-table-t-5')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('mobile-comp-selected-table-card')),
          findsOneWidget,
        );
        expect(find.text('Nguyễn Văn An'), findsOneWidget);
        expect(find.text('← T02'), findsOneWidget);

        // Switch to Baseline lens cleanly
        await tester.ensureVisible(find.byKey(const Key('map-lens-baseline')));
        await tester.tap(find.byKey(const Key('map-lens-baseline')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
