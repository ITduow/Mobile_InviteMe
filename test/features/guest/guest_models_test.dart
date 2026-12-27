import 'package:flutter_test/flutter_test.dart';
import 'package:invite_me/features/guest/domain/entities/guest_models.dart';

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
  });
}
