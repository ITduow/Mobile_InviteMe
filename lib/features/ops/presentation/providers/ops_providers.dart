import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/ops_repository.dart';
import '../../domain/ops_models.dart';

final opsRepositoryProvider = Provider<OpsRepository>((ref) {
  return OpsRepository(ref.watch(dioProvider));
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

final opsNotificationsProvider = FutureProvider.autoDispose
    .family<List<OpsNotificationItem>, String>((ref, weddingId) {
  return ref.watch(opsRepositoryProvider).listNotifications(weddingId);
});
