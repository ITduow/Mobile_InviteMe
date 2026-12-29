import 'package:equatable/equatable.dart';

/// Matches InviteMe.Domain.Weddings.WeddingPermission 1:1.
abstract final class WeddingPermissions {
  static const String weddingView = 'WEDDING_VIEW';
  static const String weddingEdit = 'WEDDING_EDIT';
  static const String guestView = 'GUEST_VIEW';
  static const String guestEdit = 'GUEST_EDIT';
  static const String invitationSend = 'INVITATION_SEND';
  static const String rsvpView = 'RSVP_VIEW';
  static const String seatingView = 'SEATING_VIEW';
  static const String seatingEdit = 'SEATING_EDIT';
  static const String checkinManage = 'CHECKIN_MANAGE';
  static const String giftView = 'GIFT_VIEW';
  static const String giftEdit = 'GIFT_EDIT';
  static const String analyticsView = 'ANALYTICS_VIEW';
  static const String giftRecord = 'GIFT_RECORD';
  static const String walkInManage = 'WALK_IN_MANAGE';
}

enum OpsTab {
  checkin,
  walkin,
  seating,
  gifts,
  control,
}

final class WeddingPermissionScope extends Equatable {
  const WeddingPermissionScope({
    required this.permission,
    required this.weddingWide,
    required this.groupIds,
  });

  factory WeddingPermissionScope.fromJson(Map<String, dynamic> json) {
    final rawGroups =
        json['groups'] is List ? json['groups'] as List : const <dynamic>[];
    return WeddingPermissionScope(
      permission: (json['permission'] ?? '').toString(),
      weddingWide: json['weddingWide'] == true,
      groupIds: rawGroups
          .whereType<Map<String, dynamic>>()
          .map((g) => (g['id'] ?? g['group'] ?? '').toString())
          .where((id) => id.isNotEmpty)
          .toList(),
    );
  }

  final String permission;
  final bool weddingWide;
  final List<String> groupIds;

  @override
  List<Object?> get props => [permission, weddingWide, groupIds];
}

final class WeddingAccess extends Equatable {
  const WeddingAccess({
    required this.weddingId,
    required this.isOwner,
    required this.permissions,
    required this.scopes,
    required this.receptionIds,
  });

  factory WeddingAccess.fromJson(Map<String, dynamic> json) {
    final rawPerms = json['permissions'] is List
        ? json['permissions'] as List
        : const <dynamic>[];
    final rawScopes =
        json['scopes'] is List ? json['scopes'] as List : const <dynamic>[];
    final rawReceptions = json['receptionIds'] is List
        ? json['receptionIds'] as List
        : const <dynamic>[];
    return WeddingAccess(
      weddingId: (json['weddingId'] ?? '').toString(),
      isOwner: json['isOwner'] == true,
      permissions: rawPerms.map((e) => e.toString()).toSet(),
      scopes: rawScopes
          .whereType<Map<String, dynamic>>()
          .map(WeddingPermissionScope.fromJson)
          .toList(),
      receptionIds: rawReceptions.map((e) => e.toString()).toList(),
    );
  }

  final String weddingId;
  final bool isOwner;
  final Set<String> permissions;
  final List<WeddingPermissionScope> scopes;
  final List<String> receptionIds;

  bool can(String permission) => isOwner || permissions.contains(permission);

  bool isWeddingWide(String permission) {
    if (isOwner) return true;
    if (!permissions.contains(permission)) return false;
    final match = scopes.where((s) => s.permission == permission).firstOrNull;
    return match?.weddingWide ?? false;
  }

  /// Couple (isOwner) sees the full unified operations suite just like a full-access co-host + owner controls.
  /// Co-hosts automatically see only the tabs matching their granted WeddingPermissions.
  List<OpsTab> allowedTabs() {
    final tabs = <OpsTab>[];
    if (can(WeddingPermissions.checkinManage)) {
      tabs.add(OpsTab.checkin);
      tabs.add(OpsTab.walkin);
    }
    if (can(WeddingPermissions.seatingView)) {
      tabs.add(OpsTab.seating);
    }
    if (can(WeddingPermissions.giftRecord) ||
        can(WeddingPermissions.giftView) ||
        can(WeddingPermissions.giftEdit)) {
      tabs.add(OpsTab.gifts);
    }
    tabs.add(OpsTab.control);
    return tabs;
  }

