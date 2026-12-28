import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/vietnamese_text.dart';
import '../../domain/ops_models.dart';
import '../providers/ops_providers.dart';

class OpsHandDeliverySection extends ConsumerStatefulWidget {
  const OpsHandDeliverySection({
    super.key,
    required this.weddingId,
    required this.receptionId,
  });

  final String weddingId;
  final String receptionId;

  @override
  ConsumerState<OpsHandDeliverySection> createState() =>
      _OpsHandDeliverySectionState();
}

class _OpsHandDeliverySectionState
    extends ConsumerState<OpsHandDeliverySection> {
  String _search = '';
  bool _busy = false;

  Future<void> _toggleDelivered(OpsDeliveryGuestItem guest, bool value) async {
    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).setHandDelivery(
            weddingId: widget.weddingId,
            receptionId: widget.receptionId,
            guestIds: [guest.guestId],
            delivered: value,
          );
      ref.invalidate(
        opsDeliverySummaryProvider(
          (weddingId: widget.weddingId, receptionId: widget.receptionId),
        ),
      );
      ref.invalidate(
        opsDeliveryGuestsProvider(
          (weddingId: widget.weddingId, receptionId: widget.receptionId),
        ),
      );
      if (mounted) {
        context.showSnackBar(
          value
              ? 'Đã đánh dấu trao thiệp giấy cho ${guest.recipientName}.'
              : 'Đã bỏ đánh dấu trao thiệp của ${guest.recipientName}.',
        );
      }
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(
      opsDeliverySummaryProvider(
        (weddingId: widget.weddingId, receptionId: widget.receptionId),
      ),
    );
    final guestsAsync = ref.watch(
      opsDeliveryGuestsProvider(
        (weddingId: widget.weddingId, receptionId: widget.receptionId),
      ),
    );

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.mark_as_unread_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'Đánh dấu trao thiệp giấy tận tay',
                    style: context.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            summaryAsync.whenOrNull(
                  data: (s) => Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Đã trao tay: ${s.handDeliveredCount}/${s.totalInvitations} · '
                      'Online: ${s.onlineTotalCount} · Chưa gửi: ${s.notSentAnyCount}',
                      style: context.textTheme.bodySmall,
                    ),
                  ),
                ) ??
                const SizedBox.shrink(),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: const InputDecoration(
                isDense: true,
                labelText: 'Tìm nhanh tên khách cần trao thiệp',
                prefixIcon: Icon(Icons.search_rounded, size: 18),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            guestsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(AppSpacing.sm),
                child: Center(child: CircularProgressIndicator.adaptive()),
              ),
              error: (_, _) => Text(
                'Không tải được danh sách thiệp giấy.',
                style: context.textTheme.bodySmall,
              ),
              data: (guests) {
                final q = _search.trim();
                final filtered = q.isEmpty
                    ? guests
                    : guests
                        .where(
                          (g) =>
                              matchesVietnameseQuery(g.recipientName, q) ||
                              (g.phone ?? '').contains(q),
                        )
                        .toList();
                if (filtered.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Không có khách phù hợp.',
                      style: context.textTheme.bodySmall,
                    ),
                  );
                }
                return Column(
                  children: filtered
                      .take(15)
                      .map(
                        (g) => SwitchListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          value: g.handDelivered,
                          onChanged: _busy
                              ? null
                              : (v) => _toggleDelivered(g, v),
                          title: Text(
                            g.recipientName,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            g.handDelivered
                                ? 'Đã trao tận tay'
                                : 'Chưa trao thiệp giấy',
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
