import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../../../core/storage/local_storage_service.dart';
import '../../../guest/domain/entities/guest_models.dart';
import '../../data/ops_repository.dart';
import '../../domain/ops_models.dart';

final opsRepositoryProvider = Provider<OpsRepository>((ref) {
  LocalStorageService? local;
  try {
    local = ref.watch(localStorageProvider);
  } catch (_) {
    local = null;
  }
  return OpsRepository(ref.watch(dioProvider), local);
});

final opsArrivalsProvider = FutureProvider.autoDispose
    .family<OpsArrivalPage, ({String weddingId, String? receptionId})>(
  (ref, args) {
    return ref.watch(opsRepositoryProvider).listArrivals(
          weddingId: args.weddingId,
          receptionId: args.receptionId,
        );
  },
);

final opsSeatingPlanProvider = FutureProvider.autoDispose
    .family<OpsSeatingPlan, ({String weddingId, String? receptionId})>(
  (ref, args) {
    return ref.watch(opsRepositoryProvider).getSeatingPlan(
          weddingId: args.weddingId,
          receptionId: args.receptionId,
        );
  },
);

final opsSeatingPublicationProvider = FutureProvider.autoDispose
    .family<bool, ({String weddingId, String? receptionId})>(
  (ref, args) {
    return ref.watch(opsRepositoryProvider).getSeatingPublished(
          weddingId: args.weddingId,
          receptionId: args.receptionId,
        );
  },
);

final opsSeatingBaselineProvider = FutureProvider.autoDispose
    .family<OpsSeatingBaselineSnapshot?, ({String weddingId, String? receptionId})>(
  (ref, args) {
    return ref.watch(opsRepositoryProvider).getSeatingBaseline(
          weddingId: args.weddingId,
          receptionId: args.receptionId,
        );
  },
);

final opsSeatingComparisonProvider = FutureProvider.autoDispose
    .family<OpsSeatingComparison, ({String weddingId, String? receptionId})>(
  (ref, args) {
    return ref.watch(opsRepositoryProvider).getSeatingComparison(
          weddingId: args.weddingId,
          receptionId: args.receptionId,
        );
  },
);

final opsNotificationsProvider = FutureProvider.autoDispose
    .family<List<OpsNotificationItem>, String>((ref, weddingId) {
  return ref.watch(opsRepositoryProvider).listNotifications(weddingId);
});

final opsRsvpRequestsProvider = FutureProvider.autoDispose
    .family<List<OpsRsvpChangeRequest>, ({String weddingId, String? receptionId})>(
  (ref, args) {
    return ref.watch(opsRepositoryProvider).listRsvpRequests(
          weddingId: args.weddingId,
          receptionId: args.receptionId,
        );
  },
);

final opsGiftSummaryProvider = FutureProvider.autoDispose
    .family<OpsGiftSummary, String>((ref, weddingId) {
  return ref.watch(opsRepositoryProvider).getGiftSummary(weddingId);
});

final opsGiftListProvider = FutureProvider.autoDispose
    .family<List<OpsGiftRecord>, String>((ref, weddingId) {
  return ref.watch(opsRepositoryProvider).listGifts(weddingId);
});

final opsUnmatchedTxProvider = FutureProvider.autoDispose
    .family<List<OpsGiftTransaction>, String>((ref, weddingId) {
  return ref.watch(opsRepositoryProvider).listUnmatchedTransactions(weddingId);
});

final opsPostReceptionSummaryProvider = FutureProvider.autoDispose
    .family<OpsPostReceptionSummary, ({String weddingId, String receptionId})>(
  (ref, args) {
    return ref.watch(opsRepositoryProvider).getPostReceptionSummary(
          weddingId: args.weddingId,
          receptionId: args.receptionId,
        );
  },
);

final opsCoHostsProvider = FutureProvider.autoDispose
    .family<List<OpsCoHostMember>, String>((ref, weddingId) {
  return ref.watch(opsRepositoryProvider).listCoHosts(weddingId);
});

final opsDeliverySummaryProvider = FutureProvider.autoDispose
    .family<OpsDeliverySummary, ({String weddingId, String receptionId})>(
  (ref, args) {
    return ref.watch(opsRepositoryProvider).getDeliverySummary(
          weddingId: args.weddingId,
          receptionId: args.receptionId,
        );
  },
);

final opsDeliveryGuestsProvider = FutureProvider.autoDispose
    .family<List<OpsDeliveryGuestItem>, ({String weddingId, String? receptionId})>(
  (ref, args) {
    return ref.watch(opsRepositoryProvider).listDeliveryGuests(
          weddingId: args.weddingId,
          receptionId: args.receptionId,
        );
  },
);

final opsUnreadCountProvider =
    FutureProvider.autoDispose.family<int, String>((ref, weddingId) {
  return ref.watch(opsRepositoryProvider).getUnreadNotificationCount(weddingId);
});

final opsInvitationPreviewProvider = FutureProvider.autoDispose
    .family<GuestInvitationDetail, ({String weddingId, String? receptionId})>(
  (ref, args) {
    return ref.watch(opsRepositoryProvider).getResolvedInvitationPreview(
          weddingId: args.weddingId,
          receptionId: args.receptionId,
        );
  },
);

final opsRsvpDashboardProvider = FutureProvider.autoDispose
    .family<OpsRsvpDashboard, ({String weddingId, String? receptionId})>(
  (ref, args) {
    return ref.watch(opsRepositoryProvider).getRsvpDashboard(
          weddingId: args.weddingId,
          receptionId: args.receptionId,
        );
  },
);

final opsRsvpReminderSummaryProvider = FutureProvider.autoDispose
    .family<OpsRsvpReminderSummary, ({String weddingId, String? receptionId})>(
  (ref, args) {
    return ref.watch(opsRepositoryProvider).getRsvpReminderSummary(
          weddingId: args.weddingId,
          receptionId: args.receptionId,
        );
  },
);

final opsThankYouTemplatesProvider = FutureProvider.autoDispose
    .family<List<OpsThankYouTemplate>, String>((ref, weddingId) {
  return ref.watch(opsRepositoryProvider).listThankYouTemplates(weddingId);
});

final opsThankYouRecipientsProvider = FutureProvider.autoDispose
    .family<List<OpsThankYouRecipient>, ({String weddingId, String? receptionId})>(
  (ref, args) {
    return ref.watch(opsRepositoryProvider).listThankYouRecipients(
          weddingId: args.weddingId,
          receptionId: args.receptionId,
        );
  },
);

final opsThankYouBatchesProvider = FutureProvider.autoDispose
    .family<List<OpsThankYouBatch>, String>((ref, weddingId) {
  return ref.watch(opsRepositoryProvider).listThankYouBatches(weddingId);
});
