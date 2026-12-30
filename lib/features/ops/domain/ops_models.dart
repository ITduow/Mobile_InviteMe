import 'package:equatable/equatable.dart';

final class OpsSearchGuest extends Equatable {
  const OpsSearchGuest({
    required this.guestId,
    required this.recipientName,
    this.honorific,
    required this.expectedPeople,
    required this.checkedInCount,
    this.tableNames = const [],
  });

  factory OpsSearchGuest.fromJson(Map<String, dynamic> json) {
    final rawTables = json['tables'] ?? json['tableNames'];
    final tables = rawTables is List
        ? rawTables.map((e) => e.toString()).toList()
        : const <String>[];
    return OpsSearchGuest(
      guestId: (json['guestId'] ?? json['id'] ?? '').toString(),
      recipientName: (json['recipientName'] ?? '').toString(),
      honorific: json['honorific'] as String?,
      expectedPeople: (json['expectedPeople'] as num?)?.toInt() ?? 1,
      checkedInCount: (json['checkedInCount'] as num?)?.toInt() ?? 0,
      tableNames: tables,
    );
  }

  final String guestId;
  final String recipientName;
  final String? honorific;
  final int expectedPeople;
  final int checkedInCount;
  final List<String> tableNames;

  @override
  List<Object?> get props => [
        guestId,
        recipientName,
        expectedPeople,
        checkedInCount,
        tableNames,
      ];
}

final class OpsLookupPlace extends Equatable {
  const OpsLookupPlace({
    required this.placeId,
    required this.position,
    this.personName,
    this.tableName,
    this.seatNumber,
    this.plannedTable,
    this.plannedSeatNumber,
    required this.rsvpStatus,
    required this.checkedIn,
    required this.eligible,
  });

  factory OpsLookupPlace.fromJson(Map<String, dynamic> json) {
    return OpsLookupPlace(
      placeId: (json['placeId'] ?? json['id'] ?? '').toString(),
      position: (json['position'] as num?)?.toInt() ?? 1,
      personName: (json['personName'] ?? json['fullName']) as String?,
      tableName: (json['table'] ?? json['tableName']) as String?,
      seatNumber: (json['seatNumber'] as num?)?.toInt(),
      plannedTable: (json['plannedTable'] ?? json['plannedTableName']) as String?,
      plannedSeatNumber: (json['plannedSeatNumber'] as num?)?.toInt(),
      rsvpStatus: (json['rsvpStatus'] ?? json['status'] ?? 'PENDING').toString(),
      checkedIn: json['checkedIn'] == true || json['isCheckedIn'] == true,
      eligible: json['eligible'] != false &&
          (json['rsvpStatus'] ?? json['status']) != 'DECLINED',
    );
  }

  final String placeId;
  final int position;
  final String? personName;
  final String? tableName;
  final int? seatNumber;
  final String? plannedTable;
  final int? plannedSeatNumber;
  final String rsvpStatus;
  final bool checkedIn;
  final bool eligible;

  bool get movedFromPlannedTable =>
      plannedTable != null &&
      plannedTable!.trim().isNotEmpty &&
      tableName != null &&
      tableName!.trim().isNotEmpty &&
      plannedTable!.trim() != tableName!.trim();

  @override
  List<Object?> get props => [
        placeId,
        position,
        personName,
        tableName,
        seatNumber,
        plannedTable,
        plannedSeatNumber,
        rsvpStatus,
        checkedIn,
      ];
}

final class OpsSeatLookupResult extends Equatable {
  const OpsSeatLookupResult({
    required this.guestId,
    required this.recipientName,
    this.honorific,
    required this.places,
  });

  factory OpsSeatLookupResult.fromJson(Map<String, dynamic> json) {
    final rawPlaces =
        json['places'] is List ? json['places'] as List : const <dynamic>[];
    return OpsSeatLookupResult(
      guestId: (json['guestId'] ?? '').toString(),
      recipientName: (json['recipientName'] ?? '').toString(),
      honorific: json['honorific'] as String?,
      places: rawPlaces
          .whereType<Map<String, dynamic>>()
          .map(OpsLookupPlace.fromJson)
          .toList(),
    );
  }

  final String guestId;
  final String recipientName;
  final String? honorific;
  final List<OpsLookupPlace> places;

  @override
  List<Object?> get props => [guestId, recipientName, places];
}

final class OpsReserveTable extends Equatable {
  const OpsReserveTable({
    required this.id,
    required this.name,
    required this.capacity,
    required this.occupied,
    required this.isOpen,
    this.isExtraEmergency = false,
    this.emergencyReserveReason,
  });

  factory OpsReserveTable.fromJson(Map<String, dynamic> json) {
    return OpsReserveTable(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      capacity: (json['capacity'] as num?)?.toInt() ?? 10,
      occupied: (json['occupied'] as num?)?.toInt() ?? 0,
      isOpen: json['isOpen'] == true,
      isExtraEmergency: json['isExtraEmergency'] == true,
      emergencyReserveReason: json['emergencyReserveReason'] as String?,
    );
  }

  final String id;
  final String name;
  final int capacity;
  final int occupied;
  final bool isOpen;
  final bool isExtraEmergency;
  final String? emergencyReserveReason;

  @override
  List<Object?> get props => [
        id,
        name,
        capacity,
        occupied,
        isOpen,
        isExtraEmergency,
        emergencyReserveReason,
      ];
}

final class OpsArrivalItem extends Equatable {
  const OpsArrivalItem({
    required this.id,
    required this.guestName,
    required this.peopleCount,
    required this.status,
    required this.version,
    this.tableId,
    this.seatNumbers = const [],
  });

  factory OpsArrivalItem.fromJson(Map<String, dynamic> json) {
    final rawSeats = json['seatNumbers'];
    return OpsArrivalItem(
      id: (json['id'] ?? '').toString(),
      guestName: (json['guestName'] ?? '').toString(),
      peopleCount: (json['peopleCount'] as num?)?.toInt() ?? 1,
      status: (json['status'] ?? 'WAITING').toString(),
      version: (json['version'] as num?)?.toInt() ?? 0,
      tableId: json['tableId']?.toString(),
      seatNumbers: rawSeats is List
          ? rawSeats.map((e) => (e as num).toInt()).toList()
          : const <int>[],
    );
  }

  final String id;
  final String guestName;
  final int peopleCount;
  final String status;
  final int version;
  final String? tableId;
  final List<int> seatNumbers;

  @override
  List<Object?> get props => [id, guestName, peopleCount, status, version, tableId];
}

final class OpsArrivalMainTable extends Equatable {
  const OpsArrivalMainTable({
    required this.id,
    required this.name,
    required this.capacity,
    required this.occupied,
    required this.declinedOccupied,
  });

