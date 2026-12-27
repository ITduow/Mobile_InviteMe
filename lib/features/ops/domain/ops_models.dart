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

final class OpsArrivalPage extends Equatable {
  const OpsArrivalPage({
    required this.items,
    required this.reserveTables,
    required this.isReceiving,
    required this.actualEntered,
    required this.waitingPeople,
    this.walkInRoom,
  });

  factory OpsArrivalPage.fromJson(Map<String, dynamic> json) {
    final rawItems =
        json['items'] is List ? json['items'] as List : const <dynamic>[];
    final rawReserves = json['reserveTables'] is List
        ? json['reserveTables'] as List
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
      isReceiving: json['isReceiving'] == true,
      actualEntered: (summary['actualEntered'] as num?)?.toInt() ?? 0,
      waitingPeople: (summary['waitingPeople'] as num?)?.toInt() ?? 0,
      walkInRoom: (json['walkInRoom'] as num?)?.toInt(),
    );
  }

  final List<OpsArrivalItem> items;
  final List<OpsReserveTable> reserveTables;
  final bool isReceiving;
  final int actualEntered;
  final int waitingPeople;
  final int? walkInRoom;

  bool get hasUnopenedReserve => reserveTables.any((t) => !t.isOpen);

  @override
  List<Object?> get props => [
        items,
        reserveTables,
        isReceiving,
        actualEntered,
        waitingPeople,
        walkInRoom,
      ];
}

final class OpsSeatingTable extends Equatable {
  const OpsSeatingTable({
    required this.id,
    required this.name,
    required this.capacity,
    this.side,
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
    required this.seatNumber,
    required this.name,
    required this.checkedIn,
    required this.isWalkIn,
    this.isDeclined = false,
  });

  final int seatNumber;
  final String name;
  final bool checkedIn;
  final bool isWalkIn;
  final bool isDeclined;

  @override
  List<Object?> get props => [seatNumber, name, checkedIn, isWalkIn, isDeclined];
}

final class OpsSeatingPlan extends Equatable {
  const OpsSeatingPlan({
    required this.version,
    required this.tables,
    required this.totalAssigned,
    required this.totalArrived,
    required this.arrivedUnseatedCount,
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
        isReserve: t['isReserve'] == true,
        isOpen: t['reserveOpenedAt'] != null,
        isExtraEmergency: t['isExtraEmergency'] == true,
        assignedCount: guests.length,
        arrivedCount: arrived,
        guests: guests,
      );
    }).toList();

    final arrivedUnseated = placeById.entries
        .where((e) =>
            e.value['isCheckedIn'] == true && !assignedPlaceIds.contains(e.key))
        .length;

    return OpsSeatingPlan(
      version: version,
      tables: tables,
      totalAssigned: totalAssigned,
      totalArrived: totalArrived,
      arrivedUnseatedCount: arrivedUnseated,
    );
  }

  final int version;
  final List<OpsSeatingTable> tables;
  final int totalAssigned;
  final int totalArrived;
  final int arrivedUnseatedCount;

  @override
  List<Object?> get props => [
        version,
        tables,
        totalAssigned,
        totalArrived,
        arrivedUnseatedCount,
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
  });

  factory OpsNotificationItem.fromJson(Map<String, dynamic> json) {
    return OpsNotificationItem(
      id: (json['id'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      title: (json['title'] ?? 'Thông báo').toString(),
      message: (json['message'] ?? json['body'] ?? '').toString(),
      isRead: json['readAt'] != null || json['isRead'] == true,
      createdAt: (json['createdAt'] ?? '').toString(),
    );
  }

  final String id;
  final String type;
  final String title;
  final String message;
  final bool isRead;
  final String createdAt;

  @override
  List<Object?> get props => [id, type, title, isRead, createdAt];
}
