import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/constants/storage_keys.dart';
import '../../../core/error/error_mapper.dart';
import '../../../core/network/interceptors/auth_interceptor.dart';
import '../../../core/storage/local_storage_service.dart';
import '../domain/entities/guest_models.dart';

final class GuestRepository {
  const GuestRepository({
    required Dio dio,
    LocalStorageService? localStorage,
  })  : _dio = dio,
        _localStorage = localStorage;

  final Dio _dio;
  final LocalStorageService? _localStorage;

  static final _publicOptions = Options(
    extra: const {AuthInterceptor.skipAuthKey: true},
  );

  Future<GuestInvitationDetail> getInvitation(String token) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.guestInvitation(token),
        options: _publicOptions,
      );
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{};
      return GuestInvitationDetail.fromJson(token, map);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<Uint8List> getQrPngBytes(String token) async {
    try {
      final response = await _dio.get<List<int>>(
        ApiEndpoints.guestQrPng(token),
        options: Options(
          responseType: ResponseType.bytes,
          extra: const {AuthInterceptor.skipAuthKey: true},
        ),
      );
      return Uint8List.fromList(response.data ?? const <int>[]);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<GuestRsvpData> getRsvp(String token) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.guestRsvp(token),
        options: _publicOptions,
      );
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{};
      return GuestRsvpData.fromJson(map);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<GuestRsvpData> submitRsvp({
    required String token,
    required int expectedVersion,
    required String status,
    required int partySize,
    String? note,
    required bool isUpdate,
  }) async {
    try {
      final body = <String, dynamic>{
        'expectedVersion': expectedVersion,
        'status': status,
        'partySize': status == 'DECLINED' ? 0 : partySize,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      };
      final response = isUpdate
          ? await _dio.put<Object?>(
              ApiEndpoints.guestRsvp(token),
              data: body,
              options: _publicOptions,
            )
          : await _dio.post<Object?>(
              ApiEndpoints.guestRsvp(token),
              data: body,
              options: _publicOptions,
            );
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{};
      return GuestRsvpData.fromJson(map);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<GuestSeatingMapResponse> getSeatingMap(String token) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.guestSeatingMap(token),
        options: _publicOptions,
      );
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{};
      return GuestSeatingMapResponse.fromJson(map);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  List<SavedGuestInvitation> loadSavedInvitations() {
    final storage = _localStorage;
    if (storage == null) return const [];
    final raw = storage.getString(StorageKeys.guestWallet);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(SavedGuestInvitation.fromJson)
          .where((item) => item.token.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<SavedGuestInvitation>> saveInvitation(
    SavedGuestInvitation item,
  ) async {
    final current = loadSavedInvitations()
        .where((existing) => existing.token != item.token)
        .toList();
    final updated = [item, ...current].take(20).toList();
    await _localStorage?.setString(
      StorageKeys.guestWallet,
      jsonEncode(updated.map((e) => e.toJson()).toList()),
    );
    return updated;
  }

  Future<List<SavedGuestInvitation>> removeInvitation(String token) async {
    final updated = loadSavedInvitations()
        .where((existing) => existing.token != token)
        .toList();
    await _localStorage?.setString(
      StorageKeys.guestWallet,
      jsonEncode(updated.map((e) => e.toJson()).toList()),
    );
    return updated;
  }
}