  factory OpsArrivalMainTable.fromJson(Map<String, dynamic> json) {
    return OpsArrivalMainTable(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      capacity: (json['capacity'] as num?)?.toInt() ?? 10,
      occupied: (json['occupied'] as num?)?.toInt() ?? 0,
      declinedOccupied: (json['declinedOccupied'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final String name;
  final int capacity;
  final int occupied;
  final int declinedOccupied;

  int get freeSeats => capacity - occupied;

  @override
  List<Object?> get props => [id, name, capacity, occupied, declinedOccupied];
}

final class OpsArrivalPage extends Equatable {
  const OpsArrivalPage({
    required this.items,
    required this.reserveTables,
    this.mainTables = const [],
    required this.isReceiving,
    required this.actualEntered,
    required this.waitingPeople,
    this.walkInRoom,
    this.declinedSeated = 0,
  });

  factory OpsArrivalPage.fromJson(Map<String, dynamic> json) {
    final rawItems =
        json['items'] is List ? json['items'] as List : const <dynamic>[];
    final rawReserves = json['reserveTables'] is List
        ? json['reserveTables'] as List
        : const <dynamic>[];
    final rawMains = json['mainTables'] is List
        ? json['mainTables'] as List
        : const <dynamic>[];
    final summary = json['summary'] is Map<String, dynamic>
        ? json['summary'] as Map<String, dynamic>
        : const <String, dynamic>{};

    return OpsArrivalPage(
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(OpsArrivalItem.fromJson)
          .toList(),
      reserveTables: rawReserves
          .whereType<Map<String, dynamic>>()
          .map(OpsReserveTable.fromJson)
          .toList(),
      mainTables: rawMains
          .whereType<Map<String, dynamic>>()
          .map(OpsArrivalMainTable.fromJson)
          .toList(),
      isReceiving: json['isReceiving'] == true,
      actualEntered: (summary['actualEntered'] as num?)?.toInt() ?? 0,
      waitingPeople: (summary['waitingPeople'] as num?)?.toInt() ?? 0,
      walkInRoom: (json['walkInRoom'] as num?)?.toInt(),
      declinedSeated: (json['declinedSeated'] as num?)?.toInt() ?? 0,
    );
  }

  final List<OpsArrivalItem> items;
  final List<OpsReserveTable> reserveTables;
  final List<OpsArrivalMainTable> mainTables;
  final bool isReceiving;
  final int actualEntered;
  final int waitingPeople;
  final int? walkInRoom;
  final int declinedSeated;

  bool get hasUnopenedReserve => reserveTables.any((t) => !t.isOpen);

  @override
  List<Object?> get props => [
        items,
        reserveTables,
        mainTables,
        isReceiving,
        actualEntered,
        waitingPeople,
        walkInRoom,
        declinedSeated,
      ];
}

final class OpsSeatingTable extends Equatable {
  const OpsSeatingTable({
    required this.id,
    required this.name,
    required this.capacity,
    this.side,
    this.groupLabel,
    this.row,
    this.column,
    this.shape = 'round',
    this.x,
    this.y,
    required this.isReserve,
    required this.isOpen,
    required this.isExtraEmergency,
    required this.assignedCount,
    required this.arrivedCount,
    required this.guests,
  });

  final String id;
  final String name;
  final int capacity;
  final String? side;
  final String? groupLabel;
  final int? row;
  final int? column;
  final String shape;
  final double? x;
  final double? y;
  final bool isReserve;
  final bool isOpen;
  final bool isExtraEmergency;
  final int assignedCount;
  final int arrivedCount;
  final List<OpsSeatedGuest> guests;

  int get freeSeats => (capacity - assignedCount).clamp(0, capacity);

  bool get isReady =>
      assignedCount > 0 && (arrivedCount / assignedCount) >= 0.8;

  String get displaySubtitle {
    if (isReserve) return isOpen ? 'Đã mở' : 'Đang đóng';
    if (groupLabel != null && groupLabel!.isNotEmpty) return groupLabel!;
    if (side == 'BRIDE') return 'Nhà gái';
    if (side == 'GROOM') return 'Nhà trai';
    return 'Bàn tiệc';
  }

  @override
  List<Object?> get props => [
        id,
        name,
        capacity,
        side,
        groupLabel,
        row,
        column,
        shape,
        x,
        y,
        isReserve,
        isOpen,
        isExtraEmergency,
        assignedCount,
        arrivedCount,
        guests,
      ];
}

final class OpsSeatedGuest extends Equatable {
  const OpsSeatedGuest({
    this.placeId,
    this.guestId,
    required this.seatNumber,
    required this.name,
    required this.checkedIn,
    required this.isWalkIn,
    this.isDeclined = false,
    this.note,
  });

  final String? placeId;
  final String? guestId;
  final int seatNumber;
  final String name;
  final bool checkedIn;
  final bool isWalkIn;
  final bool isDeclined;
  final String? note;

  @override
  List<Object?> get props => [
        placeId,
        guestId,
        seatNumber,
        name,
        checkedIn,
        isWalkIn,
        isDeclined,
        note,
      ];
}

final class OpsUnseatedArrived extends Equatable {
  const OpsUnseatedArrived({
    required this.placeId,
    required this.name,
  });

  final String placeId;
  final String name;

  @override
  List<Object?> get props => [placeId, name];
}

final class OpsGuestGroup extends Equatable {
  const OpsGuestGroup({
    required this.id,
    required this.recipientName,
    this.honorific,
    this.side,
    this.groupKind,
    this.note,
    this.phone,
    this.invitationToken,
    this.expectedPeople = 1,
  });

  factory OpsGuestGroup.fromJson(Map<String, dynamic> json) {
    return OpsGuestGroup(
      id: (json['id'] ?? '').toString(),
      recipientName: (json['recipientName'] ?? 'Khách mời').toString(),
      honorific: json['honorific'] as String?,
      side: json['side'] as String?,
      groupKind: json['group']?.toString(),
      note: json['note'] as String?,
      phone: json['phone'] as String?,
      invitationToken: json['invitationToken'] as String?,
      expectedPeople: (json['expectedPeople'] as num?)?.toInt() ?? 1,
    );
  }

  final String id;
  final String recipientName;
  final String? honorific;
  final String? side;
  final String? groupKind;
  final String? note;
  final String? phone;
  final String? invitationToken;
  final int expectedPeople;

  String get displayName =>
      honorific != null && honorific!.trim().isNotEmpty
          ? '${honorific!.trim()} $recipientName'
          : recipientName;

  @override
  List<Object?> get props => [id, recipientName, honorific, side, note];
}

final class OpsSeatingPlaceItem extends Equatable {
  const OpsSeatingPlaceItem({
    required this.placeId,
    required this.guestId,
    required this.groupName,
    required this.personName,
    required this.position,
    required this.rsvpStatus,
    required this.isCheckedIn,
    required this.isDeclined,
    this.tableId,
    this.seatNumber,
    this.note,
    this.isWalkIn = false,
    this.isCompanion = false,
  });

  final String placeId;
  final String guestId;
  final String groupName;
  final String personName;
  final int position;
  final String rsvpStatus; // ATTENDING, MAYBE, DECLINED, PENDING
  final bool isCheckedIn;
  final bool isDeclined;
  final String? tableId;
  final int? seatNumber;
  final String? note;
  final bool isWalkIn;
  final bool isCompanion;

  bool get isSeated => tableId != null && tableId!.isNotEmpty && seatNumber != null;
  bool get isExtra => isWalkIn || isCompanion;
  String get seatCode => seatNumber != null ? 'G$seatNumber' : '';

  @override
  List<Object?> get props => [
        placeId,
        guestId,
        groupName,
        personName,
        position,
        rsvpStatus,
        isCheckedIn,
        isDeclined,
        tableId,
        seatNumber,
        note,
        isWalkIn,
        isCompanion,
      ];
}

final class OpsGuestGroupSummary extends Equatable {
  const OpsGuestGroupSummary({
    required this.guestId,
    required this.groupName,
    required this.arrivedCount,
    required this.totalCount,
    required this.memberNames,
    this.isWalkInGroup = false,
  });

  final String guestId;
  final String groupName;
  final int arrivedCount;
  final int totalCount;
  final List<String> memberNames;
  final bool isWalkInGroup;

  @override
  List<Object?> get props =>
      [guestId, groupName, arrivedCount, totalCount, isWalkInGroup];
}

final class OpsWalkInResult extends Equatable {
  const OpsWalkInResult({
    required this.guestId,
    required this.recipientName,
    required this.newGuest,
    required this.overCapacity,
    required this.placeIds,
  });

  factory OpsWalkInResult.fromJson(Map<String, dynamic> json) {
    final rawPlaces =
        json['places'] is List ? json['places'] as List : const <dynamic>[];
    final placeIds = rawPlaces
        .whereType<Map<String, dynamic>>()
        .map((p) => (p['placeId'] ?? p['id'] ?? '').toString())
        .where((id) => id.isNotEmpty)
        .toList();
    return OpsWalkInResult(
      guestId: (json['guestId'] ?? '').toString(),
      recipientName: (json['recipientName'] ?? 'Khách vãng lai').toString(),
      newGuest: json['newGuest'] == true,
      overCapacity: json['overCapacity'] == true,
      placeIds: placeIds,
    );
  }

  final String guestId;
  final String recipientName;
  final bool newGuest;
  final bool overCapacity;
  final List<String> placeIds;

  @override
  List<Object?> get props =>
      [guestId, recipientName, newGuest, overCapacity, placeIds];
}

enum OpsCapacityLevel { normal, warning, reserveOnly, full }

final class OpsCanvasPoint extends Equatable {
  const OpsCanvasPoint({
    required this.x,
    required this.y,
    this.width,
    this.height,
  });

  factory OpsCanvasPoint.fromJson(Map<String, dynamic> json) {
    return OpsCanvasPoint(
      x: (json['x'] as num?)?.toDouble() ?? 0,
      y: (json['y'] as num?)?.toDouble() ?? 0,
      width: (json['width'] as num?)?.toDouble(),
      height: (json['height'] as num?)?.toDouble(),
    );
  }

  final double x;
  final double y;
  final double? width;
  final double? height;

  OpsCanvasPoint copyWith({
    double? x,
    double? y,
    double? width,
    double? height,
  }) {
    return OpsCanvasPoint(
      x: x ?? this.x,
      y: y ?? this.y,
      width: width ?? this.width,
      height: height ?? this.height,
    );
  }

  Map<String, dynamic> toJson() => {
        'x': x,
        'y': y,
        if (width != null && height != null) ...{
          'width': width,
          'height': height,
        },
      };

  @override
  List<Object?> get props => [x, y, width, height];
}

final class OpsCanvasObject extends Equatable {
  const OpsCanvasObject({
    required this.id,
    required this.type,
    required this.x,
    required this.y,
    this.width,
    this.height,
  });

  factory OpsCanvasObject.fromJson(Map<String, dynamic> json) {
    return OpsCanvasObject(
      id: (json['id'] ?? '').toString(),
      type: (json['type'] ?? 'entrance').toString(),
      x: (json['x'] as num?)?.toDouble() ?? 0,
      y: (json['y'] as num?)?.toDouble() ?? 0,
      width: (json['width'] as num?)?.toDouble(),
      height: (json['height'] as num?)?.toDouble(),
    );
  }

  final String id;
  final String type; // danceFloor | giftTable | entrance | aisle | stage
  final double x;
  final double y;
  final double? width;
  final double? height;

  OpsCanvasObject copyWith({
    double? x,
    double? y,
    double? width,
    double? height,
  }) {
    return OpsCanvasObject(
      id: id,
      type: type,
      x: x ?? this.x,
      y: y ?? this.y,
      width: width ?? this.width,
      height: height ?? this.height,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'x': x,
        'y': y,
        if (width != null && height != null) ...{
          'width': width,
          'height': height,
        },
      };

  @override
  List<Object?> get props => [id, type, x, y, width, height];
}

final class OpsArrangePreview extends Equatable {
  const OpsArrangePreview({
    required this.sourceVersion,
    required this.sourceFingerprint,
    required this.algorithmVersion,
    required this.newlyAssignedCount,
    required this.preservedCount,
    required this.unassignedCount,
    required this.releasedCount,
    this.warnings = const [],
  });

  factory OpsArrangePreview.fromJson(Map<String, dynamic> json) {
    final rawUnassigned = json['unassigned'] is List
        ? json['unassigned'] as List
        : const <dynamic>[];
    final rawReleased = json['releasedAssignments'] is List
        ? json['releasedAssignments'] as List
        : const <dynamic>[];
    final rawWarnings = json['warnings'] is List
        ? json['warnings'] as List
        : const <dynamic>[];
    return OpsArrangePreview(
      sourceVersion: (json['sourceVersion'] as num?)?.toInt() ?? 0,
      sourceFingerprint: (json['sourceFingerprint'] ?? '').toString(),
      algorithmVersion: (json['algorithmVersion'] ?? '').toString(),
      newlyAssignedCount: (json['newlyAssignedCount'] as num?)?.toInt() ?? 0,
      preservedCount: (json['preservedCount'] as num?)?.toInt() ?? 0,
      unassignedCount: rawUnassigned.length,
      releasedCount: rawReleased.length,
      warnings: rawWarnings.map((e) => e.toString()).toList(),
    );
  }

  final int sourceVersion;
  final String sourceFingerprint;
  final String algorithmVersion;
  final int newlyAssignedCount;
  final int preservedCount;
  final int unassignedCount;
  final int releasedCount;
  final List<String> warnings;

  @override
  List<Object?> get props => [
        sourceVersion,
        sourceFingerprint,
        algorithmVersion,
        newlyAssignedCount,
        preservedCount,
        unassignedCount,
        releasedCount,
      ];
}

final class OpsGeneratePreview extends Equatable {
  const OpsGeneratePreview({
    required this.sourceVersion,
    required this.sourceFingerprint,
    required this.algorithmVersion,
    required this.guestsCount,
    required this.placesCount,
    required this.tablesCount,
    required this.emptySeats,
    this.warnings = const [],
  });

  factory OpsGeneratePreview.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'] is Map<String, dynamic>
        ? json['summary'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final rawWarnings = json['warnings'] is List
        ? json['warnings'] as List
        : const <dynamic>[];
    return OpsGeneratePreview(
      sourceVersion: (json['sourceVersion'] as num?)?.toInt() ?? 0,
      sourceFingerprint: (json['sourceFingerprint'] ?? '').toString(),
      algorithmVersion: (json['algorithmVersion'] ?? '').toString(),
      guestsCount: (summary['guests'] as num?)?.toInt() ?? 0,
      placesCount: (summary['places'] as num?)?.toInt() ?? 0,
      tablesCount: (summary['tables'] as num?)?.toInt() ?? 0,
      emptySeats: (summary['emptySeats'] as num?)?.toInt() ?? 0,
      warnings: rawWarnings.map((e) => e.toString()).toList(),
    );
  }

  final int sourceVersion;
  final String sourceFingerprint;
  final String algorithmVersion;
  final int guestsCount;
  final int placesCount;
  final int tablesCount;
  final int emptySeats;
  final List<String> warnings;

  @override
  List<Object?> get props => [
        sourceVersion,
        sourceFingerprint,
        algorithmVersion,
        guestsCount,
        placesCount,
        tablesCount,
        emptySeats,
      ];
}

final class OpsSeatingBaselineMeta extends Equatable {
  const OpsSeatingBaselineMeta({
    required this.capturedAt,
    required this.trigger,
    required this.sourcePlanVersion,
    this.capturedBy,
  });

  factory OpsSeatingBaselineMeta.fromJson(Map<String, dynamic> json) {
    return OpsSeatingBaselineMeta(
      capturedAt: (json['capturedAt'] ?? '').toString(),
      trigger: (json['trigger'] ?? 'MANUAL').toString(),
      sourcePlanVersion: (json['sourcePlanVersion'] as num?)?.toInt() ?? 0,
      capturedBy: json['capturedBy']?.toString(),
    );
  }

  final String capturedAt;
  final String trigger;
  final int sourcePlanVersion;
  final String? capturedBy;

  @override
  List<Object?> get props => [capturedAt, trigger, sourcePlanVersion, capturedBy];
}

final class OpsSeatingComparisonSummary extends Equatable {
  const OpsSeatingComparisonSummary({
    required this.hasBaseline,
    this.capturedAt,
    this.trigger,
    required this.plannedSeatedCount,
    required this.officialSeatedCount,
    required this.actualCheckedInCount,
    required this.stayedAtPlannedTableCount,
    this.adherenceRate,
    required this.movedTableCount,
    required this.newlySeatedCount,
    required this.removedOrReleasedCount,
    required this.noShowCount,
    required this.plannedActiveTables,
    required this.officialActiveTables,
    required this.openedReserveTables,
    required this.mergedEmptyTables,
  });

  factory OpsSeatingComparisonSummary.fromJson(Map<String, dynamic> json) {
    return OpsSeatingComparisonSummary(
      hasBaseline: json['hasBaseline'] == true,
      capturedAt: json['capturedAt'] as String?,
      trigger: json['trigger'] as String?,
      plannedSeatedCount: (json['plannedSeatedCount'] as num?)?.toInt() ?? 0,
      officialSeatedCount: (json['officialSeatedCount'] as num?)?.toInt() ?? 0,
      actualCheckedInCount: (json['actualCheckedInCount'] as num?)?.toInt() ?? 0,
      stayedAtPlannedTableCount:
          (json['stayedAtPlannedTableCount'] as num?)?.toInt() ?? 0,
      adherenceRate: (json['adherenceRate'] as num?)?.toDouble(),
      movedTableCount: (json['movedTableCount'] as num?)?.toInt() ?? 0,
      newlySeatedCount: (json['newlySeatedCount'] as num?)?.toInt() ?? 0,
      removedOrReleasedCount:
          (json['removedOrReleasedCount'] as num?)?.toInt() ?? 0,
      noShowCount: (json['noShowCount'] as num?)?.toInt() ?? 0,
      plannedActiveTables: (json['plannedActiveTables'] as num?)?.toInt() ?? 0,
      officialActiveTables: (json['officialActiveTables'] as num?)?.toInt() ?? 0,
      openedReserveTables: (json['openedReserveTables'] as num?)?.toInt() ?? 0,
      mergedEmptyTables: (json['mergedEmptyTables'] as num?)?.toInt() ?? 0,
    );
  }

  final bool hasBaseline;
  final String? capturedAt;
  final String? trigger;
  final int plannedSeatedCount;
  final int officialSeatedCount;
  final int actualCheckedInCount;
  final int stayedAtPlannedTableCount;
  final double? adherenceRate;
  final int movedTableCount;
  final int newlySeatedCount;
  final int removedOrReleasedCount;
  final int noShowCount;
  final int plannedActiveTables;
  final int officialActiveTables;
  final int openedReserveTables;
  final int mergedEmptyTables;

  @override
  List<Object?> get props => [
        hasBaseline,
        plannedSeatedCount,
        officialSeatedCount,
        stayedAtPlannedTableCount,
        movedTableCount,
        newlySeatedCount,
        removedOrReleasedCount,
      ];
}

final class OpsSeatingTableComparison extends Equatable {
  const OpsSeatingTableComparison({
    required this.tableId,
    required this.tableName,
    this.side,
    required this.capacity,
    this.isReserve = false,
    required this.plannedCount,
    required this.officialCount,
    required this.checkedInCount,
    required this.movedInCount,
    required this.movedOutCount,
    required this.newlyAddedCount,
    required this.status,
  });

  factory OpsSeatingTableComparison.fromJson(Map<String, dynamic> json) {
    return OpsSeatingTableComparison(
      tableId: (json['tableId'] ?? '').toString(),
      tableName: (json['tableName'] ?? '').toString(),
      side: json['side'] as String?,
      capacity: (json['capacity'] as num?)?.toInt() ?? 10,
      isReserve: json['isReserve'] == true,
      plannedCount: (json['plannedCount'] as num?)?.toInt() ?? 0,
      officialCount: (json['officialCount'] as num?)?.toInt() ?? 0,
      checkedInCount: (json['checkedInCount'] as num?)?.toInt() ?? 0,
      movedInCount: (json['movedInCount'] as num?)?.toInt() ?? 0,
      movedOutCount: (json['movedOutCount'] as num?)?.toInt() ?? 0,
      newlyAddedCount: (json['newlyAddedCount'] as num?)?.toInt() ?? 0,
      status: (json['status'] ?? 'UNCHANGED').toString(),
    );
  }

  final String tableId;
  final String tableName;
  final String? side;
  final int capacity;
  final bool isReserve;
  final int plannedCount;
  final int officialCount;
  final int checkedInCount;
  final int movedInCount;
  final int movedOutCount;
  final int newlyAddedCount;
  final String status;

  @override
  List<Object?> get props => [tableId, tableName, isReserve, plannedCount, officialCount, status];
}

final class OpsSeatingGuestComparison extends Equatable {
  const OpsSeatingGuestComparison({
    this.placeId,
    this.arrivalId,
    required this.displayName,
    required this.invitationName,
    this.plannedTableId,
    this.plannedTableName,
    this.plannedSeatNumber,
    this.officialTableId,
    this.officialTableName,
    this.officialSeatNumber,
    required this.isCheckedIn,
    required this.isWalkIn,
    required this.changeKind,
  });

  factory OpsSeatingGuestComparison.fromJson(Map<String, dynamic> json) {
    return OpsSeatingGuestComparison(
      placeId: json['placeId']?.toString(),
      arrivalId: json['arrivalId']?.toString(),
      displayName: (json['displayName'] ?? '').toString(),
      invitationName: (json['invitationName'] ?? '').toString(),
      plannedTableId: json['plannedTableId']?.toString(),
      plannedTableName: json['plannedTableName'] as String?,
      plannedSeatNumber: (json['plannedSeatNumber'] as num?)?.toInt(),
      officialTableId: json['officialTableId']?.toString(),
      officialTableName: json['officialTableName'] as String?,
      officialSeatNumber: (json['officialSeatNumber'] as num?)?.toInt(),
      isCheckedIn: json['isCheckedIn'] == true,
      isWalkIn: json['isWalkIn'] == true,
      changeKind: (json['changeKind'] ?? 'UNCHANGED').toString(),
    );
  }

  final String? placeId;
  final String? arrivalId;
  final String displayName;
  final String invitationName;
  final String? plannedTableId;
  final String? plannedTableName;
  final int? plannedSeatNumber;
  final String? officialTableId;
  final String? officialTableName;
  final int? officialSeatNumber;
  final bool isCheckedIn;
  final bool isWalkIn;
  final String changeKind;

  @override
  List<Object?> get props => [
        placeId,
        arrivalId,
        displayName,
        plannedTableId,
        plannedTableName,
        officialTableId,
        officialTableName,
        changeKind,
      ];
}

final class OpsSeatingComparison extends Equatable {
  const OpsSeatingComparison({
    required this.weddingId,
    this.baseline,
    required this.summary,
    required this.tables,
    required this.guests,
  });

  factory OpsSeatingComparison.fromJson(Map<String, dynamic> json) {
    final rawBaseline = json['baseline'];
    final rawSummary = json['summary'] is Map<String, dynamic>
        ? json['summary'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final rawTables = json['tables'] is List
        ? json['tables'] as List<dynamic>
        : const <dynamic>[];
    final rawGuests = json['guests'] is List
        ? json['guests'] as List<dynamic>
        : const <dynamic>[];
    return OpsSeatingComparison(
      weddingId: (json['weddingId'] ?? '').toString(),
      baseline: rawBaseline is Map<String, dynamic>
          ? OpsSeatingBaselineMeta.fromJson(rawBaseline)
          : null,
      summary: OpsSeatingComparisonSummary.fromJson(rawSummary),
      tables: rawTables
          .whereType<Map<String, dynamic>>()
          .map(OpsSeatingTableComparison.fromJson)
          .toList(),
      guests: rawGuests
          .whereType<Map<String, dynamic>>()
          .map(OpsSeatingGuestComparison.fromJson)
          .toList(),
    );
  }

  final String weddingId;
  final OpsSeatingBaselineMeta? baseline;
  final OpsSeatingComparisonSummary summary;
  final List<OpsSeatingTableComparison> tables;
  final List<OpsSeatingGuestComparison> guests;

  @override
  List<Object?> get props => [weddingId, baseline, summary, tables, guests];
}

final class OpsSeatingBaselineSnapshot extends Equatable {
  const OpsSeatingBaselineSnapshot({
    required this.meta,
    required this.tables,
    this.brideTablesPerRow = 2,
    this.groomTablesPerRow = 2,
    this.receptionMode,
  });

  factory OpsSeatingBaselineSnapshot.fromJson(Map<String, dynamic> json) {
    final rawMeta = json['meta'] is Map<String, dynamic>
        ? json['meta'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final snapshot = json['snapshot'] is Map<String, dynamic>
        ? json['snapshot'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final rawTables = snapshot['tables'] is List
        ? snapshot['tables'] as List<dynamic>
        : const <dynamic>[];
    final rawAssignments = snapshot['assignments'] is List
        ? snapshot['assignments'] as List<dynamic>
        : const <dynamic>[];
    final canvasLayout = snapshot['canvasLayout'] is Map<String, dynamic>
        ? snapshot['canvasLayout'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final layoutTables = canvasLayout['tables'] is Map<String, dynamic>
        ? canvasLayout['tables'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final seatsByTable = <String, List<OpsSeatedGuest>>{};
    for (final item in rawAssignments.whereType<Map<String, dynamic>>()) {
      final tableId = (item['tableId'] ?? '').toString();
      if (tableId.isEmpty) continue;
      final seatNum = (item['seatNumber'] as num?)?.toInt();
      final placeId = (item['placeId'] ?? '').toString();
      final guestId = (item['guestId'] ?? '').toString();
      final displayName = (item['displayName'] ?? 'Khách').toString();
      (seatsByTable[tableId] ??= <OpsSeatedGuest>[]).add(
        OpsSeatedGuest(
          placeId: placeId,
          guestId: guestId,
          seatNumber: seatNum ?? 1,
          name: displayName,
          checkedIn: false,
          isWalkIn: false,
          isDeclined: false,
        ),
      );
    }

    final parsedTables = rawTables.whereType<Map<String, dynamic>>().map((t) {
      final id = (t['id'] ?? '').toString();
      final point = layoutTables[id] is Map<String, dynamic>
          ? layoutTables[id] as Map<String, dynamic>
          : const <String, dynamic>{};
      final guests = seatsByTable[id] ?? const <OpsSeatedGuest>[];
      return OpsSeatingTable(
        id: id,
        name: (t['name'] ?? '').toString(),
        capacity: (t['capacity'] as num?)?.toInt() ?? 10,
        side: (point['side'] ?? t['side'])?.toString(),
        groupLabel: t['group']?.toString(),
        row: (t['row'] as num?)?.toInt(),
        column: (t['column'] as num?)?.toInt(),
        shape: (point['shape'] ?? 'round').toString(),
        x: (point['x'] as num?)?.toDouble(),
        y: (point['y'] as num?)?.toDouble(),
        isReserve: t['isReserve'] == true,
        isOpen: t['reserveOpenedAt'] != null || t['isReserve'] != true,
        isExtraEmergency: t['isExtraEmergency'] == true,
        assignedCount: guests.length,
        arrivedCount: 0,
        guests: guests,
      );
    }).toList();

    return OpsSeatingBaselineSnapshot(
      meta: OpsSeatingBaselineMeta.fromJson(rawMeta),
      tables: parsedTables,
      brideTablesPerRow: (snapshot['brideTablesPerRow'] as num?)?.toInt() ?? 2,
      groomTablesPerRow: (snapshot['groomTablesPerRow'] as num?)?.toInt() ?? 2,
      receptionMode: canvasLayout['receptionMode']?.toString(),
    );
  }

  final OpsSeatingBaselineMeta meta;
  final List<OpsSeatingTable> tables;
  final int brideTablesPerRow;
  final int groomTablesPerRow;
  final String? receptionMode;

  @override
  List<Object?> get props => [
        meta,
        tables,
        brideTablesPerRow,
        groomTablesPerRow,
        receptionMode,
      ];
}

final class OpsSeatingPlan extends Equatable {
  const OpsSeatingPlan({
    required this.version,
    required this.tables,
    required this.totalAssigned,
    required this.totalArrived,
    required this.arrivedUnseatedCount,
    this.unseatedArrived = const [],
    this.guests = const [],
    this.places = const [],
    this.brideTablesPerRow = 2,
    this.groomTablesPerRow = 2,
    this.canvasStage,
    this.canvasObjects = const [],
    this.receptionMode,
    this.baseline,
    this.isOfflineFallback = false,
    this.cachedAt,
  });

  factory OpsSeatingPlan.fromJson(
    Map<String, dynamic> json, {
    bool isOfflineFallback = false,
    DateTime? cachedAt,
  }) {
    final version = (json['version'] as num?)?.toInt() ?? 0;
    final rawTables =
        json['tables'] is List ? json['tables'] as List : const <dynamic>[];
    final rawGuests =
        json['guests'] is List ? json['guests'] as List : const <dynamic>[];
    final rawPlaces =
        json['places'] is List ? json['places'] as List : const <dynamic>[];
    final rawAssignments = json['assignments'] is List
        ? json['assignments'] as List
        : const <dynamic>[];
    final rawArrivals = json['arrivalSeats'] is List
        ? json['arrivalSeats'] as List
        : const <dynamic>[];
    final canvasLayout = json['canvasLayout'] is Map<String, dynamic>
        ? json['canvasLayout'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final layoutTables = canvasLayout['tables'] is Map<String, dynamic>
        ? canvasLayout['tables'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final guestGroups = rawGuests
        .whereType<Map<String, dynamic>>()
        .map(OpsGuestGroup.fromJson)
        .toList();
    final guestById = {for (final g in guestGroups) g.id: g};

    final placeById = <String, Map<String, dynamic>>{};
    for (final p in rawPlaces.whereType<Map<String, dynamic>>()) {
      placeById[(p['id'] ?? '').toString()] = p;
    }

    final assignmentByPlaceId = <String, ({String tableId, int seatNumber})>{};
    final assignedPlaceIds = <String>{};
    final seatedByTable = <String, List<OpsSeatedGuest>>{};
    for (final a in rawAssignments.whereType<Map<String, dynamic>>()) {
      final placeId = (a['placeId'] ?? '').toString();
      final tableId = (a['tableId'] ?? '').toString();
      final seatNum = (a['seatNumber'] as num?)?.toInt() ?? 0;
      assignedPlaceIds.add(placeId);
      assignmentByPlaceId[placeId] = (tableId: tableId, seatNumber: seatNum);
      final place = placeById[placeId];
      final person = place?['person'] is Map<String, dynamic>
          ? place!['person'] as Map<String, dynamic>
          : null;
      final guestId = place?['guestId']?.toString();
      final group = guestId != null ? guestById[guestId] : null;
      final name = (person?['fullName'] ??
              group?.displayName ??
              'Suất chưa có tên')
          .toString();
      final checkedIn = place?['isCheckedIn'] == true;
      final declined = place?['isDeclined'] == true ||
          person?['attendanceStatus'] == 'DECLINED';
      final note = (person?['dietaryNote'] ??
              person?['note'] ??
              group?.note) as String?;
      seatedByTable.putIfAbsent(tableId, () => []).add(
            OpsSeatedGuest(
              placeId: placeId.isNotEmpty ? placeId : null,
              guestId: guestId,
              seatNumber: seatNum,
              name: name,
              checkedIn: checkedIn,
              isWalkIn: false,
              isDeclined: declined,
              note: note != null && note.trim().isNotEmpty ? note.trim() : null,
            ),
          );
    }

    final placeItems = <OpsSeatingPlaceItem>[];
    for (final p in rawPlaces.whereType<Map<String, dynamic>>()) {
      final placeId = (p['id'] ?? '').toString();
      final guestId = (p['guestId'] ?? '').toString();
      final position = (p['position'] as num?)?.toInt() ?? 1;
      final group = guestById[guestId];
      final person = p['person'] is Map<String, dynamic>
          ? p['person'] as Map<String, dynamic>
          : null;
      final rawStatus = (person?['attendanceStatus'] ??
              (p['isDeclined'] == true ? 'DECLINED' : 'PENDING'))
          .toString()
          .toUpperCase();
      final isDeclined = p['isDeclined'] == true || rawStatus == 'DECLINED';
      final isCheckedIn = p['isCheckedIn'] == true;
      final assignment = assignmentByPlaceId[placeId];
      final rawName = (person?['fullName'] ?? '').toString().trim();
      final groupName = group?.displayName ?? 'Nhóm khách mời';
      final personName = rawName.isNotEmpty
          ? rawName
          : (position == 1 && group != null
              ? group.displayName
              : '$groupName · Suất #$position');
      final rawNote =
          (person?['dietaryNote'] ?? person?['note'] ?? group?.note) as String?;
      final isWalkIn = group?.groupKind == 'WALK_IN' ||
          person?['source'] == 'WALK_IN' ||
          p['isWalkIn'] == true;
      final isCompanion = !isWalkIn &&
          group != null &&
          position > group.expectedPeople;

      placeItems.add(
        OpsSeatingPlaceItem(
          placeId: placeId,
          guestId: guestId,
          groupName: groupName,
          personName: personName,
          position: position,
          rsvpStatus: rawStatus,
          isCheckedIn: isCheckedIn,
          isDeclined: isDeclined,
          tableId: assignment?.tableId,
          seatNumber: assignment?.seatNumber,
          note: rawNote != null && rawNote.trim().isNotEmpty
              ? rawNote.trim()
              : null,
          isWalkIn: isWalkIn,
          isCompanion: isCompanion,
        ),
      );
    }

    for (final w in rawArrivals.whereType<Map<String, dynamic>>()) {
      final arrivalId = (w['arrivalId'] ?? '').toString();
      final tableId = (w['tableId'] ?? '').toString();
      final seatNum = (w['seatNumber'] as num?)?.toInt() ?? 0;
      final name = (w['guestName'] ?? 'Khách vãng lai').toString();
      seatedByTable.putIfAbsent(tableId, () => []).add(
            OpsSeatedGuest(
              seatNumber: seatNum,
              name: name,
              checkedIn: true,
              isWalkIn: true,
            ),
          );
      placeItems.add(
        OpsSeatingPlaceItem(
          placeId: 'arrival_${arrivalId}_$seatNum',
          guestId: 'walkin_group',
          groupName: 'Khách vãng lai',
          personName: name,
          position: seatNum,
          rsvpStatus: 'ATTENDING',
          isCheckedIn: true,
          isDeclined: false,
          tableId: tableId,
          seatNumber: seatNum,
          isWalkIn: true,
        ),
      );
    }

    var totalAssigned = 0;
    var totalArrived = 0;
    final tables = rawTables.whereType<Map<String, dynamic>>().map((t) {
      final id = (t['id'] ?? '').toString();
      final pos = layoutTables[id] is Map<String, dynamic>
          ? layoutTables[id] as Map<String, dynamic>
          : const <String, dynamic>{};
      final guests = (seatedByTable[id] ?? [])
        ..sort((a, b) => a.seatNumber.compareTo(b.seatNumber));
      final arrived = guests.where((g) => g.checkedIn).length;
      totalAssigned += guests.length;
      totalArrived += arrived;
      return OpsSeatingTable(
        id: id,
        name: (t['name'] ?? '').toString(),
        capacity: (t['capacity'] as num?)?.toInt() ?? 10,
        side: t['side'] as String?,
        groupLabel: _friendlyGroupLabel(
          t['group']?.toString(),
          t['side'] as String?,
          t['isReserve'] == true,
        ),
        row: (t['row'] as num?)?.toInt(),
        column: (t['column'] as num?)?.toInt(),
        shape: (pos['shape'] ?? t['shape'] ?? 'round').toString(),
        x: (pos['x'] as num?)?.toDouble(),
        y: (pos['y'] as num?)?.toDouble(),
        isReserve: t['isReserve'] == true,
        isOpen: t['reserveOpenedAt'] != null,
        isExtraEmergency: t['isExtraEmergency'] == true,
        assignedCount: guests.length,
        arrivedCount: arrived,
        guests: guests,
      );
    }).toList();

    final unseated = placeById.entries
        .where((e) =>
            e.value['isCheckedIn'] == true && !assignedPlaceIds.contains(e.key))
        .map((e) {
      final person = e.value['person'] is Map<String, dynamic>
          ? e.value['person'] as Map<String, dynamic>
          : null;
      return OpsUnseatedArrived(
        placeId: e.key,
        name: (person?['fullName'] ?? 'Khách đã đến').toString(),
      );
    }).toList();

    final rawStage = canvasLayout['stage'];
    final canvasStage = rawStage is Map<String, dynamic>
        ? OpsCanvasPoint.fromJson(rawStage)
        : null;
    final rawObjects = canvasLayout['objects'] is List
        ? canvasLayout['objects'] as List
        : const <dynamic>[];
    final canvasObjects = rawObjects
        .whereType<Map<String, dynamic>>()
        .map(OpsCanvasObject.fromJson)
        .where((o) => o.id.isNotEmpty)
        .toList();
    final receptionMode = canvasLayout['receptionMode'] as String?;

    final rawBaseline = json['baseline'];
    final baseline = rawBaseline is Map<String, dynamic>
        ? OpsSeatingBaselineMeta.fromJson(rawBaseline)
        : null;

    return OpsSeatingPlan(
      version: version,
      tables: tables,
      totalAssigned: totalAssigned,
      totalArrived: totalArrived,
      arrivedUnseatedCount: unseated.length,
      unseatedArrived: unseated,
      guests: guestGroups,
      places: placeItems,
      brideTablesPerRow:
          (json['brideTablesPerRow'] as num?)?.toInt().clamp(1, 4) ?? 2,
      groomTablesPerRow:
          (json['groomTablesPerRow'] as num?)?.toInt().clamp(1, 4) ?? 2,
      canvasStage: canvasStage,
      canvasObjects: canvasObjects,
      receptionMode: receptionMode,
      baseline: baseline,
      isOfflineFallback: isOfflineFallback,
      cachedAt: cachedAt,
    );
  }

  static String _friendlyGroupLabel(
    String? groupKind,
    String? side,
    bool isReserve,
  ) {
    if (isReserve) return 'Bàn dự phòng';
    return switch (groupKind?.toUpperCase()) {
      'FAMILY' => side == 'BRIDE'
          ? 'Gia đình nhà gái'
          : side == 'GROOM'
              ? 'Gia đình nhà trai'
              : 'Gia đình',
      'VIP' => 'Khách VIP',
      'FRIEND' || 'FRIENDS' => 'Bạn bè',
      'COLLEAGUE' || 'COLLEAGUES' => 'Đồng nghiệp',
      'NEIGHBOR' || 'NEIGHBORS' => 'Hàng xóm',
      'PARENTS_GUEST' => 'Khách ba mẹ',
      _ => side == 'BRIDE'
          ? 'Nhà gái'
          : side == 'GROOM'
              ? 'Nhà trai'
              : 'Khách mời',
    };
  }

  final int version;
  final List<OpsSeatingTable> tables;
  final int totalAssigned;
  final int totalArrived;
  final int arrivedUnseatedCount;
  final List<OpsUnseatedArrived> unseatedArrived;
  final List<OpsGuestGroup> guests;
  final List<OpsSeatingPlaceItem> places;
  final int brideTablesPerRow;
  final int groomTablesPerRow;
  final OpsCanvasPoint? canvasStage;
  final List<OpsCanvasObject> canvasObjects;
  final String? receptionMode;
  final OpsSeatingBaselineMeta? baseline;
  final bool isOfflineFallback;
  final DateTime? cachedAt;

  bool get hasBaseline => baseline != null;

  int get arrivedCount => places.isNotEmpty
      ? places.where((p) => p.isCheckedIn).length
      : totalArrived;

  int get seatedPendingCount => places.isNotEmpty
      ? places.where((p) => p.isSeated && !p.isCheckedIn).length
      : (totalAssigned - totalArrived).clamp(0, totalAssigned);

  int get unseatedCount => places.isNotEmpty
      ? places.where((p) => !p.isSeated).length
      : arrivedUnseatedCount;

  int get mainFreeSeats => tables
      .where((t) => !t.isReserve)
      .fold<int>(0, (sum, t) => sum + t.freeSeats);

  int get reserveFreeSeats => tables
      .where((t) => t.isReserve)
      .fold<int>(0, (sum, t) => sum + t.freeSeats);

  OpsCapacityLevel get capacityLevel {
    if (mainFreeSeats == 0 && reserveFreeSeats == 0) {
      return OpsCapacityLevel.full;
    }
    if (mainFreeSeats == 0 && reserveFreeSeats > 0) {
      return OpsCapacityLevel.reserveOnly;
    }
    if (mainFreeSeats >= 1 && mainFreeSeats <= 5) {
      return OpsCapacityLevel.warning;
    }
    return OpsCapacityLevel.normal;
  }

  String get capacitySummaryText => switch (capacityLevel) {
        OpsCapacityLevel.full => 'Đã kín toàn bộ chỗ ngồi',
        OpsCapacityLevel.reserveOnly =>
          'Hết bàn chính · Còn $reserveFreeSeats chỗ dự phòng',
        OpsCapacityLevel.warning =>
          'Bàn chính sắp đầy ($mainFreeSeats) · $reserveFreeSeats dự phòng',
        OpsCapacityLevel.normal =>
          'Còn trống: $mainFreeSeats chính · $reserveFreeSeats dự phòng',
      };

  OpsSeatingTable? tableById(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final t in tables) {
      if (t.id == id) return t;
    }
    return null;
  }

  List<int> emptySeatNumbers(OpsSeatingTable table) {
    final taken = table.guests.map((g) => g.seatNumber).toSet();
    return [
      for (var i = 1; i <= table.capacity; i++)
        if (!taken.contains(i)) i,
    ];
  }

  /// Suggests main tables that already hold other members of the same group
  /// and still have at least 1 free seat (matching prototype "Gợi ý · Cùng nhóm gia đình").
  List<OpsSeatingTable> suggestedTablesForGroup(
    String guestId, {
    String? excludeTableId,
  }) {
    final sameGroupTableIds = places
        .where((p) => p.guestId == guestId && p.tableId != null)
        .map((p) => p.tableId!)
        .toSet();
    return tables
        .where(
          (t) =>
              !t.isReserve &&
              sameGroupTableIds.contains(t.id) &&
              t.freeSeats > 0 &&
              t.id != excludeTableId,
        )
        .toList();
  }

  List<OpsGuestGroupSummary> groupSummaries() {
    final grouped = <String, List<OpsSeatingPlaceItem>>{};
    for (final p in places) {
      grouped.putIfAbsent(p.guestId, () => []).add(p);
    }
    return grouped.entries.map((entry) {
      final list = entry.value;
      final arrived = list.where((p) => p.isCheckedIn).length;
      return OpsGuestGroupSummary(
        guestId: entry.key,
        groupName: list.first.groupName,
        arrivedCount: arrived,
        totalCount: list.length,
        memberNames: list.map((p) => p.personName).toList(),
        isWalkInGroup: list.every((p) => p.isWalkIn),
      );
    }).toList();
  }

  /// Offline fallback lookup when the venue loses network connectivity.
  /// Matches scanned QR tokens, guest/place IDs, phone numbers, or names
  /// against the cached seating plan snapshot.
  OpsSeatLookupResult? lookupOfflineByCode(String rawCode) {
    final cleaned = rawCode.trim();
    if (cleaned.isEmpty || places.isEmpty) return null;

    var candidate = cleaned;
    final uri = Uri.tryParse(cleaned);
    if (uri != null && uri.pathSegments.isNotEmpty) {
      final inviteIdx = uri.pathSegments.indexWhere(
        (s) => s.toLowerCase() == 'invite' || s.toLowerCase() == 'i',
      );
      if (inviteIdx != -1 && inviteIdx + 1 < uri.pathSegments.length) {
        candidate = uri.pathSegments[inviteIdx + 1];
      }
    }
    final normalized = candidate.toLowerCase().replaceFirst('qr-', '');

    String? matchedGuestId;
    for (final g in guests) {
      final gid = g.id.toLowerCase();
      final tok = (g.invitationToken ?? '').trim().toLowerCase();
      final phone =
          (g.phone ?? '').replaceAll(RegExp(r'\s+'), '').toLowerCase();
      if (gid == normalized ||
          (tok.isNotEmpty && tok == normalized) ||
          (normalized.length >= 6 && gid.startsWith(normalized)) ||
          (phone.isNotEmpty && phone == normalized) ||
          g.recipientName.toLowerCase() == normalized) {
        matchedGuestId = g.id;
        break;
      }
    }
    if (matchedGuestId == null) {
      for (final p in places) {
        final gid = p.guestId.toLowerCase();
        final pid = p.placeId.toLowerCase();
        if (gid == normalized ||
            pid == normalized ||
            (normalized.length >= 6 && gid.startsWith(normalized)) ||
            p.personName.toLowerCase() == normalized ||
            p.groupName.toLowerCase() == normalized) {
          matchedGuestId = p.guestId;
          break;
        }
      }
    }
    if (matchedGuestId == null) return null;

    final groupPlaces = places.where((p) => p.guestId == matchedGuestId).toList();
    if (groupPlaces.isEmpty) return null;
    final tableNameById = {for (final t in tables) t.id: t.name};

    return OpsSeatLookupResult(
      guestId: matchedGuestId,
      recipientName: groupPlaces.first.groupName,
      places: [
        for (var i = 0; i < groupPlaces.length; i++)
          OpsLookupPlace(
            placeId: groupPlaces[i].placeId,
            position: i + 1,
            personName: groupPlaces[i].personName,
            tableName: groupPlaces[i].tableId != null
                ? tableNameById[groupPlaces[i].tableId!]
                : null,
            seatNumber: groupPlaces[i].seatNumber,
            rsvpStatus: groupPlaces[i].rsvpStatus,
            checkedIn: groupPlaces[i].isCheckedIn,
            eligible: groupPlaces[i].rsvpStatus.toUpperCase() != 'DECLINED',
          ),
      ],
    );
  }

  @override
  List<Object?> get props => [
        version,
        tables,
        totalAssigned,
        totalArrived,
        arrivedUnseatedCount,
        unseatedArrived,
        guests,
        places,
        brideTablesPerRow,
        groomTablesPerRow,
        isOfflineFallback,
        cachedAt,
      ];
}

final class OpsNotificationItem extends Equatable {
  const OpsNotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdAt,
    this.category = 'UPDATES',
    this.businessStatus,
  });

  factory OpsNotificationItem.fromJson(Map<String, dynamic> json) {
    final type = (json['type'] ?? '').toString();
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final guestName = (data['guestName'] ?? data['giverName'] ?? '').toString();
    final fallbackMsg = (json['message'] ?? json['body'] ?? '').toString();
    final resolvedMessage = fallbackMsg.isNotEmpty
        ? fallbackMsg
        : guestName.isNotEmpty
            ? '$guestName · $type'
            : type;
    return OpsNotificationItem(
      id: (json['id'] ?? '').toString(),
      type: type,
      title: (json['title'] ?? _titleForType(type)).toString(),
      message: resolvedMessage,
      isRead: json['readAt'] != null || json['isRead'] == true,
      createdAt: (json['createdAt'] ?? '').toString(),
      category: (json['category'] ?? 'UPDATES').toString(),
      businessStatus: json['businessStatus'] as String?,
    );
  }

  static String _titleForType(String type) {
    return switch (type) {
      'RSVP_CHANGE_REQUESTED' => 'Yêu cầu thay đổi RSVP',
      'RSVP_SUBMITTED' || 'RSVP_UPDATED' => 'Cập nhật RSVP',
      'VIP_GUEST_ARRIVED' => 'Khách VIP đã đến',
      'CHECKIN_NO_SEAT' => 'Khách đã đến chưa có ghế',
      'DUPLICATE_QR_ALERT' => 'Cảnh báo quét trùng QR',
      'RESERVE_TABLE_OPENED' => 'Đã mở bàn dự phòng',
      'ARRIVAL_PENDING_REVIEW' => 'Khách vãng lai chờ xếp chỗ',
      'GIFT_CLAIMED' || 'GIFT_DESK_PENDING' || 'GIFT_UNMATCHED' => 'Cập nhật quà mừng',
      _ => 'Thông báo vận hành',
    };
  }

  final String id;
  final String type;
  final String title;
  final String message;
  final bool isRead;
  final String createdAt;
  final String category;
  final String? businessStatus;

  bool get isActionRequired =>
      category == 'ACTION_REQUIRED' &&
      (businessStatus == null || businessStatus == 'PENDING');

  @override
  List<Object?> get props =>
      [id, type, title, isRead, createdAt, category, businessStatus];
}

final class OpsDeliverySummary extends Equatable {
  const OpsDeliverySummary({
    required this.totalInvitations,
    required this.onlineTotalCount,
    required this.printedExportedCount,
    required this.handDeliveredCount,
    required this.notSentAnyCount,
  });

  factory OpsDeliverySummary.fromJson(Map<String, dynamic> json) {
    return OpsDeliverySummary(
      totalInvitations: (json['totalInvitations'] as num?)?.toInt() ?? 0,
      onlineTotalCount: (json['onlineTotalCount'] as num?)?.toInt() ?? 0,
      printedExportedCount:
          (json['printedExportedCount'] as num?)?.toInt() ?? 0,
      handDeliveredCount: (json['handDeliveredCount'] as num?)?.toInt() ?? 0,
      notSentAnyCount: (json['notSentAnyCount'] as num?)?.toInt() ?? 0,
    );
  }

  final int totalInvitations;
  final int onlineTotalCount;
  final int printedExportedCount;
  final int handDeliveredCount;
  final int notSentAnyCount;

  @override
  List<Object?> get props => [
        totalInvitations,
        onlineTotalCount,
        printedExportedCount,
        handDeliveredCount,
        notSentAnyCount,
      ];
}

final class OpsDeliveryGuestItem extends Equatable {
  const OpsDeliveryGuestItem({
    required this.guestId,
    required this.recipientName,
    this.phone,
    required this.handDelivered,
    required this.deliveryPreference,
  });

  factory OpsDeliveryGuestItem.fromJson(Map<String, dynamic> json) {
    return OpsDeliveryGuestItem(
      guestId: (json['id'] ?? json['guestId'] ?? '').toString(),
      recipientName: (json['recipientName'] ?? 'Khách mời').toString(),
      phone: json['phone'] as String?,
      handDelivered: json['handDelivered'] == true,
      deliveryPreference: (json['deliveryPreference'] ?? 'UNASSIGNED').toString(),
    );
  }

  final String guestId;
  final String recipientName;
  final String? phone;
  final bool handDelivered;
  final String deliveryPreference;

  @override
  List<Object?> get props =>
      [guestId, recipientName, phone, handDelivered, deliveryPreference];
}

final class OpsRsvpChangeRequest extends Equatable {
  const OpsRsvpChangeRequest({
    required this.id,
    required this.guestId,
    required this.recipientName,
    required this.reason,
    required this.status,
    required this.decision,
    required this.partySize,
    required this.extraNames,
    required this.requestedAt,
  });

  factory OpsRsvpChangeRequest.fromJson(Map<String, dynamic> json) {
    final change = json['change'] is Map<String, dynamic>
        ? json['change'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final rawExtras = json['extraAttendees'] is List
        ? json['extraAttendees'] as List
        : const <dynamic>[];
    final rawAttendees = change['attendees'] is List
        ? change['attendees'] as List
        : const <dynamic>[];
    final names = (rawExtras.isNotEmpty ? rawExtras : rawAttendees)
        .whereType<Map<String, dynamic>>()
        .map((e) => (e['fullName'] ?? '').toString().trim())
        .where((s) => s.isNotEmpty)
        .toList();
    return OpsRsvpChangeRequest(
      id: (json['id'] ?? '').toString(),
      guestId: (json['guestId'] ?? '').toString(),
      recipientName: (json['recipientName'] ?? 'Khách mời').toString(),
      reason: (json['reason'] ?? 'EXTRA_PEOPLE').toString(),
      status: (json['status'] ?? 'PENDING').toString(),
      decision: (change['decision'] ?? 'ATTENDING').toString(),
      partySize: (change['partySize'] as num?)?.toInt() ?? names.length,
      extraNames: names,
      requestedAt: (json['requestedAt'] ?? '').toString(),
    );
  }

  final String id;
  final String guestId;
  final String recipientName;
  final String reason;
  final String status;
  final String decision;
  final int partySize;
  final List<String> extraNames;
  final String requestedAt;

  @override
  List<Object?> get props =>
      [id, guestId, recipientName, reason, status, partySize, extraNames];
}

final class OpsGiftSummary extends Equatable {
  const OpsGiftSummary({
    required this.totalReceived,
    required this.receivedCount,
    required this.cashTotal,
    required this.qrTotal,
    required this.transferTotal,
    required this.claimed,
    required this.needsReview,
    required this.envelopesToCount,
  });

  factory OpsGiftSummary.fromJson(Map<String, dynamic> json) {
    return OpsGiftSummary(
      totalReceived: (json['totalReceived'] as num?)?.toInt() ?? 0,
      receivedCount: (json['receivedCount'] as num?)?.toInt() ?? 0,
      cashTotal: (json['cashTotal'] as num?)?.toInt() ?? 0,
      qrTotal: (json['qrTotal'] as num?)?.toInt() ?? 0,
      transferTotal: (json['transferTotal'] as num?)?.toInt() ?? 0,
      claimed: (json['claimed'] as num?)?.toInt() ?? 0,
      needsReview: (json['needsReview'] as num?)?.toInt() ?? 0,
      envelopesToCount: (json['envelopesToCount'] as num?)?.toInt() ?? 0,
    );
  }

  final int totalReceived;
  final int receivedCount;
  final int cashTotal;
  final int qrTotal;
  final int transferTotal;
  final int claimed;
  final int needsReview;
  final int envelopesToCount;

  @override
  List<Object?> get props => [
        totalReceived,
        receivedCount,
        cashTotal,
        qrTotal,
        transferTotal,
        claimed,
        needsReview,
        envelopesToCount,
      ];
}

final class OpsGiftRecord extends Equatable {
  const OpsGiftRecord({
    required this.id,
    required this.giverName,
    required this.method,
    required this.status,
    this.amountExpected,
    this.amountReceived,
    this.itemName,
    this.message,
  });

  factory OpsGiftRecord.fromJson(Map<String, dynamic> json) {
    return OpsGiftRecord(
      id: (json['id'] ?? '').toString(),
      giverName: (json['giverName'] ?? 'Khách mừng').toString(),
      method: (json['method'] ?? 'CASH').toString(),
      status: (json['status'] ?? 'PENDING').toString(),
      amountExpected: (json['amountExpected'] as num?)?.toInt(),
      amountReceived: (json['amountReceived'] as num?)?.toInt(),
      itemName: json['itemName'] as String?,
      message: json['message'] as String?,
    );
  }

  final String id;
  final String giverName;
  final String method;
  final String status;
  final int? amountExpected;
  final int? amountReceived;
  final String? itemName;
  final String? message;

  bool get needsConfirmation => status == 'PENDING' || status == 'CLAIMED';

  @override
  List<Object?> get props =>
      [id, giverName, method, status, amountExpected, amountReceived];
}

final class OpsGiftTransaction extends Equatable {
  const OpsGiftTransaction({
    required this.id,
    required this.status,
    required this.amount,
    required this.content,
    required this.gateway,
  });

  factory OpsGiftTransaction.fromJson(Map<String, dynamic> json) {
    return OpsGiftTransaction(
      id: (json['id'] ?? '').toString(),
      status: (json['status'] ?? 'UNMATCHED').toString(),
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      content: (json['content'] ?? '').toString(),
      gateway: (json['gateway'] ?? '').toString(),
    );
  }

  final String id;
  final String status;
  final int amount;
  final String content;
  final String gateway;

  @override
  List<Object?> get props => [id, status, amount, content, gateway];
}

final class OpsFinalizationPreview extends Equatable {
  const OpsFinalizationPreview({
    required this.receptionId,
    required this.name,
    required this.version,
    required this.pendingRsvpChangeRequests,
    required this.pendingArrivalRecords,
  });

  factory OpsFinalizationPreview.fromJson(Map<String, dynamic> json) {
    return OpsFinalizationPreview(
      receptionId: (json['receptionId'] ?? '').toString(),
      name: (json['name'] ?? 'Buổi tiệc').toString(),
      version: (json['version'] as num?)?.toInt() ?? 0,
      pendingRsvpChangeRequests:
          (json['pendingRsvpChangeRequests'] as num?)?.toInt() ?? 0,
      pendingArrivalRecords:
          (json['pendingArrivalRecords'] as num?)?.toInt() ?? 0,
    );
  }

  final String receptionId;
  final String name;
  final int version;
  final int pendingRsvpChangeRequests;
  final int pendingArrivalRecords;

  @override
  List<Object?> get props => [
        receptionId,
        name,
        version,
        pendingRsvpChangeRequests,
        pendingArrivalRecords,
      ];
}

final class OpsPostReceptionSummary extends Equatable {
  const OpsPostReceptionSummary({
    required this.receptionName,
    required this.status,
    required this.invitedPlaces,
    required this.rsvpConfirmedPlaces,
    required this.actualEnteredTotal,
    required this.configuredTables,
    required this.reserveTables,
    required this.openReserveTables,
    required this.extraEmergencyReserveTables,
    required this.emergencyReasons,
  });

  factory OpsPostReceptionSummary.fromJson(Map<String, dynamic> json) {
    final header = json['header'] is Map<String, dynamic>
        ? json['header'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final overview = json['overview'] is Map<String, dynamic>
        ? json['overview'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final seating = json['seating'] is Map<String, dynamic>
        ? json['seating'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final rawTables = seating['tables'] is List
        ? seating['tables'] as List
        : const <dynamic>[];
    final reasons = rawTables
        .whereType<Map<String, dynamic>>()
        .where((t) => t['isExtraEmergency'] == true)
        .map((t) =>
            '${t['name'] ?? 'DP'}: ${(t['emergencyReserveReason'] ?? 'Phát sinh khẩn cấp')} (${t['checkedIn'] ?? 0}/${t['capacity'] ?? 10})')
        .toList();

    return OpsPostReceptionSummary(
      receptionName: (header['name'] ?? 'Buổi tiệc').toString(),
      status: (header['status'] ?? 'ACTIVE').toString(),
      invitedPlaces: (overview['invitedPlaces'] as num?)?.toInt() ?? 0,
      rsvpConfirmedPlaces:
          (overview['rsvpConfirmedPlaces'] as num?)?.toInt() ?? 0,
      actualEnteredTotal:
          (overview['actualEnteredTotal'] as num?)?.toInt() ?? 0,
      configuredTables: (seating['configuredTables'] as num?)?.toInt() ?? 0,
      reserveTables: (seating['reserveTables'] as num?)?.toInt() ?? 0,
      openReserveTables: (seating['openReserveTables'] as num?)?.toInt() ?? 0,
      extraEmergencyReserveTables:
          (seating['extraEmergencyReserveTables'] as num?)?.toInt() ?? 0,
      emergencyReasons: reasons,
    );
  }

  final String receptionName;
  final String status;
  final int invitedPlaces;
  final int rsvpConfirmedPlaces;
  final int actualEnteredTotal;
  final int configuredTables;
  final int reserveTables;
  final int openReserveTables;
  final int extraEmergencyReserveTables;
  final List<String> emergencyReasons;

  int get committedReserveTables =>
      (reserveTables - extraEmergencyReserveTables).clamp(0, reserveTables);
  int get openCommittedReserveTables =>
      (openReserveTables - extraEmergencyReserveTables)
          .clamp(0, openReserveTables);

  @override
  List<Object?> get props => [
        receptionName,
        status,
        invitedPlaces,
        actualEnteredTotal,
        configuredTables,
        reserveTables,
        openReserveTables,
        extraEmergencyReserveTables,
      ];
}

final class OpsCoHostMember extends Equatable {
  const OpsCoHostMember({
    required this.userId,
    required this.email,
    required this.fullName,
    required this.status,
    required this.permissions,
  });

  factory OpsCoHostMember.fromJson(Map<String, dynamic> json) {
    final rawPerms = json['permissions'] is List
        ? json['permissions'] as List
        : const <dynamic>[];
    return OpsCoHostMember(
      userId: (json['userId'] ?? json['id'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      fullName: (json['fullName'] ?? json['email'] ?? 'Đồng tổ chức').toString(),
      status: (json['status'] ?? 'ACTIVE').toString(),
      permissions: rawPerms.map((e) => e.toString()).toList(),
    );
  }

  final String userId;
  final String email;
  final String fullName;
  final String status;
  final List<String> permissions;

  @override
  List<Object?> get props => [userId, email, fullName, status, permissions];
}

final class OpsCoHostInvitation extends Equatable {
  const OpsCoHostInvitation({
    required this.id,
    required this.email,
    required this.status,
    required this.weddingTitle,
    required this.permissions,
  });

  factory OpsCoHostInvitation.fromJson(Map<String, dynamic> json) {
    final rawGrants =
        json['grants'] is List ? json['grants'] as List : const <dynamic>[];
    return OpsCoHostInvitation(
      id: (json['id'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      status: (json['status'] ?? 'PENDING').toString(),
      weddingTitle: (json['weddingTitle'] ?? 'Đám cưới').toString(),
      permissions: rawGrants
          .whereType<Map<String, dynamic>>()
          .map((g) => (g['permission'] ?? '').toString())
          .where((p) => p.isNotEmpty)
          .toList(),
    );
  }

  final String id;
  final String email;
  final String status;
  final String weddingTitle;
  final List<String> permissions;

  @override
  List<Object?> get props => [id, email, status, weddingTitle, permissions];
}

final class OpsSeatingArrangePreview extends Equatable {
  const OpsSeatingArrangePreview({
    required this.sourceVersion,
    required this.sourceFingerprint,
    required this.algorithmVersion,
    required this.newlyAssignedCount,
    required this.preservedCount,
    required this.unassignedCount,
    required this.releasedCount,
    this.warnings = const [],
  });

  factory OpsSeatingArrangePreview.fromJson(Map<String, dynamic> json) {
    final rawUnassigned = json['unassigned'] is List
        ? json['unassigned'] as List
        : const <dynamic>[];
    final rawReleased = json['releasedAssignments'] is List
        ? json['releasedAssignments'] as List
        : const <dynamic>[];
    final rawWarnings = json['warnings'] is List
        ? json['warnings'] as List
        : const <dynamic>[];
    return OpsSeatingArrangePreview(
      sourceVersion: (json['sourceVersion'] as num?)?.toInt() ?? 0,
      sourceFingerprint: (json['sourceFingerprint'] ?? '').toString(),
      algorithmVersion: (json['algorithmVersion'] ?? '').toString(),
      newlyAssignedCount: (json['newlyAssignedCount'] as num?)?.toInt() ?? 0,
      preservedCount: (json['preservedCount'] as num?)?.toInt() ?? 0,
      unassignedCount: rawUnassigned.length,
      releasedCount: rawReleased.length,
      warnings: rawWarnings.map((w) => w.toString()).toList(),
    );
  }

  final int sourceVersion;
  final String sourceFingerprint;
  final String algorithmVersion;
  final int newlyAssignedCount;
  final int preservedCount;
  final int unassignedCount;
  final int releasedCount;
  final List<String> warnings;

  @override
  List<Object?> get props => [
        sourceVersion,
        sourceFingerprint,
        algorithmVersion,
        newlyAssignedCount,
        preservedCount,
        unassignedCount,
        releasedCount,
        warnings,
      ];
}

final class OpsRsvpSideStat extends Equatable {
  const OpsRsvpSideStat({
    required this.side,
    required this.invited,
    required this.responded,
    required this.expected,
  });

  factory OpsRsvpSideStat.fromJson(Map<String, dynamic> json) {
    return OpsRsvpSideStat(
      side: (json['side'] ?? '').toString(),
      invited: (json['invited'] as num?)?.toInt() ?? 0,
      responded: (json['responded'] as num?)?.toInt() ?? 0,
      expected: (json['expected'] as num?)?.toInt() ?? 0,
    );
  }

  final String side;
  final int invited;
  final int responded;
  final int expected;

  @override
  List<Object?> get props => [side, invited, responded, expected];
}

final class OpsRsvpDashboard extends Equatable {
  const OpsRsvpDashboard({
    required this.invited,
    required this.attending,
    required this.maybe,
    required this.declined,
    required this.notResponded,
    required this.responseRate,
    required this.expectedPeople,
    required this.companions,
    required this.maybePeople,
    required this.lockedGuests,
    required this.needsActionCount,
    this.bySide = const [],
  });

  factory OpsRsvpDashboard.fromJson(Map<String, dynamic> json) {
    final inv = json['invitations'] is Map<String, dynamic>
        ? json['invitations'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final ppl = json['people'] is Map<String, dynamic>
        ? json['people'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final act = json['needsAction'] is Map<String, dynamic>
        ? json['needsAction'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final rawSides =
        json['bySide'] is List ? json['bySide'] as List : const <dynamic>[];
    return OpsRsvpDashboard(
      invited: (inv['invited'] as num?)?.toInt() ?? 0,
      attending: (inv['attending'] as num?)?.toInt() ?? 0,
      maybe: (inv['maybe'] as num?)?.toInt() ?? 0,
      declined: (inv['declined'] as num?)?.toInt() ?? 0,
      notResponded: (inv['notResponded'] as num?)?.toInt() ?? 0,
      responseRate: (inv['responseRate'] as num?)?.toDouble() ?? 0,
      expectedPeople: (ppl['expected'] as num?)?.toInt() ?? 0,
      companions: (ppl['companions'] as num?)?.toInt() ?? 0,
      maybePeople: (ppl['maybe'] as num?)?.toInt() ?? 0,
      lockedGuests: (json['lockedGuests'] as num?)?.toInt() ?? 0,
      needsActionCount: (act['invitations'] as num?)?.toInt() ?? 0,
      bySide: rawSides
          .whereType<Map<String, dynamic>>()
          .map(OpsRsvpSideStat.fromJson)
          .toList(),
    );
  }

  final int invited;
  final int attending;
  final int maybe;
  final int declined;
  final int notResponded;
  final double responseRate;
  final int expectedPeople;
  final int companions;
  final int maybePeople;
  final int lockedGuests;
  final int needsActionCount;
  final List<OpsRsvpSideStat> bySide;

  bool get allLocked => invited > 0 && lockedGuests >= invited;

  @override
  List<Object?> get props => [
        invited,
        attending,
        maybe,
        declined,
        notResponded,
        responseRate,
        expectedPeople,
        companions,
        maybePeople,
        lockedGuests,
        needsActionCount,
        bySide,
      ];
}

final class OpsRsvpReminderSummary extends Equatable {
  const OpsRsvpReminderSummary({
    required this.notResponded,
    required this.canRemindNow,
    required this.autoEnabled,
    required this.sentCount,
    required this.pendingCount,
    required this.failedCount,
    this.emailConfigured = true,
  });

  factory OpsRsvpReminderSummary.fromJson(Map<String, dynamic> json) {
    final counts = json['counts'] is Map<String, dynamic>
        ? json['counts'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return OpsRsvpReminderSummary(
      notResponded: (json['notResponded'] as num?)?.toInt() ?? 0,
      canRemindNow: (json['canRemindNow'] as num?)?.toInt() ?? 0,
      autoEnabled: json['autoEnabled'] == true,
      sentCount: (counts['sent'] as num?)?.toInt() ?? 0,
      pendingCount: (counts['pending'] as num?)?.toInt() ?? 0,
      failedCount: (counts['failed'] as num?)?.toInt() ?? 0,
      emailConfigured: json['emailConfigured'] != false,
    );
  }

  final int notResponded;
  final int canRemindNow;
  final bool autoEnabled;
  final int sentCount;
  final int pendingCount;
  final int failedCount;
  final bool emailConfigured;

  @override
  List<Object?> get props => [
        notResponded,
        canRemindNow,
        autoEnabled,
        sentCount,
        pendingCount,
        failedCount,
        emailConfigured,
      ];
}

final class OpsThankYouTemplate extends Equatable {
  const OpsThankYouTemplate({
    required this.id,
    required this.title,
    required this.status,
    required this.tone,
    this.content,
  });

  factory OpsThankYouTemplate.fromJson(Map<String, dynamic> json) {
    return OpsThankYouTemplate(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? json['tone'] ?? 'Mẫu thiệp cảm ơn').toString(),
      status: (json['status'] ?? 'DRAFT').toString(),
      tone: (json['tone'] ?? '').toString(),
      content: (json['content'] ?? json['body']) as String?,
    );
  }

  final String id;
  final String title;
  final String status;
  final String tone;
  final String? content;

  bool get isApproved => status.toUpperCase() == 'APPROVED';

  @override
  List<Object?> get props => [id, title, status, tone, content];
}

final class OpsThankYouRecipient extends Equatable {
  const OpsThankYouRecipient({
    required this.guestId,
    required this.name,
    this.email,
    this.phone,
    this.attended = false,
    this.hasGift = false,
    this.alreadySent = false,
  });

  factory OpsThankYouRecipient.fromJson(Map<String, dynamic> json) {
    return OpsThankYouRecipient(
      guestId: (json['guestId'] ?? json['id'] ?? '').toString(),
      name: (json['recipientName'] ?? json['guestName'] ?? json['name'] ?? 'Khách mời')
          .toString(),
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      attended: json['attended'] == true || json['checkedIn'] == true,
      hasGift: json['hasGift'] == true || ((json['giftAmount'] as num?) ?? 0) > 0,
      alreadySent: json['alreadySent'] == true || json['sentAt'] != null,
    );
  }

  final String guestId;
  final String name;
  final String? email;
  final String? phone;
  final bool attended;
  final bool hasGift;
  final bool alreadySent;

  @override
  List<Object?> get props =>
      [guestId, name, email, phone, attended, hasGift, alreadySent];
}

final class OpsThankYouBatch extends Equatable {
  const OpsThankYouBatch({
    required this.id,
    required this.status,
    required this.totalCount,
    required this.sentCount,
    required this.failedCount,
    required this.pendingCount,
    this.createdAt,
  });

  factory OpsThankYouBatch.fromJson(Map<String, dynamic> json) {
    return OpsThankYouBatch(
      id: (json['id'] ?? '').toString(),
      status: (json['status'] ?? 'PENDING').toString(),
      totalCount: (json['totalCount'] as num?)?.toInt() ?? 0,
      sentCount: (json['sentCount'] as num?)?.toInt() ?? 0,
      failedCount: (json['failedCount'] as num?)?.toInt() ?? 0,
      pendingCount: (json['pendingCount'] as num?)?.toInt() ?? 0,
      createdAt: json['createdAt'] as String?,
    );
  }

  final String id;
  final String status;
  final int totalCount;
  final int sentCount;
  final int failedCount;
  final int pendingCount;
  final String? createdAt;

  @override
  List<Object?> get props =>
      [id, status, totalCount, sentCount, failedCount, pendingCount, createdAt];
}
