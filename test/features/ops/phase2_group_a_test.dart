import 'package:flutter_test/flutter_test.dart';
import 'package:invite_me/core/error/app_failure.dart';
import 'package:invite_me/core/offline/offline_queue_service.dart';
import 'package:invite_me/features/guest/domain/entities/guest_models.dart';
import 'package:invite_me/features/ops/domain/ops_models.dart';
import 'package:invite_me/features/ops/presentation/widgets/ops_floor_map_canvas.dart';

void main() {
  group('A1: computeOpsFloorScene (Host Live Floor Map)', () {
    test('separates Bride and Groom tables across center aisle and preserves x/y',
        () {
      const plan = OpsSeatingPlan(
        version: 3,
        totalAssigned: 18,
        totalArrived: 15,
        arrivedUnseatedCount: 0,
        tables: [
          OpsSeatingTable(
            id: 't-bride',
            name: 'G01',
            capacity: 10,
            side: 'BRIDE',
            row: 1,
            column: 1,
            isReserve: false,
            isOpen: false,
            isExtraEmergency: false,
            assignedCount: 10,
            arrivedCount: 9,
            guests: [],
          ),
          OpsSeatingTable(
            id: 't-groom',
            name: 'T01',
            capacity: 10,
            side: 'GROOM',
            row: 1,
            column: 1,
            isReserve: false,
            isOpen: false,
            isExtraEmergency: false,
            assignedCount: 8,
            arrivedCount: 6,
            guests: [],
          ),
          OpsSeatingTable(
            id: 't-custom',
            name: 'VIP',
            capacity: 8,
            x: 500,
            y: 400,
            isReserve: true,
            isOpen: true,
            isExtraEmergency: false,
            assignedCount: 0,
            arrivedCount: 0,
            guests: [],
          ),
        ],
      );

      final scene = computeOpsFloorScene(plan);
      final bride = scene.tables.firstWhere((t) => t.table.id == 't-bride');
      final groom = scene.tables.firstWhere((t) => t.table.id == 't-groom');
      final custom = scene.tables.firstWhere((t) => t.table.id == 't-custom');

      expect(scene.hasBothSides, isTrue);
      expect(bride.cx, lessThan(scene.aisleCenterX));
      expect(groom.cx, greaterThan(scene.aisleCenterX));
      expect(custom.cx, 500 + 117);
      expect(custom.cy, 400 + 117);
    });
  });

  group('A2: OpsDeliverySummary & OpsDeliveryGuestItem', () {
    test('parses printed hand-delivery summary and guest flags', () {
      final summary = OpsDeliverySummary.fromJson({
        'totalInvitations': 100,
        'onlineTotalCount': 60,
        'printedExportedCount': 40,
        'handDeliveredCount': 25,
        'notSentAnyCount': 15,
      });
      expect(summary.handDeliveredCount, 25);
      expect(summary.totalInvitations, 100);

      final guest = OpsDeliveryGuestItem.fromJson({
        'id': 'g-1',
        'recipientName': 'Trần Nhất Chính',
        'phone': '0856022358',
        'handDelivered': true,
        'deliveryPreference': 'PRINTED',
      });
      expect(guest.handDelivered, isTrue);
      expect(guest.recipientName, 'Trần Nhất Chính');
    });
  });

  group('A3: GuestAnnouncementSlugParser & PublicAnnouncementDetail', () {
    test('detects announcement URLs and ignores normal invite links', () {
      expect(
        GuestAnnouncementSlugParser.extractSlug(
          'https://inviteme.vn/bao-hy/khoi-va-my',
        ),
        'khoi-va-my',
      );
      expect(
        GuestAnnouncementSlugParser.extractSlug(
          'https://inviteme.vn/announcements/duong-wedding',
        ),
        'duong-wedding',
      );
      expect(
        GuestAnnouncementSlugParser.extractSlug(
          'https://inviteme.vn/invite/abc123token',
        ),
        isNull,
      );
    });

    test('parses PublicAnnouncementDetail JSON cleanly', () {
      final detail = PublicAnnouncementDetail.fromJson('khoi-my', {
        'slug': 'khoi-my',
        'weddingTitle': 'Đám cưới Khôi & My',
        'content': {
          'headline': 'Trân trọng báo tin vui',
          'coupleNames': 'Khôi & My',
          'message': 'Chúng tôi chính thức về chung một nhà.',
          'ceremonyDateText': '03/01/2027',
          'allowWishes': true,
        },
      });
      expect(detail.coupleNames, 'Khôi & My');
      expect(detail.allowWishes, isTrue);
    });
  });

  group('A4: OfflineQueueNotifier (Idempotent offline replay)', () {
    test('enqueues idempotently, removes synced items, and retains failed items',
        () async {
      final notifier = OfflineQueueNotifier(const OfflineQueueService(null));

      final op1 = OfflineOperation(
        id: 'walkin_1',
        type: OfflineOpType.walkIn,
        weddingId: 'w-1',
        label: 'Vãng lai A',
        payload: const {'guestName': 'A', 'peopleCount': 2},
        createdAt: DateTime(2026, 12, 28),
      );
      final op2 = OfflineOperation(
        id: 'gift_2',
        type: OfflineOpType.giftDesk,
        weddingId: 'w-1',
        label: 'Quà B',
        payload: const {'giverName': 'B', 'method': 'CASH', 'amountVnd': 1000000},
        createdAt: DateTime(2026, 12, 28),
      );

      await notifier.enqueue(op1);
      await notifier.enqueue(op1); // duplicate idempotency ID ignored
      await notifier.enqueue(op2);
      expect(notifier.state.length, 2);

      final result = await notifier.syncAll((op) async {
        if (op.id == 'gift_2') {
          throw const NetworkFailure('Mất mạng');
        }
      }, weddingId: 'w-1');

      expect(result.synced, 1);
      expect(result.failed, 1);
      expect(notifier.state.length, 1);
      expect(notifier.state.single.id, 'gift_2');
      expect(notifier.state.single.lastError, 'Mất mạng');
    });
  });

  group('A5: OpsNotificationItem actionability', () {
    test('flags PENDING ACTION_REQUIRED items and clears SUPERSEDED items', () {
      final pending = OpsNotificationItem.fromJson({
        'id': 'n1',
        'type': 'RSVP_CHANGE_REQUESTED',
        'category': 'ACTION_REQUIRED',
        'businessStatus': 'PENDING',
        'data': {'guestName': 'Nguyễn Văn A'},
        'createdAt': '2026-12-28T10:00:00Z',
      });
      final superseded = OpsNotificationItem.fromJson({
        'id': 'n2',
        'type': 'RSVP_CHANGE_REQUESTED',
        'category': 'ACTION_REQUIRED',
        'businessStatus': 'SUPERSEDED',
        'readAt': '2026-12-28T10:05:00Z',
        'data': {'guestName': 'Nguyễn Văn A'},
        'createdAt': '2026-12-28T09:50:00Z',
      });

      expect(pending.isActionRequired, isTrue);
      expect(pending.isRead, isFalse);
      expect(superseded.isActionRequired, isFalse);
      expect(superseded.isRead, isTrue);
    });
  });
}
