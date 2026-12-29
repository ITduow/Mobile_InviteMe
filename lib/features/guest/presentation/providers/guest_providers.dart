import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../../../core/storage/local_storage_service.dart';
import '../../data/guest_repository.dart';
import '../../domain/entities/guest_models.dart';

final guestRepositoryProvider = Provider<GuestRepository>((ref) {
  LocalStorageService? local;
  try {
    local = ref.watch(localStorageProvider);
  } catch (_) {
    local = null;
  }
  return GuestRepository(
    dio: ref.watch(dioProvider),
    localStorage: local,
  );
});

final guestWalletProvider =
    StateNotifierProvider<GuestWalletNotifier, List<SavedGuestInvitation>>(
  (ref) => GuestWalletNotifier(ref.watch(guestRepositoryProvider)),
);

final class GuestWalletNotifier
    extends StateNotifier<List<SavedGuestInvitation>> {
  GuestWalletNotifier(this._repository)
      : super(_repository.loadSavedInvitations());

  final GuestRepository _repository;

  Future<void> upsert(SavedGuestInvitation item) async {
    state = await _repository.saveInvitation(item);
  }

  Future<void> remove(String token) async {
    state = await _repository.removeInvitation(token);
  }
}

final guestInvitationProvider = FutureProvider.autoDispose
    .family<GuestInvitationDetail, String>((ref, token) async {
  final repo = ref.watch(guestRepositoryProvider);
  final detail = await repo.getInvitation(token);
  await ref.read(guestWalletProvider.notifier).upsert(
        SavedGuestInvitation(
          token: token,
          title: detail.weddingTitle,
          recipientName: detail.addressedName,
          venueName: detail.venueName,
          startsAt: detail.startsAt,
          coverImageUrl: detail.effectiveCoverImageUrl,
          savedAt: DateTime.now(),
        ),
      );
  return detail;
});

final guestQrBytesProvider = FutureProvider.autoDispose
    .family<Uint8List, String>((ref, token) async {
  return ref.watch(guestRepositoryProvider).getQrPngBytes(token);
});

final guestRsvpProvider = FutureProvider.autoDispose
    .family<GuestRsvpData, String>((ref, token) async {
  return ref.watch(guestRepositoryProvider).getRsvp(token);
});

final guestRsvpHubProvider = FutureProvider.autoDispose
    .family<GuestRsvpHubData?, String>((ref, token) async {
  return ref.watch(guestRepositoryProvider).getRsvpHub(token);
});

final guestThankYouLetterProvider = FutureProvider.autoDispose
    .family<GuestThankYouLetter?, String>((ref, token) async {
  return ref.watch(guestRepositoryProvider).getThankYouLetter(token);
});

final guestSeatingMapProvider = FutureProvider.autoDispose
    .family<GuestSeatingMapResponse, String>((ref, token) async {
  return ref.watch(guestRepositoryProvider).getSeatingMap(token);
});

final guestGiftPageProvider = FutureProvider.autoDispose
    .family<GuestGiftPageData, String>((ref, token) async {
  return ref.watch(guestRepositoryProvider).getGiftPage(token);
});

final guestWishesProvider = FutureProvider.autoDispose
    .family<List<GuestStoryWish>, String>((ref, slug) async {
  return ref.watch(guestRepositoryProvider).listWishes(slug);
});

final publicAnnouncementProvider = FutureProvider.autoDispose
    .family<PublicAnnouncementDetail, String>((ref, slug) async {
  return ref.watch(guestRepositoryProvider).getPublicAnnouncement(slug);
});

final announcementWishesProvider = FutureProvider.autoDispose
    .family<List<GuestStoryWish>, String>((ref, slug) async {
  return ref.watch(guestRepositoryProvider).listAnnouncementWishes(slug);
});
