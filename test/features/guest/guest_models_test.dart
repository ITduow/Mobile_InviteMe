import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invite_me/core/theme/app_theme.dart';
import 'package:invite_me/features/guest/domain/entities/guest_models.dart';
import 'package:invite_me/features/guest/presentation/widgets/guest_floor_map_canvas.dart';

void main() {
  group('GuestInvitationTokenParser', () {
    test('extracts token from standard /invite/:token URL', () {
      expect(
        GuestInvitationTokenParser.extractToken(
          'https://inviteme.vn/invite/tok_abc123?utm_source=zalo',
        ),
        'tok_abc123',
      );
    });

    test('extracts token from /i/:token short URL', () {
      expect(
        GuestInvitationTokenParser.extractToken(
          'https://inviteme.vn/i/shortToken99',
        ),
        'shortToken99',
      );
    });

    test('extracts token from query parameter ?token=...', () {
      expect(
        GuestInvitationTokenParser.extractToken(
          'https://inviteme.vn/guest?token=query_tok_42',
        ),
        'query_tok_42',
      );
    });

    test('accepts raw token string and rejects empty/whitespace', () {
      expect(
        GuestInvitationTokenParser.extractToken('  raw_token_xyz  '),
        'raw_token_xyz',
      );
      expect(GuestInvitationTokenParser.extractToken('   '), isNull);
    });
  });

  group('computeGuestFloorScene (1:1 Host Canvas parity)', () {
    test('splits JOINT reception tables into Bride and Groom zones with aisle',
        () {
      const reception = GuestMapReception(
        receptionId: 'rec-1',
        receptionName: 'Lễ Thành Hôn',
        receptionMode: 'JOINT',
        seats: [
          GuestMapSeatAssignment(
            position: 1,
            personName: 'Nguyễn Văn A',
            status: 'CONFIRMED',
            tableId: 't-bride',
            tableName: 'G01',
            seatNumber: 1,
          ),
        ],
        tables: [
          GuestMapTable(
            id: 't-bride',
            name: 'G01',
            capacity: 10,
            side: 'BRIDE',
            row: 1,
            column: 1,
            shape: 'round',
            isMyTable: true,
            mySeatNumbers: [1],
          ),
          GuestMapTable(
            id: 't-groom',
            name: 'T01',
            capacity: 10,
            side: 'GROOM',
            row: 1,
            column: 1,
            shape: 'round',
          ),
        ],
      );

      final scene = computeGuestFloorScene(reception);
      final bride = scene.tables.firstWhere((t) => t.table.id == 't-bride');
      final groom = scene.tables.firstWhere((t) => t.table.id == 't-groom');

      expect(scene.aisle, isNotNull);
      final aisleCenterX = scene.aisle!.x + scene.aisle!.width / 2;
      expect(bride.cx, lessThan(aisleCenterX));
      expect(groom.cx, greaterThan(aisleCenterX));
    });

    test('respects explicit x/y coordinates when host positioned tables', () {
      const reception = GuestMapReception(
        receptionId: 'rec-2',
        receptionName: 'Tiệc VIP',
        receptionMode: 'BRIDE',
        seats: [],
        tables: [
          GuestMapTable(
            id: 't1',
            name: 'VIP 1',
            capacity: 8,
            shape: 'fourSided',
            x: 240,
            y: 320,
            isMyTable: true,
            mySeatNumbers: [2],
          ),
        ],
      );

      final scene = computeGuestFloorScene(reception);
      // Cell center = top-left (x, y) + tableSize / 2 (234 / 2 = 117)
      expect(scene.tables.single.cx, 240 + 117);
      expect(scene.tables.single.cy, 320 + 117);

      final seats = seatPositionsForShape('fourSided', 8);
      expect(seats.length, 8);
    });

    test('centers stage over aisle and prevents overlap with zone headers', () {
      const reception = GuestMapReception(
        receptionId: 'rec-3',
        receptionName: 'Tiệc nhà gái',
        receptionMode: 'JOINT',
        brideTablesPerRow: 2,
        groomTablesPerRow: 1,
        seats: [],
        tables: [
          GuestMapTable(
            id: 'g1',
            name: 'G01',
            capacity: 10,
            side: 'BRIDE',
            row: 1,
            column: 1,
          ),
          GuestMapTable(
            id: 'g2',
            name: 'G02',
            capacity: 10,
            side: 'BRIDE',
            row: 1,
            column: 2,
          ),
          GuestMapTable(
            id: 't1',
            name: 'T01',
            capacity: 10,
            side: 'GROOM',
            row: 1,
            column: 1,
          ),
        ],
      );

      final scene = computeGuestFloorScene(reception);
      expect(scene.aisle, isNotNull);
      final aisleCenterX = scene.aisle!.x + scene.aisle!.width / 2;
      final stageCenterX = scene.stage.x + scene.stage.width / 2;
      expect(stageCenterX, closeTo(aisleCenterX, 0.5));

      final minZoneTop = scene.zones.map((z) => z.y).reduce((a, b) => a < b ? a : b);
      expect(scene.stage.y + scene.stage.height, lessThanOrEqualTo(minZoneTop - 16));
    });

    test(
      'parses layout.objects & embedded stage from BE JSON without duplicating stage or aisle',
      () {
        final rec = GuestMapReception.fromJson({
          'receptionId': 'rec-obj',
          'receptionName': 'Lễ Thành Hôn',
          'seats': const <dynamic>[],
          'tables': [
            {
              'id': 'b1',
              'name': 'G01',
              'capacity': 10,
              'side': 'BRIDE',
              'row': 1,
              'column': 1,
              'shape': 'round',
              'isMyTable': true,
              'mySeatNumbers': [3],
            },
            {
              'id': 'g1',
              'name': 'T01',
              'capacity': 10,
              'side': 'GROOM',
              'row': 1,
              'column': 1,
              'shape': 'twoSided',
            },
          ],
          'layout': {
            'splitZones': true,
            'brideTablesPerRow': 2,
            'groomTablesPerRow': 2,
            'stage': null,
            'zones': const <String, dynamic>{},
            'objects': [
              {'id': 'obj-stage', 'type': 'stage', 'x': 310, 'y': 30, 'width': 260, 'height': 120},
              {'id': 'obj-aisle', 'type': 'aisle', 'x': 550, 'y': 200},
              {'id': 'obj-door', 'type': 'entrance', 'x': 400, 'y': 760},
              {'id': 'obj-gift', 'type': 'giftTable', 'x': 120, 'y': 760},
            ],
            'receptionMode': 'JOINT',
          },
        });

        final scene = computeGuestFloorScene(rec);
        // Embedded stage object promoted to scene.stage and removed from scene.objects
        expect(scene.stage.x, 310);
        expect(scene.stage.y, 30);
        expect(scene.stage.width, 260);
        expect(scene.stage.height, 120);
        expect(scene.objects.map((o) => o.type), ['aisle', 'entrance', 'giftTable']);
        // Explicit aisle object suppresses duplicate auto-derived central aisle
        expect(scene.aisle, isNull);
        // Default dimensions match Web guest-seating-map.ts
        final door = scene.objects.firstWhere((o) => o.type == 'entrance');
        expect(door.width, 164);
        expect(door.height, 56);
      },
    );

    test(
      'preserves exact host custom stage position and avoids overlapping zones when tables are mixed',
      () {
        final rec = GuestMapReception.fromJson({
          'receptionId': 'rec-custom',
          'receptionName': 'Sảnh tự do',
          'seats': const <dynamic>[],
          'tables': [
            {
              'id': 'b1',
              'name': 'G01',
              'capacity': 10,
              'side': 'BRIDE',
              'x': 400,
              'y': 220,
              'shape': 'round',
            },
            {
              'id': 'g1',
              'name': 'T01',
              'capacity': 10,
              'side': 'GROOM',
              'x': 200,
              'y': 220,
              'shape': 'round',
            },
          ],
          'layout': {
            'splitZones': false,
            'brideTablesPerRow': 2,
            'groomTablesPerRow': 2,
            'stage': {'x': 250, 'y': 680, 'width': 280, 'height': 110},
            'zones': const <String, dynamic>{},
            'objects': const <dynamic>[],
            'receptionMode': 'JOINT',
          },
        });

        final scene = computeGuestFloorScene(rec);
        // Custom stage at bottom of hall is NEVER teleported upward
        expect(scene.stage.x, 250);
        expect(scene.stage.y, 680);
        // Groom placed to the left of Bride -> zones are NOT separated, so no overlapping fake boxes
        expect(scene.zones, isEmpty);
        expect(scene.aisle, isNull);

        // Equatable detects stage/object layout edits so didUpdateWidget always refreshes
        final updated = GuestMapReception.fromJson({
          'receptionId': 'rec-custom',
          'receptionName': 'Sảnh tự do',
          'seats': const <dynamic>[],
          'tables': [
            {
              'id': 'b1',
              'name': 'G01',
              'capacity': 10,
              'side': 'BRIDE',
              'x': 400,
              'y': 220,
              'shape': 'round',
            },
            {
              'id': 'g1',
              'name': 'T01',
              'capacity': 10,
              'side': 'GROOM',
              'x': 200,
              'y': 220,
              'shape': 'round',
            },
          ],
          'layout': {
            'splitZones': false,
            'brideTablesPerRow': 2,
            'groomTablesPerRow': 2,
            'stage': {'x': 300, 'y': 40, 'width': 280, 'height': 110},
            'zones': const <String, dynamic>{},
            'objects': const <dynamic>[],
            'receptionMode': 'JOINT',
          },
        });
        expect(rec == updated, isFalse);
      },
    );

    testWidgets(
      'GuestFloorMapCanvas displays wayfinding hint, focus button, refresh action, and multi-member strip',
      (tester) async {
        var refreshed = false;
        const reception = GuestMapReception(
          receptionId: 'rec-ui',
          receptionName: 'Lễ Thành Hôn',
          receptionMode: 'JOINT',
          seats: [
            GuestMapSeatAssignment(
              position: 1,
              personName: 'Nguyễn Văn An',
              status: 'USED',
              tableId: 't1',
              tableName: 'G01',
              seatNumber: 1,
            ),
            GuestMapSeatAssignment(
              position: 2,
              personName: 'Trần Thị Bình',
              status: 'USED',
              tableId: 't1',
              tableName: 'G01',
              seatNumber: 2,
            ),
          ],
          tables: [
            GuestMapTable(
              id: 't1',
              name: 'G01',
              capacity: 10,
              side: 'BRIDE',
              row: 1,
              column: 1,
              shape: 'round',
              isMyTable: true,
              mySeatNumbers: [1, 2],
            ),
          ],
          objects: [
            GuestMapObject(
              id: 'door-1',
              type: 'entrance',
              x: 120,
              y: 520,
              width: 164,
              height: 56,
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: GuestFloorMapCanvas(
                reception: reception,
                onRefresh: () => refreshed = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining('G01 · Khu Nhà gái · Hàng 1 tính từ sân khấu'),
          findsOneWidget,
        );
        expect(find.text('Nguyễn Văn An'), findsOneWidget);
        expect(find.text('Trần Thị Bình'), findsOneWidget);
        expect(find.byTooltip('Về bàn của tôi'), findsOneWidget);

        await tester.tap(find.byTooltip('Làm mới sơ đồ'));
        await tester.pump();
        expect(refreshed, isTrue);
      },
    );
  });
}
