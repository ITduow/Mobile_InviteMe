import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/wedding_repository.dart';
import '../../domain/wedding_models.dart';

final weddingRepositoryProvider = Provider<WeddingRepository>((ref) {
  return WeddingRepository(ref.watch(dioProvider));
});

final weddingsListProvider =
    FutureProvider.autoDispose<List<WeddingSummary>>((ref) {
  return ref.watch(weddingRepositoryProvider).listWeddings();
});

final receptionsListProvider = FutureProvider.autoDispose
    .family<List<ReceptionSummary>, String>((ref, weddingId) {
  return ref.watch(weddingRepositoryProvider).listReceptions(weddingId);
});

final selectedReceptionIdProvider =
    StateProvider.autoDispose.family<String?, String>((ref, weddingId) => null);

final weddingAccessProvider = FutureProvider.autoDispose
    .family<WeddingAccess, ({String weddingId, String? receptionId})>(
  (ref, args) {
    return ref
        .watch(weddingRepositoryProvider)
        .getAccess(args.weddingId, receptionId: args.receptionId);
  },
);
