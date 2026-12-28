import 'package:dio/dio.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/error/error_mapper.dart';
import '../../../core/offline/offline_queue_service.dart';
import '../domain/ops_models.dart';

final class OpsRepository {
  const OpsRepository(this._dio);

  final Dio _dio;

  Future<OpsSeatLookupResult> lookupByCode({
    required String weddingId,
    String? receptionId,
    required String code,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.seatLookup(weddingId, receptionId),
        queryParameters: {'code': code},
      );
      return OpsSeatLookupResult.fromJson(
        response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<List<OpsSearchGuest>> searchGuests({
    required String weddingId,
    String? receptionId,
    required String query,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.receptionSearch(weddingId, receptionId),
        queryParameters: {'q': query},
      );
      final list =
          response.data is List ? response.data as List : const <dynamic>[];
      return list
          .whereType<Map<String, dynamic>>()
          .map(OpsSearchGuest.fromJson)
          .toList();
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<OpsSeatLookupResult> lookupByGuestId({
    required String weddingId,
    String? receptionId,
    required String guestId,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.planningGuestDetail(weddingId, receptionId, guestId),
      );
      final data = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      final rawPlaces =
          data['places'] is List ? data['places'] as List : const <dynamic>[];
      final places = rawPlaces.whereType<Map<String, dynamic>>().map((p) {
        final person = p['person'] is Map<String, dynamic>
            ? p['person'] as Map<String, dynamic>
            : null;
        final seat = p['seat'] is Map<String, dynamic>
            ? p['seat'] as Map<String, dynamic>
            : null;
        final status = (person?['attendanceStatus'] ??
                p['rsvpStatus'] ??
                p['status'] ??
                'PENDING')
            .toString();
        return OpsLookupPlace(
          placeId: (p['id'] ?? p['placeId'] ?? '').toString(),
          position: (p['position'] as num?)?.toInt() ?? 1,
          personName:
              (person?['fullName'] ?? p['personName'] ?? p['fullName']) as String?,
          tableName:
              (seat?['tableName'] ?? p['tableName'] ?? p['table']) as String?,
          seatNumber:
              ((seat?['seatNumber'] ?? p['seatNumber']) as num?)?.toInt(),
          rsvpStatus: status,
          checkedIn: p['isCheckedIn'] == true || p['checkedIn'] == true,
          eligible: status != 'DECLINED',
        );
      }).toList();
      return OpsSeatLookupResult(
        guestId: (data['id'] ?? guestId).toString(),
        recipientName: (data['recipientName'] ?? 'Khách mời').toString(),
        honorific: data['honorific'] as String?,
        places: places,
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<void> voidCheckIn({
    required String weddingId,
    String? receptionId,
    required String placeId,
    required String reason,
  }) async {
    try {
      await _dio.post<Object?>(
        ApiEndpoints.voidCheckIn(weddingId, receptionId, placeId),
        data: {'reason': reason.trim()},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<OpsSeatingPlan> movePlacesToTable({
    required String weddingId,
    String? receptionId,
    required int expectedVersion,
    required List<String> placeIds,
    required String tableId,
  }) async {
    try {
      final response = await _dio.patch<Object?>(
        ApiEndpoints.seatingPlan(weddingId, receptionId),
        data: {
          'expectedVersion': expectedVersion,
          'action': 'MOVE_PLACES',
          'placeIds': placeIds,
          'tableId': tableId,
        },
      );
      return OpsSeatingPlan.fromJson(
        response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<void> checkInPlaces({
    required String weddingId,
    String? receptionId,
    required String guestId,
    required List<String> placeIds,
  }) async {
    try {
      await _dio.post<Object?>(
        ApiEndpoints.checkIns(weddingId, receptionId),
        data: {
          'guestId': guestId,
          'placeIds': placeIds,
        },
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<OpsArrivalPage> listArrivals({
    required String weddingId,
    String? receptionId,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.arrivals(weddingId, receptionId),
        queryParameters: const {'page': 1},
      );
      return OpsArrivalPage.fromJson(
        response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<void> recordWalkIn({
    required String weddingId,
    String? receptionId,
    required String clientId,
    required String guestName,
    required int peopleCount,
  }) async {
    try {
      await _dio.post<Object?>(
        ApiEndpoints.arrivals(weddingId, receptionId),
        data: {
          'id': clientId,
          'guestName': guestName,
          'peopleCount': peopleCount,
        },
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<void> openReserveTable({
    required String weddingId,
    String? receptionId,
    required String tableId,
  }) async {
    try {
      await _dio.post<Object?>(
        ApiEndpoints.openReserveTable(weddingId, receptionId, tableId),
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<OpsSeatingPlan> getSeatingPlan({
    required String weddingId,
    String? receptionId,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.seatingPlan(weddingId, receptionId),
      );
      return OpsSeatingPlan.fromJson(
        response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<OpsSeatingPlan> addEmergencyReserveTable({
    required String weddingId,
    String? receptionId,
    required int expectedVersion,
    required int capacity,
    required String reason,
  }) async {
    try {
      final response = await _dio.patch<Object?>(
        ApiEndpoints.seatingPlan(weddingId, receptionId),
        data: {
          'expectedVersion': expectedVersion,
          'action': 'ADD_RESERVE_TABLE',
          'tableCount': 1,
          'capacity': capacity,
          'openImmediately': true,
          'reason': reason,
        },
      );
      return OpsSeatingPlan.fromJson(
        response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<OpsSeatingPlan> deleteEmptyReserveTable({
    required String weddingId,
    String? receptionId,
    required int expectedVersion,
    required String tableId,
  }) async {
    try {
      final response = await _dio.patch<Object?>(
        ApiEndpoints.seatingPlan(weddingId, receptionId),
        data: {
          'expectedVersion': expectedVersion,
          'action': 'DELETE_TABLE',
          'tableId': tableId,
        },
      );
      return OpsSeatingPlan.fromJson(
        response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<void> recordGift({
    required String weddingId,
    String? receptionId,
    required String giverName,
    required String method,
    int? amountVnd,
    String? itemName,
    String? note,
    String? idempotencyKey,
  }) async {
    try {
      await _dio.post<Object?>(
        ApiEndpoints.gifts(weddingId, receptionId),
        data: {
          'giverName': giverName,
          'method': method,
          if (amountVnd != null && amountVnd > 0) 'amount': amountVnd,
          if (itemName != null && itemName.trim().isNotEmpty)
            'itemName': itemName.trim(),
          if (note != null && note.trim().isNotEmpty) 'message': note.trim(),
          'fromDesk': true,
        },
        options: Options(
          headers: {
            'Idempotency-Key': idempotencyKey ??
                'mobile_desk_gift_${DateTime.now().millisecondsSinceEpoch}',
          },
        ),
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<OpsGiftSummary> getGiftSummary(String weddingId) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.giftSummary(weddingId),
      );
      return OpsGiftSummary.fromJson(
        response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<List<OpsGiftRecord>> listGifts(String weddingId) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.weddingGifts(weddingId),
      );
      final data = response.data;
      final list = data is List
          ? data
          : data is Map<String, dynamic> && data['items'] is List
              ? data['items'] as List
              : const <dynamic>[];
      return list
          .whereType<Map<String, dynamic>>()
          .map(OpsGiftRecord.fromJson)
          .toList();
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<List<OpsGiftTransaction>> listUnmatchedTransactions(
    String weddingId,
  ) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.giftTransactions(weddingId),
        queryParameters: const {'status': 'UNMATCHED'},
      );
      final list =
          response.data is List ? response.data as List : const <dynamic>[];
      return list
          .whereType<Map<String, dynamic>>()
          .map(OpsGiftTransaction.fromJson)
          .toList();
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<void> confirmGift({
    required String weddingId,
    required String giftId,
    int? amountVnd,
  }) async {
    try {
      await _dio.post<Object?>(
        ApiEndpoints.confirmGift(weddingId, giftId),
        data: amountVnd != null && amountVnd > 0
            ? {'amount': amountVnd}
            : const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<void> assignGiftTransaction({
    required String weddingId,
    required String transactionId,
    required String giverName,
  }) async {
    try {
      await _dio.post<Object?>(
        ApiEndpoints.assignGiftTransaction(weddingId, transactionId),
        data: {'giverName': giverName.trim()},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<void> assignArrivalTable({
    required String weddingId,
    String? receptionId,
    required String arrivalId,
    required int expectedVersion,
    required String tableId,
    bool releaseDeclinedSeats = false,
  }) async {
    try {
      await _dio.put<Object?>(
        ApiEndpoints.assignArrivalTable(weddingId, receptionId, arrivalId),
        data: {
          'expectedVersion': expectedVersion,
          'tableId': tableId,
          'releaseDeclinedSeats': releaseDeclinedSeats,
        },
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<OpsSeatingPlan> swapPlaces({
    required String weddingId,
    String? receptionId,
    required int expectedVersion,
    required String firstPlaceId,
    required String secondPlaceId,
  }) async {
    try {
      final response = await _dio.patch<Object?>(
        ApiEndpoints.seatingPlan(weddingId, receptionId),
        data: {
          'expectedVersion': expectedVersion,
          'action': 'SWAP_PLACES',
          'placeIds': [firstPlaceId, secondPlaceId],
        },
      );
      return OpsSeatingPlan.fromJson(
        response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<OpsSeatingPlan> mergeTables({
    required String weddingId,
    String? receptionId,
    required int expectedVersion,
    required String sourceTableId,
    required String targetTableId,
    bool arrivedOnly = false,
  }) async {
    try {
      final response = await _dio.patch<Object?>(
        ApiEndpoints.seatingPlan(weddingId, receptionId),
        data: {
          'expectedVersion': expectedVersion,
          'action': 'MERGE_TABLES',
          'tableId': sourceTableId,
          'targetTableId': targetTableId,
          'arrivedOnly': arrivedOnly,
        },
      );
      return OpsSeatingPlan.fromJson(
        response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<List<OpsRsvpChangeRequest>> listRsvpRequests({
    required String weddingId,
    String? receptionId,
    String status = 'PENDING',
  }) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.rsvpRequests(weddingId, receptionId),
        queryParameters: {'status': status, 'page': 1, 'pageSize': 25},
      );
      final data = response.data;
      final list = data is Map<String, dynamic> && data['items'] is List
          ? data['items'] as List
          : const <dynamic>[];
      return list
          .whereType<Map<String, dynamic>>()
          .map(OpsRsvpChangeRequest.fromJson)
          .toList();
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<void> resolveRsvpRequest({
    required String weddingId,
    String? receptionId,
    required String requestId,
    required bool approve,
  }) async {
    try {
      final path = approve
          ? ApiEndpoints.approveRsvpRequest(weddingId, receptionId, requestId)
          : ApiEndpoints.rejectRsvpRequest(weddingId, receptionId, requestId);
      await _dio.post<Object?>(path);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<OpsFinalizationPreview> getFinalizationPreview({
    required String weddingId,
    required String receptionId,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.finalizationPreview(weddingId, receptionId),
      );
      return OpsFinalizationPreview.fromJson(
        response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<void> finalizeReception({
    required String weddingId,
    required String receptionId,
    required int expectedVersion,
  }) async {
    try {
      await _dio.post<Object?>(
        ApiEndpoints.finalizeReception(weddingId, receptionId),
        data: {'expectedVersion': expectedVersion},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<OpsPostReceptionSummary> getPostReceptionSummary({
    required String weddingId,
    required String receptionId,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.receptionSummary(weddingId, receptionId),
      );
      return OpsPostReceptionSummary.fromJson(
        response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<List<OpsCoHostMember>> listCoHosts(String weddingId) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.coHosts(weddingId),
      );
      final list =
          response.data is List ? response.data as List : const <dynamic>[];
      return list
          .whereType<Map<String, dynamic>>()
          .map(OpsCoHostMember.fromJson)
          .toList();
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<void> revokeCoHost({
    required String weddingId,
    required String coHostUserId,
  }) async {
    try {
      await _dio.delete<Object?>(ApiEndpoints.coHost(weddingId, coHostUserId));
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<void> inviteCoHost({
    required String weddingId,
    required String email,
    required List<String> permissions,
  }) async {
    try {
      await _dio.post<Object?>(
        ApiEndpoints.coHostInvitations(weddingId),
        data: {
          'email': email.trim(),
          'grants': permissions
              .map(
                (p) => {
                  'permission': p,
                  'weddingWide': true,
                  'groupIds': const <String>[],
                },
              )
              .toList(),
        },
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<OpsCoHostInvitation> previewCoHostInvitation(String token) async {
    try {
      final response = await _dio.post<Object?>(
        ApiEndpoints.coHostInvitationPreview,
        data: {'token': token.trim()},
      );
      return OpsCoHostInvitation.fromJson(
        response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<void> acceptCoHostInvitation(String token) async {
    try {
      await _dio.post<Object?>(
        ApiEndpoints.coHostInvitationAccept,
        data: {'token': token.trim()},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<OpsDeliverySummary> getDeliverySummary({
    required String weddingId,
    required String receptionId,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.deliverySummary(weddingId, receptionId),
      );
      return OpsDeliverySummary.fromJson(
        response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<List<OpsDeliveryGuestItem>> listDeliveryGuests({
    required String weddingId,
    String? receptionId,
    String? search,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.planningGuests(weddingId, receptionId),
        queryParameters: {
          'page': 1,
          'pageSize': 50,
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
        },
      );
      final data = response.data;
      final list = data is Map<String, dynamic> && data['items'] is List
          ? data['items'] as List
          : data is List
              ? data
              : const <dynamic>[];
      return list
          .whereType<Map<String, dynamic>>()
          .map(OpsDeliveryGuestItem.fromJson)
          .toList();
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<void> setHandDelivery({
    required String weddingId,
    required String receptionId,
    required List<String> guestIds,
    required bool delivered,
  }) async {
    try {
      await _dio.put<Object?>(
        ApiEndpoints.handDelivery(weddingId, receptionId),
        data: {
          'guestIds': guestIds,
          'delivered': delivered,
        },
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<int> getUnreadNotificationCount(String weddingId) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.unreadNotifications,
        queryParameters: {'weddingId': weddingId},
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        return (data['count'] as num?)?.toInt() ?? 0;
      }
      return 0;
    } catch (_) {
      return 0;
    }
  }

  Future<void> markNotificationRead(String notificationId) async {
    try {
      await _dio.post<Object?>(
        ApiEndpoints.markNotificationRead(notificationId),
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<void> executeOfflineOperation(OfflineOperation op) async {
    switch (op.type) {
      case OfflineOpType.checkIn:
        final placeIds = op.payload['placeIds'] is List
            ? (op.payload['placeIds'] as List)
                .map((e) => e.toString())
                .toList()
            : const <String>[];
        await checkInPlaces(
          weddingId: op.weddingId,
          receptionId: op.receptionId,
          guestId: (op.payload['guestId'] ?? '').toString(),
          placeIds: placeIds,
        );
      case OfflineOpType.walkIn:
        await recordWalkIn(
          weddingId: op.weddingId,
          receptionId: op.receptionId,
          clientId: (op.payload['clientId'] ?? op.id).toString(),
          guestName: (op.payload['guestName'] ?? 'Khách vãng lai').toString(),
          peopleCount: (op.payload['peopleCount'] as num?)?.toInt() ?? 1,
        );
      case OfflineOpType.giftDesk:
        await recordGift(
          weddingId: op.weddingId,
          receptionId: op.receptionId,
          giverName: (op.payload['giverName'] ?? '').toString(),
          method: (op.payload['method'] ?? 'CASH').toString(),
          amountVnd: (op.payload['amountVnd'] as num?)?.toInt(),
          itemName: op.payload['itemName'] as String?,
          note: op.payload['note'] as String?,
          idempotencyKey: op.id,
        );
    }
  }

  Future<List<OpsNotificationItem>> listNotifications(String weddingId) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.notifications,
        queryParameters: {'weddingId': weddingId, 'page': 1, 'pageSize': 30},
      );
      final data = response.data;
      final list = data is Map<String, dynamic> && data['items'] is List
          ? data['items'] as List
          : const <dynamic>[];
      return list
          .whereType<Map<String, dynamic>>()
          .map(OpsNotificationItem.fromJson)
          .toList();
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<void> startReception({
    required String weddingId,
    required String receptionId,
  }) async {
    try {
      await _dio.post<Object?>(
        ApiEndpoints.startReception(weddingId, receptionId),
        data: const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<void> setSeatingPublished({
    required String weddingId,
    String? receptionId,
    required bool publish,
  }) async {
    try {
      final path = ApiEndpoints.seatingPublish(weddingId, receptionId);
      if (publish) {
        await _dio.post<Object?>(path);
      } else {
        await _dio.delete<Object?>(path);
      }
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }
}
