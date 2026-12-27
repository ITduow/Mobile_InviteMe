import 'package:flutter_test/flutter_test.dart';
import 'package:invite_me/features/weddings/domain/wedding_models.dart';

void main() {
  group('WeddingAccess (Unified Co-host & Couple RBAC)', () {
    test('Couple (isOwner) gets all 5 operational tabs and gift totals', () {
      const access = WeddingAccess(
        weddingId: 'w-1',
        isOwner: true,
        permissions: {},
        scopes: [],
        receptionIds: ['r-1'],
      );

      expect(
        access.allowedTabs(),
        [
          OpsTab.checkin,
          OpsTab.walkin,
          OpsTab.seating,
          OpsTab.gifts,
          OpsTab.control,
        ],
      );
      expect(access.canViewGiftTotals, isTrue);
      expect(access.isWeddingWide(WeddingPermissions.seatingEdit), isTrue);
    });

    test('Check-in Co-host only sees Check-in, Walk-in and Control tabs', () {
      const access = WeddingAccess(
        weddingId: 'w-1',
        isOwner: false,
        permissions: {WeddingPermissions.checkinManage},
        scopes: [
          WeddingPermissionScope(
            permission: WeddingPermissions.checkinManage,
            weddingWide: true,
            groupIds: [],
          ),
        ],
        receptionIds: ['r-1'],
      );

      expect(
        access.allowedTabs(),
        [OpsTab.checkin, OpsTab.walkin, OpsTab.control],
      );
      expect(access.can(WeddingPermissions.seatingView), isFalse);
      expect(access.canViewGiftTotals, isFalse);
    });

    test('GIFT_RECORD-only Co-host can access Gifts desk but NOT totals', () {
      const access = WeddingAccess(
        weddingId: 'w-1',
        isOwner: false,
        permissions: {WeddingPermissions.giftRecord},
        scopes: [
          WeddingPermissionScope(
            permission: WeddingPermissions.giftRecord,
            weddingWide: true,
            groupIds: [],
          ),
        ],
        receptionIds: ['r-1'],
      );

      expect(access.allowedTabs(), [OpsTab.gifts, OpsTab.control]);
      expect(access.can(WeddingPermissions.giftRecord), isTrue);
      expect(access.canViewGiftTotals, isFalse);
    });

    test('Group-scoped SEATING_EDIT is NOT wedding-wide', () {
      const access = WeddingAccess(
        weddingId: 'w-1',
        isOwner: false,
        permissions: {
          WeddingPermissions.seatingView,
          WeddingPermissions.seatingEdit,
        },
        scopes: [
          WeddingPermissionScope(
            permission: WeddingPermissions.seatingEdit,
            weddingWide: false,
            groupIds: ['group-friends'],
          ),
        ],
        receptionIds: ['r-1'],
      );

      expect(access.can(WeddingPermissions.seatingEdit), isTrue);
      expect(access.isWeddingWide(WeddingPermissions.seatingEdit), isFalse);
      expect(access.allowedTabs(), [OpsTab.seating, OpsTab.control]);
    });
  });
}
