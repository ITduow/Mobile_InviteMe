import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../shared/widgets/async_value_widget.dart';
import '../../domain/ops_models.dart';
import '../providers/ops_providers.dart';

class OpsGiftReconciliationSection extends ConsumerStatefulWidget {
  const OpsGiftReconciliationSection({
    super.key,
    required this.weddingId,
    required this.canEdit,
  });

  final String weddingId;
  final bool canEdit;

  @override
  ConsumerState<OpsGiftReconciliationSection> createState() =>
      _OpsGiftReconciliationSectionState();
}

class _OpsGiftReconciliationSectionState
    extends ConsumerState<OpsGiftReconciliationSection> {
  final _vnd = NumberFormat.decimalPattern('vi_VN');
  bool _busy = false;

  void _refresh() {
    ref.invalidate(opsGiftSummaryProvider(widget.weddingId));
    ref.invalidate(opsGiftListProvider(widget.weddingId));
    ref.invalidate(opsUnmatchedTxProvider(widget.weddingId));
  }

  Future<void> _confirmGift(OpsGiftRecord gift) async {
    int? amount = gift.amountExpected;
    if (amount == null || amount <= 0) {
      final ctrl = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Xác nhận phong bì · ${gift.giverName}'),
          content: TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Số tiền thực nhận (VNĐ)',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Xác nhận'),
            ),
          ],
        ),
      );
      amount = int.tryParse(ctrl.text.replaceAll(RegExp(r'[^0-9]'), ''));
      ctrl.dispose();
      if (ok != true) return;
    }

    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).confirmGift(
            weddingId: widget.weddingId,
            giftId: gift.id,
            amountVnd: amount,
          );
      _refresh();
      if (mounted) {
        context.showSnackBar('Đã xác nhận quà mừng của ${gift.giverName}.');
      }
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _assignTx(OpsGiftTransaction tx) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Gắn giao dịch ${_vnd.format(tx.amount)} đ'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Nội dung CK: ${tx.content}', style: const TextStyle(fontSize: 12)),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: ctrl,
              decoration: const InputDecoration(
                labelText: 'Tên người mừng',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Gắn khách'),
          ),
        ],
      ),
    );
    final name = ctrl.text.trim();
    ctrl.dispose();
    if (ok != true || name.isEmpty) return;

    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).assignGiftTransaction(
            weddingId: widget.weddingId,
            transactionId: tx.id,
            giverName: name,
          );
      _refresh();
      if (mounted) {
        context.showSnackBar('Đã gắn giao dịch cho $name.');
      }
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(opsGiftSummaryProvider(widget.weddingId));
    final giftsAsync = ref.watch(opsGiftListProvider(widget.weddingId));
    final txAsync = ref.watch(opsUnmatchedTxProvider(widget.weddingId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AsyncValueWidget<OpsGiftSummary>(
          value: summaryAsync,
          onRetry: _refresh,
          data: (s) => Card(
            color: AppColors.brideSoft,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.account_balance_wallet_rounded,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          'Tổng quan sổ quà mừng (Chủ tiệc)',
                          style: context.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Làm mới',
                        icon: const Icon(Icons.refresh_rounded, size: 20),
                        onPressed: _refresh,
                      ),
                    ],
                  ),
                  Text(
                    '${_vnd.format(s.totalReceived)} đ',
                    style: context.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${s.receivedCount} lượt đã nhận · Tiền mặt: ${_vnd.format(s.cashTotal)} đ · QR/CK: ${_vnd.format(s.qrTotal + s.transferTotal)} đ',
                    style: context.textTheme.bodySmall,
                  ),
                  if (s.claimed > 0 || s.needsReview > 0 || s.envelopesToCount > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (s.claimed > 0)
                            Chip(
                              visualDensity: VisualDensity.compact,
                              label: Text('Chờ xác nhận CK: ${s.claimed}'),
                            ),
                          if (s.needsReview > 0)
                            Chip(
                              visualDensity: VisualDensity.compact,
                              label: Text('GD chưa khớp: ${s.needsReview}'),
                            ),
                          if (s.envelopesToCount > 0)
                            Chip(
                              visualDensity: VisualDensity.compact,
                              label: Text('Phong bì chưa đếm: ${s.envelopesToCount}'),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        txAsync.whenOrNull(
              data: (txs) {
                if (txs.isEmpty) return const SizedBox.shrink();
                return Card(
                  color: AppColors.groomSoft,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Giao dịch VietQR chưa khớp khách (${txs.length})',
                          style: context.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        ...txs.take(10).map(
                              (tx) => ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  '${_vnd.format(tx.amount)} đ · ${tx.gateway}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(tx.content),
                                trailing: widget.canEdit
                                    ? TextButton(
                                        onPressed:
                                            _busy ? null : () => _assignTx(tx),
                                        child: const Text('Gắn khách'),
                                      )
                                    : null,
                              ),
                            ),
                      ],
                    ),
                  ),
                );
              },
            ) ??
            const SizedBox.shrink(),
        const SizedBox(height: AppSpacing.sm),
        giftsAsync.whenOrNull(
              data: (gifts) {
                final pending =
                    gifts.where((g) => g.needsConfirmation).toList();
                if (pending.isEmpty) return const SizedBox.shrink();
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Quà mừng chờ xác nhận (${pending.length})',
                          style: context.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        ...pending.take(15).map(
                              (g) => ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  g.giverName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  [
                                    g.method,
                                    if (g.amountExpected != null)
                                      '${_vnd.format(g.amountExpected)} đ'
                                    else if (g.itemName != null)
                                      g.itemName!
                                    else
                                      'Chưa nhập số tiền',
                                  ].join(' · '),
                                ),
                                trailing: widget.canEdit
                                    ? FilledButton.tonal(
                                        onPressed: _busy
                                            ? null
                                            : () => _confirmGift(g),
                                        child: const Text('Xác nhận'),
                                      )
                                    : null,
                              ),
                            ),
                      ],
                    ),
                  ),
                );
              },
            ) ??
            const SizedBox.shrink(),
      ],
    );
  }
}
