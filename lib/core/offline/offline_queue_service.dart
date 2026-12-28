import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/storage_keys.dart';
import '../error/app_failure.dart';
import '../storage/local_storage_service.dart';

enum OfflineOpType {
  checkIn,
  walkIn,
  giftDesk,
}

final class OfflineOperation extends Equatable {
  const OfflineOperation({
    required this.id,
    required this.type,
    required this.weddingId,
    this.receptionId,
    required this.label,
    required this.payload,
    required this.createdAt,
    this.lastError,
  });

  factory OfflineOperation.fromJson(Map<String, dynamic> json) {
    final rawType = (json['type'] ?? '').toString();
    final type = OfflineOpType.values.firstWhere(
      (e) => e.name == rawType,
      orElse: () => OfflineOpType.checkIn,
    );
    return OfflineOperation(
      id: (json['id'] ?? '').toString(),
      type: type,
      weddingId: (json['weddingId'] ?? '').toString(),
      receptionId: json['receptionId'] as String?,
      label: (json['label'] ?? '').toString(),
      payload: json['payload'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['payload'] as Map<String, dynamic>)
          : const <String, dynamic>{},
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
      lastError: json['lastError'] as String?,
    );
  }

  final String id;
  final OfflineOpType type;
  final String weddingId;
  final String? receptionId;
  final String label;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final String? lastError;

  OfflineOperation copyWith({String? lastError}) => OfflineOperation(
        id: id,
        type: type,
        weddingId: weddingId,
        receptionId: receptionId,
        label: label,
        payload: payload,
        createdAt: createdAt,
        lastError: lastError,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'weddingId': weddingId,
        'receptionId': receptionId,
        'label': label,
        'payload': payload,
        'createdAt': createdAt.toIso8601String(),
        'lastError': lastError,
      };

  @override
  List<Object?> get props => [id, type, weddingId, receptionId, label, lastError];
}

typedef OfflineOperationExecutor = Future<void> Function(OfflineOperation op);

final class OfflineQueueService {
  const OfflineQueueService(this._storage);

  final LocalStorageService? _storage;

  List<OfflineOperation> load() {
    final raw = _storage?.getString(StorageKeys.offlineOpsQueue);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(OfflineOperation.fromJson)
          .where((op) => op.id.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<OfflineOperation>> saveAll(List<OfflineOperation> items) async {
    final trimmed = items.take(100).toList();
    await _storage?.setString(
      StorageKeys.offlineOpsQueue,
      jsonEncode(trimmed.map((e) => e.toJson()).toList()),
    );
    return trimmed;
  }
}

final offlineQueueServiceProvider = Provider<OfflineQueueService>((ref) {
  LocalStorageService? local;
  try {
    local = ref.watch(localStorageProvider);
  } catch (_) {
    local = null;
  }
  return OfflineQueueService(local);
});

final offlineQueueProvider =
    StateNotifierProvider<OfflineQueueNotifier, List<OfflineOperation>>(
  (ref) => OfflineQueueNotifier(ref.watch(offlineQueueServiceProvider)),
);

final class OfflineQueueNotifier extends StateNotifier<List<OfflineOperation>> {
  OfflineQueueNotifier(this._service) : super(_service.load());

  final OfflineQueueService _service;

  Future<void> enqueue(OfflineOperation op) async {
    final withoutDup = state.where((e) => e.id != op.id).toList();
    state = await _service.saveAll([...withoutDup, op]);
  }

  Future<void> remove(String id) async {
    state = await _service.saveAll(state.where((e) => e.id != id).toList());
  }

  Future<void> clear() async {
    state = await _service.saveAll(const []);
  }

  Future<({int synced, int failed})> syncAll(
    OfflineOperationExecutor executor, {
    String? weddingId,
  }) async {
    var synced = 0;
    var failed = 0;
    final remaining = <OfflineOperation>[];

    for (final op in state) {
      if (weddingId != null && op.weddingId != weddingId) {
        remaining.add(op);
        continue;
      }
      try {
        await executor(op);
        synced++;
      } on AppFailure catch (f) {
        failed++;
        remaining.add(op.copyWith(lastError: f.message));
      } catch (e) {
        failed++;
        remaining.add(op.copyWith(lastError: e.toString()));
      }
    }

    state = await _service.saveAll(remaining);
    return (synced: synced, failed: failed);
  }
}
