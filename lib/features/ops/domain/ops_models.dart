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
  final String rsvpStatus;
  final bool checkedIn;
  final bool eligible;

  @override
  List<Object?> get props => [
        placeId,
        position,
        personName,
        tableName,
        seatNumber,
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

  bool get isReady =>
      assignedCount > 0 && (arrivedCount / assignedCount) >= 0.8;

  @override
  List<Object?> get props => [
        id,
        name,
        capacity,
        side,
        isReserve,
        isOpen,
        assignedCount,
        arrivedCount,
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
  });

  final String? placeId;
  final String? guestId;
  final int seatNumber;
  final String name;
  final bool checkedIn;
  final bool isWalkIn;
  final bool isDeclined;

  @override
  List<Object?> get props =>
      [placeId, guestId, seatNumber, name, checkedIn, isWalkIn, isDeclined];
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

final class OpsSeatingPlan extends Equatable {
  const OpsSeatingPlan({
    required this.version,
    required this.tables,
    required this.totalAssigned,
    required this.totalArrived,
    required this.arrivedUnseatedCount,
    this.unseatedArrived = const [],
    this.brideTablesPerRow = 2,
    this.groomTablesPerRow = 2,
  });

  factory OpsSeatingPlan.fromJson(Map<String, dynamic> json) {
    final version = (json['version'] as num?)?.toInt() ?? 0;
    final rawTables =
        json['tables'] is List ? json['tables'] as List : const <dynamic>[];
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

    final placeById = <String, Map<String, dynamic>>{};
    for (final p in rawPlaces.whereType<Map<String, dynamic>>()) {
      placeById[(p['id'] ?? '').toString()] = p;
    }

    final assignedPlaceIds = <String>{};
    final seatedByTable = <String, List<OpsSeatedGuest>>{};
    for (final a in rawAssignments.whereType<Map<String, dynamic>>()) {
      final placeId = (a['placeId'] ?? '').toString();
      final tableId = (a['tableId'] ?? '').toString();
      final seatNum = (a['seatNumber'] as num?)?.toInt() ?? 0;
      assignedPlaceIds.add(placeId);
      final place = placeById[placeId];
      final person = place?['person'] is Map<String, dynamic>
          ? place!['person'] as Map<String, dynamic>
          : null;
      final name = (person?['fullName'] ?? 'Suất chưa có tên').toString();
      final checkedIn = place?['isCheckedIn'] == true;
      final declined = place?['isDeclined'] == true ||
          person?['attendanceStatus'] == 'DECLINED';
      seatedByTable.putIfAbsent(tableId, () => []).add(
            OpsSeatedGuest(
              placeId: placeId.isNotEmpty ? placeId : null,
              guestId: place?['guestId']?.toString(),
              seatNumber: seatNum,
              name: name,
              checkedIn: checkedIn,
              isWalkIn: false,
              isDeclined: declined,
            ),
          );
    }

    for (final w in rawArrivals.whereType<Map<String, dynamic>>()) {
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

    return OpsSeatingPlan(
      version: version,
      tables: tables,
      totalAssigned: totalAssigned,
      totalArrived: totalArrived,
      arrivedUnseatedCount: unseated.length,
      unseatedArrived: unseated,
      brideTablesPerRow:
          (json['brideTablesPerRow'] as num?)?.toInt().clamp(1, 4) ?? 2,
      groomTablesPerRow:
          (json['groomTablesPerRow'] as num?)?.toInt().clamp(1, 4) ?? 2,
    );
  }

  final int version;
  final List<OpsSeatingTable> tables;
  final int totalAssigned;
  final int totalArrived;
  final int arrivedUnseatedCount;
  final List<OpsUnseatedArrived> unseatedArrived;
  final int brideTablesPerRow;
  final int groomTablesPerRow;

  @override
  List<Object?> get props => [
        version,
        tables,
        totalAssigned,
        totalArrived,
        arrivedUnseatedCount,
        unseatedArrived,
        brideTablesPerRow,
        groomTablesPerRow,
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