  /// Consolidated 3-tab bottom navigation matching the unified Check-in Hub UX:
  /// - `OpsTab.checkin`: Unified "Đón khách" hub (Groups / Tables & Map / All Guests)
  /// - `OpsTab.gifts`: Gift desk & reconciliation (if permitted)
  /// - `OpsTab.control`: Control center, RSVP approval, notifications & settings
  List<OpsTab> shellNavTabs() {
    final tabs = <OpsTab>[];
    if (can(WeddingPermissions.checkinManage) ||
        can(WeddingPermissions.seatingView)) {
      tabs.add(OpsTab.checkin);
    }
    if (can(WeddingPermissions.giftRecord) ||
        can(WeddingPermissions.giftView) ||
        can(WeddingPermissions.giftEdit)) {
      tabs.add(OpsTab.gifts);
    }
    tabs.add(OpsTab.control);
    return tabs;
  }

  /// Co-hosts with only GIFT_RECORD can record envelopes/gifts at the desk
  /// without ever viewing total wedding gift amounts.
  bool get canViewGiftTotals =>
      isOwner || can(WeddingPermissions.giftView) || can(WeddingPermissions.giftEdit);

  @override
  List<Object?> get props =>
      [weddingId, isOwner, permissions, scopes, receptionIds];
}

final class WeddingSummary extends Equatable {
  const WeddingSummary({
    required this.id,
    required this.title,
    this.slug,
    this.mainEventAt,
    this.venueName,
    this.coverImageUrl,
    this.version = 1,
    this.isOwner = false,
  });

  factory WeddingSummary.fromJson(Map<String, dynamic> json) {
    final rawCover = (json['coverImageUrl'] ?? json['heroImageUrl']) as String?;
    return WeddingSummary(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Đám cưới').toString(),
      slug: json['slug'] as String?,
      mainEventAt: (json['mainEventAt'] ?? json['weddingDate']) as String?,
      venueName: json['venueName'] as String?,
      coverImageUrl:
          rawCover != null && rawCover.trim().isNotEmpty ? rawCover.trim() : null,
      version: (json['version'] as num?)?.toInt() ?? 1,
      isOwner: json['isOwner'] == true || json['role'] == 'OWNER',
    );
  }

  final String id;
  final String title;
  final String? slug;
  final String? mainEventAt;
  final String? venueName;
  final String? coverImageUrl;
  final int version;
  final bool isOwner;

  @override
  List<Object?> get props => [
        id,
        title,
        slug,
        mainEventAt,
        venueName,
        coverImageUrl,
        version,
        isOwner,
      ];
}

final class ReceptionSummary extends Equatable {
  const ReceptionSummary({
    required this.id,
    required this.name,
    required this.status,
    this.venueName,
    this.startsAt,
    this.receptionStartedAt,
    this.finalizedAt,
  });

  factory ReceptionSummary.fromJson(Map<String, dynamic> json) {
    return ReceptionSummary(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Buổi tiệc').toString(),
      status: (json['status'] ?? 'ACTIVE').toString(),
      venueName: json['venueName'] as String?,
      startsAt: json['startsAt'] as String?,
      receptionStartedAt: json['receptionStartedAt'] as String?,
      finalizedAt: json['finalizedAt'] as String?,
    );
  }

  final String id;
  final String name;
  final String status;
  final String? venueName;
  final String? startsAt;
  final String? receptionStartedAt;
  final String? finalizedAt;

  bool get isReceiving => status == 'ACTIVE' && receptionStartedAt != null;
  bool get isFinalized => status == 'FINALIZED' || finalizedAt != null;

  @override
  List<Object?> get props => [
        id,
        name,
        status,
        venueName,
        startsAt,
        receptionStartedAt,
        finalizedAt,
      ];
}
