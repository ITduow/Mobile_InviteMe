import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/vietnamese_text.dart';
import '../../../../shared/ui/app_ui_components.dart';
import '../../../../shared/ui/app_ui_tokens.dart';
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
    final ui = context.ui;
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const UiSectionHeading('Trao thiệp giấy tận tay'),
        const SizedBox(height: 8),
        summaryAsync.whenOrNull(
              data: (s) {
                final pct = s.totalInvitations > 0
                    ? (s.handDeliveredCount / s.totalInvitations).clamp(0.0, 1.0)
                    : 0.0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    children: [
                      UiStatGrid(
                        stats: [
                          (
                            value: '${s.handDeliveredCount}',
                            label: 'Đã trao tay',
                            valueColor: ui.emeraldSolid,
                          ),
                          (
                            value: '${s.onlineTotalCount}',
                            label: 'Đã gửi Online',
                            valueColor: ui.textPrimary,
                          ),
                          (
                            value: '${s.notSentAnyCount}',
                            label: 'Chưa gửi',
                            valueColor: ui.amberSolid,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: pct,
                          minHeight: 5,
                          backgroundColor: ui.surfaceSubtle,
                          color: ui.emeraldSolid,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ) ??
            const SizedBox.shrink(),
        UiSearchField(
          hintText: 'Tìm nhanh tên khách cần trao thiệp...',
          onChanged: (v) => setState(() => _search = v),
        ),
        const SizedBox(height: 10),
        guestsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator.adaptive()),
          ),
          error: (_, _) => UiSectionCard(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Không tải được danh sách thiệp giấy.',
              style: TextStyle(fontSize: 12, color: ui.textMuted),
            ),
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
              return UiSectionCard(
                padding: const EdgeInsets.all(18),
                child: Center(
                  child: Text(
                    'Không có khách phù hợp.',
                    style: TextStyle(fontSize: 12, color: ui.textMuted),
                  ),
                ),
              );
            }
            final visible = filtered.take(20).toList();
            return UiSectionCard(
              child: Column(
                children: [
                  for (var i = 0; i < visible.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: ui.divider),
                    SwitchListTile.adaptive(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 2,
                      ),
                      activeTrackColor: ui.emeraldSolid,
                      value: visible[i].handDelivered,
                      onChanged: _busy
                          ? null
                          : (v) => _toggleDelivered(visible[i], v),
                      title: Text(
                        visible[i].recipientName,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: ui.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        visible[i].handDelivered
                            ? 'Đã trao tận tay'
                            : 'Chưa trao thiệp giấy',
                        style: TextStyle(
                          fontSize: 11,
                          color: visible[i].handDelivered
                              ? ui.emeraldText
                              : ui.textMuted,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
