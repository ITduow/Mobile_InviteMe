import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../shared/ui/app_ui_components.dart';
import '../../../../shared/ui/app_ui_tokens.dart';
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
  String _giftFilter = 'ALL';

  void _refresh() {
    ref.invalidate(opsGiftSummaryProvider(widget.weddingId));
    ref.invalidate(opsGiftListProvider(widget.weddingId));
    ref.invalidate(opsUnmatchedTxProvider(widget.weddingId));
  }

  String _shortMoney(int amount) {
    if (amount >= 1000000) {
      final m = amount / 1000000;
      return '${m == m.roundToDouble() ? m.toInt() : m.toStringAsFixed(1)}tr';
    }
    if (amount >= 1000) return '${amount ~/ 1000}k';
    return '$amount đ';
  }

  Future<void> _confirmGift(OpsGiftRecord gift) async {
    int? amount = gift.amountExpected;
    if (amount == null || amount <= 0) {
      final ctrl = TextEditingController();
      final ok = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => UiBottomSheetShell(
          title: 'Xác nhận phong bì',
          subtitle: gift.giverName,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: ctrl,
                autofocus: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Số tiền thực nhận (VNĐ)',
                  hintText: 'VD: 1000000',
                ),
              ),
              const SizedBox(height: 16),
              UiPrimaryButton(
                label: 'Xác nhận đã nhận',
                onPressed: () => Navigator.of(ctx).pop(true),
              ),
            ],
          ),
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
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => UiBottomSheetShell(
        title: 'Gắn giao dịch ${_vnd.format(tx.amount)} đ',
        subtitle: 'Nội dung CK: ${tx.content}',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: ctrl,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Tên khách / người mừng',
                hintText: 'VD: Gia đình chú Bảy',
              ),
            ),
            const SizedBox(height: 16),
            UiPrimaryButton(
              label: 'Gắn khách vào giao dịch',
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
          ],
        ),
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

  Future<void> _dismissTx(OpsGiftTransaction tx) async {
    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).dismissGiftTransaction(
            weddingId: widget.weddingId,
            transactionId: tx.id,
          );
      _refresh();
      if (mounted) {
        context.showSnackBar('Đã bỏ qua giao dịch không liên quan.');
      }
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _receiveGift(OpsGiftRecord gift) async {
    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).receiveGift(
            weddingId: widget.weddingId,
            giftId: gift.id,
          );
      _refresh();
      if (mounted) {
        context.showSnackBar('Đã đánh dấu nhận quà của ${gift.giverName}.');
      }
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancelGift(OpsGiftRecord gift) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Hủy bản ghi quà mừng?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        content: Text(
          'Xác nhận hủy bản ghi quà mừng của ${gift.giverName}? Thao tác này giúp dọn các bản ghi nhập nhầm.',
          style: const TextStyle(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Đóng'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: context.ui.redText,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            child: const Text('Hủy bản ghi'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).cancelGift(
            weddingId: widget.weddingId,
            giftId: gift.id,
          );
      _refresh();
      if (mounted) {
        context.showSnackBar('Đã hủy bản ghi quà mừng của ${gift.giverName}.');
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
    final summaryAsync = ref.watch(opsGiftSummaryProvider(widget.weddingId));
    final giftsAsync = ref.watch(opsGiftListProvider(widget.weddingId));
    final txAsync = ref.watch(opsUnmatchedTxProvider(widget.weddingId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AsyncValueWidget<OpsGiftSummary>(
          value: summaryAsync,
          onRetry: _refresh,
          data: (s) {
            final pendingTotal = s.claimed + s.needsReview + s.envelopesToCount;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                UiStatGrid(
                  stats: [
                    (
                      value: _shortMoney(s.totalReceived),
                      label: 'Tổng đã nhận',
                      valueColor: ui.emeraldSolid,
                    ),
                    (
                      value: '${s.receivedCount}',
                      label: 'Lượt mừng',
                      valueColor: ui.textPrimary,
                    ),
                    (
                      value: '$pendingTotal',
                      label: 'Chờ đối soát',
                      valueColor: pendingTotal > 0 ? ui.amberSolid : ui.textMuted,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: ui.surfaceMuted,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: ui.divider),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Tiền mặt: ${_vnd.format(s.cashTotal)} đ · QR/CK: ${_vnd.format(s.qrTotal + s.transferTotal)} đ',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: ui.textSecondary,
                            fontFeatures: AppUiTokens.tabularNums,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: _refresh,
                        child: Icon(
                          Icons.refresh_rounded,
                          size: 16,
                          color: ui.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        txAsync.whenOrNull(
              data: (txs) {
                if (txs.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      UiSectionHeading(
                        'Giao dịch VietQR chưa khớp (${txs.length})',
                      ),
                      const SizedBox(height: 8),
                      UiSectionCard(
                        child: Column(
                          children: [
                            for (var i = 0; i < txs.take(10).length; i++) ...[
                              if (i > 0) Divider(height: 1, color: ui.divider),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${_vnd.format(txs[i].amount)} đ · ${txs[i].gateway}',
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w600,
                                              color: ui.textPrimary,
                                              fontFeatures:
                                                  AppUiTokens.tabularNums,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            txs[i].content,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: ui.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (widget.canEdit) ...[
                                      const SizedBox(width: 8),
                                      UiPrimaryButton(
                                        label: 'Gắn khách',
                                        compact: true,
                                        onPressed: _busy
                                            ? null
                                            : () => _assignTx(txs[i]),
                                      ),
                                      const SizedBox(width: 4),
                                      IconButton(
                                        tooltip: 'Bỏ qua giao dịch này',
                                        onPressed: _busy
                                            ? null
                                            : () => _dismissTx(txs[i]),
                                        visualDensity: VisualDensity.compact,
                                        icon: Icon(
                                          Icons.close_rounded,
                                          size: 18,
                                          color: ui.textMuted,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ) ??
            const SizedBox.shrink(),
        giftsAsync.whenOrNull(
              data: (gifts) {
                final filtered = gifts.where((g) {
                  if (_giftFilter == 'PENDING') return g.needsConfirmation;
                  if (_giftFilter == 'CASH') return g.method == 'CASH';
                  if (_giftFilter == 'TRANSFER') {
                    return g.method == 'TRANSFER' || g.method == 'QR';
                  }
                  if (_giftFilter == 'ITEM') return g.method == 'ITEM';
                  return true;
                }).toList();
                final pendingCount =
                    gifts.where((g) => g.needsConfirmation).length;

                return Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      UiSectionHeading('Sổ quà mừng (${gifts.length})'),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            UiFilterPill(
                              label: 'Tất cả (${gifts.length})',
                              selected: _giftFilter == 'ALL',
                              onTap: () => setState(() => _giftFilter = 'ALL'),
                            ),
                            const SizedBox(width: 6),
                            UiFilterPill(
                              label: 'Chờ xác nhận ($pendingCount)',
                              selected: _giftFilter == 'PENDING',
                              onTap: () =>
                                  setState(() => _giftFilter = 'PENDING'),
                            ),
                            const SizedBox(width: 6),
                            UiFilterPill(
                              label: 'Tiền mặt',
                              selected: _giftFilter == 'CASH',
                              onTap: () => setState(() => _giftFilter = 'CASH'),
                            ),
                            const SizedBox(width: 6),
                            UiFilterPill(
                              label: 'Chuyển khoản',
                              selected: _giftFilter == 'TRANSFER',
                              onTap: () =>
                                  setState(() => _giftFilter = 'TRANSFER'),
                            ),
                            const SizedBox(width: 6),
                            UiFilterPill(
                              label: 'Hiện vật',
                              selected: _giftFilter == 'ITEM',
                              onTap: () => setState(() => _giftFilter = 'ITEM'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      UiSectionCard(
                        child: filtered.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(20),
                                child: Center(
                                  child: Text(
                                    'Chưa có bản ghi quà mừng phù hợp.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: ui.textMuted,
                                    ),
                                  ),
                                ),
                              )
                            : Column(
                                children: [
                                  for (var i = 0;
                                      i < filtered.take(25).length;
                                      i++) ...[
                                    if (i > 0)
                                      Divider(height: 1, color: ui.divider),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 11,
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  filtered[i].giverName,
                                                  style: TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w500,
                                                    color: ui.textPrimary,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  [
                                                    filtered[i].method,
                                                    if (filtered[i]
                                                            .amountReceived !=
                                                        null)
                                                      '${_vnd.format(filtered[i].amountReceived)} đ'
                                                    else if (filtered[i]
                                                            .amountExpected !=
                                                        null)
                                                      '${_vnd.format(filtered[i].amountExpected)} đ'
                                                    else if (filtered[i]
                                                            .itemName !=
                                                        null)
                                                      filtered[i].itemName!
                                                    else
                                                      'Chưa nhập số tiền',
                                                  ].join(' · '),
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    color: ui.textMuted,
                                                    fontFeatures:
                                                        AppUiTokens.tabularNums,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          if (filtered[i].needsConfirmation &&
                                              widget.canEdit)
                                            UiPrimaryButton(
                                              label: filtered[i].method == 'ITEM'
                                                  ? 'Đã nhận'
                                                  : 'Xác nhận',
                                              compact: true,
                                              onPressed: _busy
                                                  ? null
                                                  : () =>
                                                      filtered[i].method == 'ITEM'
                                                          ? _receiveGift(
                                                              filtered[i],
                                                            )
                                                          : _confirmGift(
                                                              filtered[i],
                                                            ),
                                            )
                                          else
                                            UiStatusPill(
                                              text: filtered[i]
                                                      .needsConfirmation
                                                  ? 'Chờ duyệt'
                                                  : 'Đã nhận',
                                              background: filtered[i]
                                                      .needsConfirmation
                                                  ? ui.amberBg
                                                  : ui.emeraldBg,
                                              foreground: filtered[i]
                                                      .needsConfirmation
                                                  ? ui.amberText
                                                  : ui.emeraldText,
                                            ),
                                          if (widget.canEdit)
                                            PopupMenuButton<String>(
                                              tooltip: 'Thao tác',
                                              padding: EdgeInsets.zero,
                                              icon: Icon(
                                                Icons.more_vert_rounded,
                                                size: 18,
                                                color: ui.textMuted,
                                              ),
                                              onSelected: (action) {
                                                if (action == 'receive') {
                                                  _receiveGift(filtered[i]);
                                                } else if (action == 'cancel') {
                                                  _cancelGift(filtered[i]);
                                                }
                                              },
                                              itemBuilder: (_) => [
                                                if (filtered[i]
                                                    .needsConfirmation)
                                                  const PopupMenuItem(
                                                    value: 'receive',
                                                    child: Text(
                                                      'Đánh dấu đã nhận',
                                                    ),
                                                  ),
                                                const PopupMenuItem(
                                                  value: 'cancel',
                                                  child: Text(
                                                    'Hủy bản ghi này',
                                                  ),
                                                ),
                                              ],
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                      ),
                    ],
                  ),
                );
              },
            ) ??
            const SizedBox.shrink(),
      ],
    );
  }
}
