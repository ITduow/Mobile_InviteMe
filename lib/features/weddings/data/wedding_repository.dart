import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/error/error_mapper.dart';
import '../domain/wedding_models.dart';

final class WeddingRepository {
  const WeddingRepository(this._dio);

  final Dio _dio;

  Future<List<WeddingSummary>> listWeddings() async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.weddings,
        queryParameters: const {'page': 1, 'pageSize': 50},
      );
      final data = response.data;
      final List<dynamic> items;
      if (data is Map<String, dynamic> && data['items'] is List) {
        items = data['items'] as List;
      } else if (data is List) {
        items = data;
      } else {
        items = const [];
      }
      return items
          .whereType<Map<String, dynamic>>()
          .map(WeddingSummary.fromJson)
          .toList();
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<String?> uploadCoverImage({
    required String weddingId,
    required Uint8List bytes,
    required String fileName,
    required int expectedVersion,
  }) async {
    try {
      final formData = FormData.fromMap({
        'image': MultipartFile.fromBytes(bytes, filename: fileName),
        'expectedVersion': expectedVersion,
      });
      final response = await _dio.post<Object?>(
        ApiEndpoints.weddingCoverImage(weddingId),
        data: formData,
      );
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      return map['coverImageUrl'] as String?;
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<void> removeCoverImage({
    required String weddingId,
    required int expectedVersion,
  }) async {
    try {
      await _dio.delete<Object?>(
        ApiEndpoints.weddingCoverImage(weddingId),
        queryParameters: {'expectedVersion': expectedVersion},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<WeddingAccess> getAccess(
    String weddingId, {
    String? receptionId,
  }) async {
    try {
      final path = receptionId != null && receptionId.isNotEmpty
          ? ApiEndpoints.receptionAccess(weddingId, receptionId)
          : ApiEndpoints.weddingAccess(weddingId);
      final response = await _dio.get<Object?>(path);
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{};
      return WeddingAccess.fromJson(map);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<List<ReceptionSummary>> listReceptions(String weddingId) async {
    try {
      final response =
          await _dio.get<Object?>(ApiEndpoints.receptions(weddingId));
      final data = response.data;
      final List<dynamic> items;
      if (data is List) {
        items = data;
      } else if (data is Map<String, dynamic> && data['items'] is List) {
        items = data['items'] as List;
      } else {
        items = const [];
      }
      return items
          .whereType<Map<String, dynamic>>()
          .map(ReceptionSummary.fromJson)
          .toList();
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }
}
