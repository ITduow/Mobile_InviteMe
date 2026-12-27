import 'package:dio/dio.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/error/error_mapper.dart';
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
    required int amountVnd,
    String? note,
  }) async {
    try {
      await _dio.post<Object?>(
        ApiEndpoints.gifts(weddingId, receptionId),
        data: {
          'giverName': giverName,
          'method': method,
          'amountReceived': amountVnd,
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        },
      );
    } catch (error) {
      throw ErrorMapper.map(error);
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
