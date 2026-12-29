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
    final cacheKey = '${StorageKeys.guestDetailCachePrefix}$token';
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.guestInvitation(token),
        options: _publicOptions,
      );
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{};
      final detail = GuestInvitationDetail.fromJson(token, map);
      await _localStorage?.setString(cacheKey, jsonEncode(detail.toJson()));
      return detail;
    } catch (error) {
      final cachedRaw = _localStorage?.getString(cacheKey);
      if (cachedRaw != null && cachedRaw.isNotEmpty) {
        try {
          final decoded = jsonDecode(cachedRaw);
          if (decoded is Map<String, dynamic>) {
            return GuestInvitationDetail.fromJson(token, decoded);
          }
        } catch (_) {
          // Fall through to mapped network error.
        }
      }
      throw ErrorMapper.map(error);
    }
  }

  Future<Uint8List> getQrPngBytes(String token) async {
    final cacheKey = '${StorageKeys.guestQrCachePrefix}$token';
    try {
      final response = await _dio.get<List<int>>(
        ApiEndpoints.guestQrPng(token),
        options: Options(
          responseType: ResponseType.bytes,
          extra: const {AuthInterceptor.skipAuthKey: true},
        ),
      );
      final bytes = Uint8List.fromList(response.data ?? const <int>[]);
      if (bytes.isNotEmpty) {
        await _localStorage?.setString(cacheKey, base64Encode(bytes));
      }
      return bytes;
    } catch (error) {
      final cachedB64 = _localStorage?.getString(cacheKey);
      if (cachedB64 != null && cachedB64.isNotEmpty) {
        try {
          return base64Decode(cachedB64);
        } catch (_) {
          // Fall through to mapped error.
        }
      }
      throw ErrorMapper.map(error);
    }
  }

  bool hasCachedQr(String token) {
    final cachedB64 =
        _localStorage?.getString('${StorageKeys.guestQrCachePrefix}$token');
    return cachedB64 != null && cachedB64.isNotEmpty;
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

  Future<GuestRsvpHubData?> getRsvpHub(String token) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.guestRsvpHub(token),
        options: _publicOptions,
      );
      if (response.data is! Map<String, dynamic>) return null;
      return GuestRsvpHubData.fromJson(response.data as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<GuestRsvpData> submitHubReceptionRsvp({
    required String token,
    required String receptionInvitationId,
    required int expectedVersion,
    required String status,
    required int partySize,
    String? note,
    String? dietaryNote,
    List<GuestRsvpAttendeeInput>? attendees,
    required bool isUpdate,
  }) async {
    try {
      String effectiveDecision = status;
      int? effectivePartySize = status == 'DECLINED' ? null : partySize;
      if (attendees != null && attendees.isNotEmpty) {
        final yes = attendees.where((a) => a.decision == 'ATTENDING').length;
        final maybe = attendees.where((a) => a.decision == 'MAYBE').length;
        effectiveDecision =
            yes > 0 ? 'ATTENDING' : maybe > 0 ? 'MAYBE' : 'DECLINED';
        effectivePartySize = yes > 0 ? yes : maybe > 0 ? maybe : null;
      }

      final body = <String, dynamic>{
        'expectedVersion': expectedVersion,
        'decision': effectiveDecision,
        'partySize': effectivePartySize,
        if (note != null) 'note': note.trim(),
        if (dietaryNote != null) 'dietaryNote': dietaryNote.trim(),
        if (attendees != null && attendees.isNotEmpty)
          'attendees': attendees.map((a) => a.toJson()).toList(),
      };
      final path =
          ApiEndpoints.guestHubReceptionRsvp(token, receptionInvitationId);
      final response = isUpdate
          ? await _dio.put<Object?>(path, data: body, options: _publicOptions)
          : await _dio.post<Object?>(path, data: body, options: _publicOptions);
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{};
      return GuestRsvpData.fromJson(map);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<GuestThankYouLetter?> getThankYouLetter(String token) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.guestThankYou(token),
        options: _publicOptions,
      );
      if (response.data is! Map<String, dynamic>) return null;
      final letter =
          GuestThankYouLetter.fromJson(response.data as Map<String, dynamic>);
      return letter.content.trim().isEmpty ? null : letter;
    } catch (_) {
      return null;
    }
  }

  Future<GuestRsvpData> submitRsvp({
    required String token,
    required int expectedVersion,
    required String status,
    required int partySize,
    String? note,
    String? dietaryNote,
    List<GuestRsvpAttendeeInput>? attendees,
    required bool isUpdate,
  }) async {
    try {
      String effectiveDecision = status;
      int? effectivePartySize = status == 'DECLINED' ? null : partySize;
      if (attendees != null && attendees.isNotEmpty) {
        final yes = attendees.where((a) => a.decision == 'ATTENDING').length;
        final maybe = attendees.where((a) => a.decision == 'MAYBE').length;
        effectiveDecision =
            yes > 0 ? 'ATTENDING' : maybe > 0 ? 'MAYBE' : 'DECLINED';
        effectivePartySize = yes > 0 ? yes : maybe > 0 ? maybe : null;
      }

      final body = <String, dynamic>{
        'expectedVersion': expectedVersion,
        'decision': effectiveDecision,
        'partySize': effectivePartySize,
        if (note != null) 'note': note.trim(),
        if (dietaryNote != null) 'dietaryNote': dietaryNote.trim(),
        if (attendees != null && attendees.isNotEmpty)
          'attendees': attendees.map((a) => a.toJson()).toList(),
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
    final cacheKey = '${StorageKeys.guestSeatingCachePrefix}$token';
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.guestSeatingMap(token),
        options: _publicOptions,
      );
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{};
      await _localStorage?.setString(cacheKey, jsonEncode(map));
      return GuestSeatingMapResponse.fromJson(map);
    } catch (error) {
      final cachedRaw = _localStorage?.getString(cacheKey);
      if (cachedRaw != null && cachedRaw.isNotEmpty) {
        try {
          final decoded = jsonDecode(cachedRaw);
          if (decoded is Map<String, dynamic>) {
            return GuestSeatingMapResponse.fromJson(decoded);
          }
        } catch (_) {
          // Fall through to mapped error.
        }
      }
      throw ErrorMapper.map(error);
    }
  }

  Future<GuestGiftPageData> getGiftPage(String token) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.guestGifts(token),
        options: _publicOptions,
      );
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{};
      return GuestGiftPageData.fromJson(map);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<GuestGiftEntry> createGuestGift({
    required String token,
    required int amount,
    String? accountId,
    String? message,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        ApiEndpoints.guestGifts(token),
        data: {
          'amount': amount,
          if (accountId != null && accountId.isNotEmpty) 'accountId': accountId,
          if (message != null && message.trim().isNotEmpty)
            'message': message.trim(),
        },
        options: Options(
          extra: const {AuthInterceptor.skipAuthKey: true},
          headers: {
            'Idempotency-Key':
                'mobile_gift_${DateTime.now().millisecondsSinceEpoch}',
          },
        ),
      );
      return GuestGiftEntry.fromJson(
        response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<void> claimGuestGift({
    required String token,
    required String giftId,
  }) async {
    try {
      await _dio.post<Object?>(
        ApiEndpoints.guestGiftClaim(token, giftId),
        options: _publicOptions,
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<GuestGiftEntry> declareGiftItem({
    required String token,
    required String itemName,
    int quantity = 1,
    String? message,
    String? note,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        ApiEndpoints.guestGiftItems(token),
        data: {
          'itemName': itemName.trim(),
          'quantity': quantity.clamp(1, 99),
          if (message != null && message.trim().isNotEmpty)
            'message': message.trim(),
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        },
        options: Options(
          extra: const {AuthInterceptor.skipAuthKey: true},
          headers: {
            'Idempotency-Key':
                'mobile_item_${DateTime.now().millisecondsSinceEpoch}',
          },
        ),
      );
      return GuestGiftEntry.fromJson(
        response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<List<GuestStoryWish>> listWishes(String slug) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.publicWishes(slug),
        options: _publicOptions,
      );
      final list =
          response.data is List ? response.data as List : const <dynamic>[];
      return list
          .whereType<Map<String, dynamic>>()
          .map(GuestStoryWish.fromJson)
          .toList();
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<GuestStoryWish> addWish({
    required String slug,
    required String name,
    required String message,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        ApiEndpoints.publicWishes(slug),
        data: {
          'name': name.trim(),
          'message': message.trim(),
        },
        options: _publicOptions,
      );
      return GuestStoryWish.fromJson(
        response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<PublicAnnouncementDetail> getPublicAnnouncement(String slug) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.publicAnnouncement(slug),
        options: _publicOptions,
      );
      return PublicAnnouncementDetail.fromJson(
        slug,
        response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : const <String, dynamic>{},
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<List<GuestStoryWish>> listAnnouncementWishes(String slug) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.publicAnnouncementWishes(slug),
        options: _publicOptions,
      );
      final list =
          response.data is List ? response.data as List : const <dynamic>[];
      return list
          .whereType<Map<String, dynamic>>()
          .map(GuestStoryWish.fromJson)
          .toList();
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  Future<GuestStoryWish> addAnnouncementWish({
    required String slug,
    required String name,
    required String message,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        ApiEndpoints.publicAnnouncementWishes(slug),
        data: {'name': name.trim(), 'message': message.trim()},
        options: _publicOptions,
      );
      return GuestStoryWish.fromJson(
        response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : const <String, dynamic>{},
      );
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
