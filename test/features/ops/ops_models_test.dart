import 'package:flutter_test/flutter_test.dart';
import 'package:invite_me/features/guest/domain/entities/guest_models.dart';
import 'package:invite_me/features/ops/domain/ops_models.dart';

void main() {
  group('OpsPostReceptionSummary (2-tier reserve reconciliation)', () {
    test('separates committed reserve tables from emergency overrides', () {
      final summary = OpsPostReceptionSummary.fromJson({
        'header': {'name': 'Lễ Thành Hôn', 'status': 'FINALIZED'},
        'overview': {
          'invitedPlaces': 150,
          'rsvpConfirmedPlaces': 135,
          'actualEnteredTotal': 142,
        },
        'seating': {
          'configuredTables': 18,
          'reserveTables': 3,
          'openReserveTables': 3,
          'extraEmergencyReserveTables': 1,
          'tables': [
            {
              'name': 'DP 03',
              'capacity': 10,
              'checkedIn': 8,
              'isExtraEmergency': true,
              'emergencyReserveReason': 'Phát sinh đoàn họ hàng',
            },
          ],
        },
      });

      expect(summary.committedReserveTables, 2);
      expect(summary.openCommittedReserveTables, 2);
      expect(summary.extraEmergencyReserveTables, 1);
      expect(summary.emergencyReasons.single, contains('Phát sinh đoàn họ hàng'));
    });
  });

  group('OpsRsvpChangeRequest & OpsGiftSummary parsing', () {
    test('extracts extra attendee names when present', () {
      final req = OpsRsvpChangeRequest.fromJson({
        'id': 'req-1',
        'guestId': 'g-1',
        'recipientName': 'Nguyễn Văn A',
        'reason': 'EXTRA_PEOPLE',
        'status': 'PENDING',
        'change': {'decision': 'ATTENDING', 'partySize': 3},
        'extraAttendees': [
          {'fullName': 'Trần Thị B', 'decision': 'ATTENDING'},
          {'fullName': 'Lê Văn C', 'decision': 'ATTENDING'},
        ],
        'requestedAt': '2026-12-27T10:00:00Z',
      });

      expect(req.extraNames, ['Trần Thị B', 'Lê Văn C']);
      expect(req.partySize, 3);
    });

    test('parses gift summary totals and pending counts', () {
      final summary = OpsGiftSummary.fromJson({
        'totalReceived': 15000000,
        'receivedCount': 12,
        'cashTotal': 10000000,
        'qrTotal': 3000000,
        'transferTotal': 2000000,
        'claimed': 2,
        'needsReview': 1,
        'envelopesToCount': 3,
      });

      expect(summary.totalReceived, 15000000);
      expect(summary.claimed, 2);
      expect(summary.needsReview, 1);
      expect(summary.envelopesToCount, 3);
    });
  });

  group('GuestGiftPageData & GuestStoryWish parsing', () {
    test('parses VietQR accounts, suggested amounts and wishes', () {
      final page = GuestGiftPageData.fromJson({
        'recipientName': 'Huỳnh Tấn Dương',
        'weddingTitle': 'Đám cưới A & B',
        'qrEnabled': true,
        'suggestedAmounts': [500000, 1000000],
        'qrCards': [
          {
            'account': {
              'id': 'acc-1',
              'bankName': 'Vietcombank',
              'accountNumber': '0123456789',
              'accountName': 'NGUYEN VAN A',
              'label': 'Nhà trai',
            },
            'qrImageUrl': 'https://img.vietqr.io/sample.png',
            'transferContent': 'MUNG CUOI DUONG',
          },
        ],
        'myGifts': [
          {
            'id': 'gift-1',
            'status': 'PENDING',
            'method': 'QR',
            'amount': 1000000,
          },
        ],
      });

      expect(page.accounts.single.accountNumber, '0123456789');
      expect(page.accounts.single.transferContent, 'MUNG CUOI DUONG');
      expect(page.myGifts.single.status, 'PENDING');

      final wish = GuestStoryWish.fromJson({
        'id': 'w-1',
        'name': 'Nguyễn Hữu Anh',
        'message': 'Chúc hai bạn hạnh phúc!',
        'createdAt': '2026-12-27T10:00:00Z',
        'likeCount': 5,
      });
      expect(wish.name, 'Nguyễn Hữu Anh');
      expect(wish.likeCount, 5);
    });
  });
}
