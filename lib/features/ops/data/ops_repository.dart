import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/constants/storage_keys.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/error/error_mapper.dart';
import '../../../core/offline/offline_queue_service.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../guest/domain/entities/guest_models.dart';
import '../domain/ops_models.dart';

final class OpsRepository {
  const OpsRepository(this._dio, [this._localStorage]);

  final Dio _dio;
  final LocalStorageService? _localStorage;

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
    int? seatNumber,
    List<String>? releasePlaceIds,
  }) async {
    try {
      final response = await _dio.patch<Object?>(
        ApiEndpoints.seatingPlan(weddingId, receptionId),
        data: {
          'expectedVersion': expectedVersion,
          'action': 'MOVE_PLACES',
          'placeIds': placeIds,
          'tableId': tableId,
          if (seatNumber != null && seatNumber > 0) 'seatNumber': seatNumber,
          if (releasePlaceIds != null && releasePlaceIds.isNotEmpty)
            'releasePlaceIds': releasePlaceIds,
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

  Future<OpsSeatingPlan> unassignPlaces({
    required String weddingId,
    String? receptionId,
    required int expectedVersion,
    required List<String> placeIds,
  }) async {
    try {
      final response = await _dio.patch<Object?>(
        ApiEndpoints.seatingPlan(weddingId, receptionId),
        data: {
          'expectedVersion': expectedVersion,
          'action': 'MOVE_PLACES',
          'placeIds': placeIds,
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

  Future<void> releaseGuestSeats({
    required String weddingId,
    String? receptionId,
    required String guestId,
    required List<String> placeIds,
  }) async {
    try {
      await _dio.post<Object?>(
        ApiEndpoints.releaseGuestSeats(weddingId, receptionId, guestId),
        data: {'placeIds': placeIds},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<OpsWalkInResult> addWalkInOrCompanion({
    required String weddingId,
    String? receptionId,
    String? guestId,
    String? recipientName,
    required int people,
    List<String>? names,
    bool confirmDifferentPerson = false,
    String? idempotencyKey,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        ApiEndpoints.walkIns(weddingId, receptionId),
        data: {
          if (guestId != null && guestId.isNotEmpty) 'guestId': guestId,
          if (recipientName != null && recipientName.trim().isNotEmpty)
            'recipientName': recipientName.trim(),
          'people': people,
          if (names != null && names.isNotEmpty) 'names': names,
          'confirmDifferentPerson': confirmDifferentPerson,
        },
        options: Options(
          headers: {
            'Idempotency-Key': idempotencyKey ??
                'mobile_walkin_${DateTime.now().millisecondsSinceEpoch}',
          },
        ),
      );
      return OpsWalkInResult.fromJson(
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
    final suffix = '${weddingId}_${receptionId ?? 'default'}';
    final cacheKey = '${StorageKeys.opsSeatingCachePrefix}$suffix';
    final tsKey = '${StorageKeys.opsSeatingCacheTsPrefix}$suffix';
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.seatingPlan(weddingId, receptionId),
      );
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      if (map.isNotEmpty) {
        await _localStorage?.setString(cacheKey, jsonEncode(map));
        await _localStorage?.setString(
          tsKey,
          DateTime.now().toIso8601String(),
        );
      }
      return OpsSeatingPlan.fromJson(map);
    } catch (error) {
      final failure = ErrorMapper.map(error);
      if (failure is NetworkFailure) {
        final cachedRaw = _localStorage?.getString(cacheKey);
        if (cachedRaw != null && cachedRaw.isNotEmpty) {
          try {
            final decoded = jsonDecode(cachedRaw);
            if (decoded is Map<String, dynamic>) {
              final tsRaw = _localStorage?.getString(tsKey);
              return OpsSeatingPlan.fromJson(
                decoded,
                isOfflineFallback: true,
                cachedAt: tsRaw != null ? DateTime.tryParse(tsRaw) : null,
              );
            }
          } catch (_) {
            // Fall through to mapped error.
          }
        }
      }
      throw failure;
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

  Future<OpsSeatingPlan> createTable({
    required String weddingId,
    String? receptionId,
    required int expectedVersion,
    required String name,
    required int capacity,
    String? side,
  }) async {
    try {
      final normalizedSide = side?.trim().toUpperCase();
      final response = await _dio.patch<Object?>(
        ApiEndpoints.seatingPlan(weddingId, receptionId),
        data: {
          'expectedVersion': expectedVersion,
          'action': 'CREATE_TABLE',
          'name': name.trim(),
          'capacity': capacity.clamp(1, 20),
          if (normalizedSide == 'BRIDE' || normalizedSide == 'GROOM')
            'side': normalizedSide,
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

  Future<OpsSeatingPlan> updateTable({
    required String weddingId,
    String? receptionId,
    required int expectedVersion,
    required String tableId,
    required String name,
    required int capacity,
    String? side,
  }) async {
    try {
      final normalizedSide = side?.trim().toUpperCase();
      final response = await _dio.patch<Object?>(
        ApiEndpoints.seatingPlan(weddingId, receptionId),
        data: {
          'expectedVersion': expectedVersion,
          'action': 'UPDATE_TABLE',
          'tableId': tableId,
          'name': name.trim(),
          'capacity': capacity.clamp(1, 20),
          'side': (normalizedSide == 'BRIDE' || normalizedSide == 'GROOM')
              ? normalizedSide
              : 'UNSPECIFIED',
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

  Future<OpsSeatingPlan> deleteTable({
    required String weddingId,
    String? receptionId,
    required int expectedVersion,
    required String tableId,
  }) {
    return deleteEmptyReserveTable(
      weddingId: weddingId,
      receptionId: receptionId,
      expectedVersion: expectedVersion,
      tableId: tableId,
    );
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

  Future<OpsSeatingPlan> updateCanvasLayout({
    required String weddingId,
    String? receptionId,
    required int expectedVersion,
    required Map<String, ({double x, double y, String shape})> tables,
    OpsCanvasPoint? stage,
    List<OpsCanvasObject> objects = const [],
    String? receptionMode,
  }) async {
    try {
      final tablesPayload = <String, dynamic>{
        for (final entry in tables.entries)
          entry.key: {
            'x': entry.value.x,
            'y': entry.value.y,
            'outsideZone': false,
            'side': null,
            'shape': const {'round', 'twoSided', 'fourSided'}
                    .contains(entry.value.shape)
                ? entry.value.shape
                : 'round',
          },
      };
      final response = await _dio.patch<Object?>(
        ApiEndpoints.seatingPlan(weddingId, receptionId),
        data: {
          'expectedVersion': expectedVersion,
          'action': 'UPDATE_CANVAS_LAYOUT',
          'canvasLayout': {
            'splitZones': false,
            'tables': tablesPayload,
            'zones': const <String, dynamic>{},
            'stage': stage?.toJson(),
            'objects': objects.map((o) => o.toJson()).toList(),
            if (receptionMode == 'JOINT' ||
                receptionMode == 'BRIDE' ||
                receptionMode == 'GROOM')
              'receptionMode': receptionMode,
          },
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

  Future<OpsSeatingPlan> setReserveTables({
    required String weddingId,
    String? receptionId,
    required int expectedVersion,
    required int tableCount,
    required int capacity,
  }) async {
    try {
      final validCap = const [8, 10, 12].contains(capacity) ? capacity : 10;
      final response = await _dio.patch<Object?>(
        ApiEndpoints.seatingPlan(weddingId, receptionId),
        data: {
          'expectedVersion': expectedVersion,
          'action': 'SET_RESERVE_TABLES',
          'tableCount': tableCount.clamp(0, 100),
          'capacity': validCap,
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

  Future<OpsArrangePreview> previewArrangeSeating({
    required String weddingId,
    String? receptionId,
    required int expectedVersion,
    bool allowCrossGroupFill = false,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        ApiEndpoints.seatingArrangePreview(weddingId, receptionId),
        data: {
          'expectedVersion': expectedVersion,
          'allowCrossGroupFill': allowCrossGroupFill,
        },
      );
      return OpsArrangePreview.fromJson(
        response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<OpsSeatingPlan> applyArrangeSeating({
    required String weddingId,
    String? receptionId,
    required int expectedVersion,
    required String sourceFingerprint,
    required String algorithmVersion,
    bool allowCrossGroupFill = false,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        ApiEndpoints.seatingArrangeApply(weddingId, receptionId),
        data: {
          'expectedVersion': expectedVersion,
          'sourceFingerprint': sourceFingerprint,
          'algorithmVersion': algorithmVersion,
          'allowCrossGroupFill': allowCrossGroupFill,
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

  Future<OpsGeneratePreview> previewGenerateSeating({
    required String weddingId,
    String? receptionId,
    required int expectedVersion,
    int tableCapacity = 10,
    String receptionMode = 'JOINT',
    bool excludeDeclined = true,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        ApiEndpoints.seatingGeneratePreview(weddingId, receptionId),
        data: {
          'expectedVersion': expectedVersion,
          'tableCapacity': tableCapacity.clamp(1, 20),
          'receptionMode': receptionMode,
          'excludeDeclined': excludeDeclined,
        },
      );
      return OpsGeneratePreview.fromJson(
        response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<OpsSeatingPlan> applyGenerateSeating({
    required String weddingId,
    String? receptionId,
    required int expectedVersion,
    required String sourceFingerprint,
    required String algorithmVersion,
    int tableCapacity = 10,
    String receptionMode = 'JOINT',
    bool excludeDeclined = true,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        ApiEndpoints.seatingGenerateApply(weddingId, receptionId),
        data: {
          'expectedVersion': expectedVersion,
          'tableCapacity': tableCapacity.clamp(1, 20),
          'sourceFingerprint': sourceFingerprint,
          'algorithmVersion': algorithmVersion,
          'receptionMode': receptionMode,
          'excludeDeclined': excludeDeclined,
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

  Future<bool> getSeatingPublished({
    required String weddingId,
    String? receptionId,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.seatingPublication(weddingId, receptionId),
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        return data['published'] == true;
      }
      return false;
    } catch (_) {
      return false;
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

  Future<OpsSeatingBaselineMeta> captureSeatingBaseline({
    required String weddingId,
    String? receptionId,
    bool confirmOverwrite = false,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        ApiEndpoints.seatingBaseline(weddingId, receptionId),
        data: {'confirmOverwrite': confirmOverwrite},
      );
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      final meta = map['meta'] is Map<String, dynamic>
          ? map['meta'] as Map<String, dynamic>
          : map;
      return OpsSeatingBaselineMeta.fromJson(meta);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<OpsSeatingBaselineSnapshot?> getSeatingBaseline({
    required String weddingId,
    String? receptionId,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.seatingBaseline(weddingId, receptionId),
      );
      if (response.data is! Map<String, dynamic>) return null;
      return OpsSeatingBaselineSnapshot.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw ErrorMapper.map(e);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<OpsSeatingComparison> getSeatingComparison({
    required String weddingId,
    String? receptionId,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.seatingComparison(weddingId, receptionId),
      );
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      return OpsSeatingComparison.fromJson(map);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<GuestInvitationDetail> getResolvedInvitationPreview({
    required String weddingId,
    String? receptionId,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.invitationResolvedPreview(weddingId, receptionId),
      );
      final data = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      return GuestInvitationDetail.fromJson('host-preview', data);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<OpsSeatingArrangePreview> previewAutoArrangeSeating({
    required String weddingId,
    String? receptionId,
    required int expectedVersion,
    bool allowCrossGroupFill = false,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        ApiEndpoints.seatingArrangePreview(weddingId, receptionId),
        data: {
          'expectedVersion': expectedVersion,
          'allowCrossGroupFill': allowCrossGroupFill,
        },
      );
      return OpsSeatingArrangePreview.fromJson(
        response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<OpsSeatingPlan> applyAutoArrangeSeating({
    required String weddingId,
    String? receptionId,
    required OpsSeatingArrangePreview preview,
    bool allowCrossGroupFill = false,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        ApiEndpoints.seatingArrangeApply(weddingId, receptionId),
        data: {
          'expectedVersion': preview.sourceVersion,
          'sourceFingerprint': preview.sourceFingerprint,
          'algorithmVersion': preview.algorithmVersion,
          'allowCrossGroupFill': allowCrossGroupFill,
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

  Future<void> receiveGift({
    required String weddingId,
    required String giftId,
  }) async {
    try {
      await _dio.post<Object?>(ApiEndpoints.receiveGift(weddingId, giftId));
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<void> cancelGift({
    required String weddingId,
    required String giftId,
  }) async {
    try {
      await _dio.post<Object?>(ApiEndpoints.cancelGift(weddingId, giftId));
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<void> dismissGiftTransaction({
    required String weddingId,
    required String transactionId,
  }) async {
    try {
      await _dio.post<Object?>(
        ApiEndpoints.dismissGiftTransaction(weddingId, transactionId),
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<OpsRsvpDashboard> getRsvpDashboard({
    required String weddingId,
    String? receptionId,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.rsvpDashboard(weddingId, receptionId),
      );
      return OpsRsvpDashboard.fromJson(
        response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<int> setRsvpLocked({
    required String weddingId,
    String? receptionId,
    required bool locked,
  }) async {
    try {
      final response = await _dio.put<Object?>(
        ApiEndpoints.rsvpLocks(weddingId, receptionId),
        data: {'locked': locked},
      );
      final data = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      return (data['affected'] as num?)?.toInt() ?? 0;
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<OpsRsvpReminderSummary> getRsvpReminderSummary({
    required String weddingId,
    String? receptionId,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.rsvpReminderSummary(weddingId, receptionId),
      );
      return OpsRsvpReminderSummary.fromJson(
        response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<int> sendRsvpReminders({
    required String weddingId,
    String? receptionId,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        ApiEndpoints.rsvpReminderSend(weddingId, receptionId),
        data: const <String, dynamic>{},
      );
      final data = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      return (data['queued'] as num?)?.toInt() ?? 0;
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<List<OpsThankYouTemplate>> listThankYouTemplates(
    String weddingId,
  ) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.thankYouTemplates(weddingId),
        queryParameters: const {'page': 1, 'pageSize': 25},
      );
      final raw = response.data;
      final list = raw is List
          ? raw
          : (raw is Map<String, dynamic> && raw['items'] is List
              ? raw['items'] as List
              : const <dynamic>[]);
      return list
          .whereType<Map<String, dynamic>>()
          .map(OpsThankYouTemplate.fromJson)
          .where((t) => t.id.isNotEmpty)
          .toList();
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<List<OpsThankYouRecipient>> listThankYouRecipients({
    required String weddingId,
    String? receptionId,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.thankYouRecipients(weddingId),
        queryParameters: {
          if (receptionId != null && receptionId.isNotEmpty)
            'receptionId': receptionId,
          'page': 1,
          'pageSize': 100,
        },
      );
      final raw = response.data;
      final list = raw is List
          ? raw
          : (raw is Map<String, dynamic> && raw['items'] is List
              ? raw['items'] as List
              : const <dynamic>[]);
      return list
          .whereType<Map<String, dynamic>>()
          .map(OpsThankYouRecipient.fromJson)
          .where((r) => r.guestId.isNotEmpty)
          .toList();
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<OpsThankYouBatch> sendThankYouMessages({
    required String weddingId,
    required String templateId,
    required List<String> guestIds,
    String? receptionId,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        ApiEndpoints.thankYouSend(weddingId),
        data: {
          'templateId': templateId,
          'guestIds': guestIds,
          'channels': const ['EMAIL'],
          if (receptionId != null && receptionId.isNotEmpty)
            'receptionId': receptionId,
          'confirmReceptionsEnded': true,
        },
      );
      return OpsThankYouBatch.fromJson(
        response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<List<OpsThankYouBatch>> listThankYouBatches(String weddingId) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.thankYouBatches(weddingId),
        queryParameters: const {'limit': 10},
      );
      final raw = response.data;
      final list = raw is List
          ? raw
          : (raw is Map<String, dynamic> && raw['items'] is List
              ? raw['items'] as List
              : const <dynamic>[]);
      return list
          .whereType<Map<String, dynamic>>()
          .map(OpsThankYouBatch.fromJson)
          .where((b) => b.id.isNotEmpty)
          .toList();
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }
}
