import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/config/env_config.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/offline/offline_queue_service.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../shared/ui/app_ui_components.dart';
import '../../../../shared/ui/app_ui_tokens.dart';
import '../../../../shared/widgets/async_value_widget.dart';
import '../../../guest/domain/entities/guest_models.dart';
import '../../../guest/presentation/widgets/studio_invitation_viewer.dart';
import '../../../weddings/domain/wedding_models.dart';
import '../../../weddings/presentation/providers/wedding_providers.dart';
import '../../domain/ops_models.dart';
import '../providers/ops_providers.dart';
import '../widgets/checkin_hub/checkin_hub_view.dart';
import '../widgets/ops_gift_reconciliation_section.dart';
import '../widgets/ops_hand_delivery_section.dart';
import '../widgets/ops_owner_tools_section.dart';

class WeddingOpsShellScreen extends ConsumerStatefulWidget {
  const WeddingOpsShellScreen({
    super.key,
    required this.weddingId,
    this.initialSubTab,
  });

  final String weddingId;
  final String? initialSubTab;

  @override
  ConsumerState<WeddingOpsShellScreen> createState() =>
      _WeddingOpsShellScreenState();
}

class _WeddingOpsShellScreenState extends ConsumerState<WeddingOpsShellScreen>
    with WidgetsBindingObserver {
  int _tabIndex = 0;
  CheckInHubSubTab _hubInitialSubTab = CheckInHubSubTab.groups;
  bool _syncingOffline = false;
  bool _liveAutoRefresh = true;
  bool _appInForeground = true;
  Timer? _liveTimer;

  @override
  void initState() {
    super.initState();
    if (widget.initialSubTab == 'tables') {
      _hubInitialSubTab = CheckInHubSubTab.tables;
    } else if (widget.initialSubTab == 'guests') {
      _hubInitialSubTab = CheckInHubSubTab.guests;
    }
    WidgetsBinding.instance.addObserver(this);
    _startLiveTimer();
  }

  @override
  void dispose() {
    _liveTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (resumed == _appInForeground) return;
    _appInForeground = resumed;
    if (resumed) {
      if (_liveAutoRefresh) {
        _triggerLiveRefresh();
        _startLiveTimer();
      }
    } else {
      _liveTimer?.cancel();
      _liveTimer = null;
    }
  }

  void _startLiveTimer() {
    _liveTimer?.cancel();
    if (!_liveAutoRefresh) return;
    _liveTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (!mounted || !_appInForeground || !_liveAutoRefresh) return;
      _triggerLiveRefresh();
    });
  }

  void _toggleLiveRefresh() {
    setState(() => _liveAutoRefresh = !_liveAutoRefresh);
    if (_liveAutoRefresh) {
      _triggerLiveRefresh();
      _startLiveTimer();
    } else {
      _liveTimer?.cancel();
      _liveTimer = null;
    }
  }

  void _triggerLiveRefresh() {
    final receptions =
        ref.read(receptionsListProvider(widget.weddingId)).valueOrNull ??
            const <ReceptionSummary>[];
    final selectedId = ref.read(selectedReceptionIdProvider(widget.weddingId));
    final activeReceptionId = receptions.isEmpty
        ? null
        : receptions
            .firstWhere(
              (r) => r.id == selectedId,
              orElse: () => receptions.first,
            )
            .id;

    ref.invalidate(opsUnreadCountProvider(widget.weddingId));

    final access = ref
        .read(
          weddingAccessProvider(
            (weddingId: widget.weddingId, receptionId: activeReceptionId),
          ),
        )
        .valueOrNull;
    if (access != null) {
      final tabs = access.shellNavTabs();
      if (tabs.isNotEmpty) {
        final activeTab = tabs[_tabIndex.clamp(0, tabs.length - 1)];
        final key = (
          weddingId: widget.weddingId,
          receptionId: activeReceptionId,
        );
        switch (activeTab) {
          case OpsTab.checkin:
          case OpsTab.seating:
          case OpsTab.walkin:
            ref.invalidate(opsSeatingPlanProvider(key));
            ref.invalidate(opsArrivalsProvider(key));
          case OpsTab.gifts:
            if (access.canViewGiftTotals) {
              ref.invalidate(opsGiftSummaryProvider(widget.weddingId));
              ref.invalidate(opsGiftListProvider(widget.weddingId));
            }
          case OpsTab.control:
            ref.invalidate(opsNotificationsProvider(widget.weddingId));
            ref.invalidate(opsRsvpRequestsProvider(key));
            if (activeReceptionId != null) {
              ref.invalidate(
                opsPostReceptionSummaryProvider(
                  (weddingId: widget.weddingId, receptionId: activeReceptionId),
                ),
              );
            }
        }
      }
    }

    final hasPendingOffline = ref
        .read(offlineQueueProvider)
        .any((op) => op.weddingId == widget.weddingId);
    if (hasPendingOffline && !_syncingOffline) {
      unawaited(_syncOfflineQueue(silent: true));
    }
  }

  Future<void> _syncOfflineQueue({bool silent = false}) async {
    if (_syncingOffline) return;
    setState(() => _syncingOffline = true);
    try {
      final repo = ref.read(opsRepositoryProvider);
      final result = await ref
          .read(offlineQueueProvider.notifier)
          .syncAll(repo.executeOfflineOperation, weddingId: widget.weddingId);
      if (mounted && (!silent || result.synced > 0)) {
        context.showSnackBar(
          result.failed == 0
              ? 'Đã đồng bộ xong ${result.synced} thao tác offline!'
              : 'Đã đồng bộ ${result.synced}, còn ${result.failed} thao tác chưa gửi được.',
          isError: !silent && result.failed > 0,
        );
      }
    } finally {
      if (mounted) setState(() => _syncingOffline = false);
    }
  }

  void _selectTab(List<OpsTab> tabs, OpsTab target) {
    var mappedTab = target;
    var nextSubTab = _hubInitialSubTab;
    if (target == OpsTab.seating) {
      mappedTab = OpsTab.checkin;
      nextSubTab = CheckInHubSubTab.tables;
    } else if (target == OpsTab.walkin || target == OpsTab.checkin) {
      mappedTab = OpsTab.checkin;
      nextSubTab = CheckInHubSubTab.groups;
    }
    final idx = tabs.indexOf(mappedTab);
    if (idx >= 0) {
      setState(() {
        _tabIndex = idx;
        _hubInitialSubTab = nextSubTab;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final receptionsAsync = ref.watch(receptionsListProvider(widget.weddingId));
    final selectedReceptionId =
        ref.watch(selectedReceptionIdProvider(widget.weddingId));
    final unreadCount =
        ref.watch(opsUnreadCountProvider(widget.weddingId)).valueOrNull ?? 0;
    final offlineItems = ref
        .watch(offlineQueueProvider)
        .where((op) => op.weddingId == widget.weddingId)
        .toList();

    final receptions = receptionsAsync.valueOrNull ?? const <ReceptionSummary>[];
    final activeReception = receptions.isEmpty
        ? null
        : receptions.firstWhere(
            (r) => r.id == selectedReceptionId,
            orElse: () => receptions.first,
          );
    final activeReceptionId = activeReception?.id;

    final accessAsync = ref.watch(
      weddingAccessProvider(
        (weddingId: widget.weddingId, receptionId: activeReceptionId),
      ),
    );
    final canPop = Navigator.of(context).canPop();
    final onBack = canPop ? () => Navigator.of(context).maybePop() : null;

    return Scaffold(
      backgroundColor: ui.bg,
      body: AsyncValueWidget<WeddingAccess>(
        value: accessAsync,
        onRetry: () => ref.invalidate(
          weddingAccessProvider(
            (weddingId: widget.weddingId, receptionId: activeReceptionId),
          ),
        ),
        data: (access) {
          final tabs = access.shellNavTabs();
          final safeIndex = _tabIndex.clamp(0, tabs.length - 1);
          final activeTab = tabs[safeIndex];

          return Column(
            children: [
              if (offlineItems.isNotEmpty)
                Container(
                  color: ui.amberBg,
                  padding: EdgeInsets.fromLTRB(
                    16,
                    MediaQuery.of(context).padding.top + 6,
                    12,
                    6,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.cloud_off_rounded,
                        size: 16,
                        color: ui.amberText,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${offlineItems.length} thao tác chờ đồng bộ (mất sóng)',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: ui.amberText,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _syncingOffline ? null : _syncOfflineQueue,
                        style: TextButton.styleFrom(
                          foregroundColor: ui.amberText,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          _syncingOffline ? 'Đang gửi...' : 'Đồng bộ ngay',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: switch (activeTab) {
                  OpsTab.checkin ||
                  OpsTab.walkin ||
                  OpsTab.seating =>
                    CheckInHubView(
                      weddingId: widget.weddingId,
                      reception: activeReception,
                      access: access,
                      initialSubTab: _hubInitialSubTab,
                      onBack: onBack,
                      liveAutoRefresh: _liveAutoRefresh,
                      onToggleLive: _toggleLiveRefresh,
                      safeTop: offlineItems.isEmpty,
                    ),
                  OpsTab.gifts => _GiftDeskTab(
                      weddingId: widget.weddingId,
                      reception: activeReception,
                      access: access,
                      onBack: onBack,
                      safeTop: offlineItems.isEmpty,
                    ),
                  OpsTab.control => _ControlAndNotificationsTab(
                      weddingId: widget.weddingId,
                      reception: activeReception,
                      receptions: receptions,
                      onSelectReception: (id) {
                        ref
                            .read(
                              selectedReceptionIdProvider(widget.weddingId)
                                  .notifier,
                            )
                            .state = id;
                      },
                      access: access,
                      onJumpToTab: (tab) => _selectTab(tabs, tab),
                      onBack: onBack,
                      safeTop: offlineItems.isEmpty,
                    ),
                },
              ),
              if (receptions.length > 1 && activeTab == OpsTab.checkin)
                Container(
                  height: 40,
                  decoration: BoxDecoration(
                    color: ui.surfaceMuted,
                    border: Border(top: BorderSide(color: ui.divider)),
                  ),
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    itemCount: receptions.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (context, index) {
                      final r = receptions[index];
                      return UiFilterPill(
                        label: r.name,
                        selected: r.id == activeReceptionId,
                        onTap: () {
                          ref
                              .read(
                                selectedReceptionIdProvider(widget.weddingId)
                                    .notifier,
                              )
                              .state = r.id;
                        },
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
      bottomNavigationBar: accessAsync.whenOrNull(
        data: (access) {
          final tabs = access.shellNavTabs();
          if (tabs.length < 2) return null;
          final safeIndex = _tabIndex.clamp(0, tabs.length - 1);
          return UiMinimalNavBar(
            selectedIndex: safeIndex,
            onSelected: (idx) => setState(() => _tabIndex = idx),
            items: tabs.map((t) => _navItemFor(t, unreadCount)).toList(),
          );
        },
      ),
    );
  }

  ({IconData icon, IconData? activeIcon, String label, int badge}) _navItemFor(
    OpsTab tab,
    int unreadCount,
  ) {
    return switch (tab) {
      OpsTab.checkin || OpsTab.walkin || OpsTab.seating => (
          icon: Icons.qr_code_scanner_rounded,
          activeIcon: Icons.qr_code_scanner_rounded,
          label: 'Đón khách',
          badge: 0,
        ),
      OpsTab.gifts => (
          icon: Icons.card_giftcard_outlined,
          activeIcon: Icons.card_giftcard_rounded,
          label: 'Quà mừng',
          badge: 0,
        ),
      OpsTab.control => (
          icon: Icons.tune_outlined,
          activeIcon: Icons.tune_rounded,
          label: 'Điều hành',
          badge: unreadCount,
        ),
    };
  }
}

// ---------------------------------------------------------------------------
// Gift Desk Tab — 2-segment Minimalist Design (Ghi nhận / Đối soát)
// ---------------------------------------------------------------------------

enum _GiftSubTab { record, reconcile }

class _GiftDeskTab extends ConsumerStatefulWidget {
  const _GiftDeskTab({
    required this.weddingId,
    required this.reception,
    required this.access,
    this.onBack,
    this.safeTop = true,
  });

  final String weddingId;
  final ReceptionSummary? reception;
  final WeddingAccess access;
  final VoidCallback? onBack;
  final bool safeTop;

  @override
  ConsumerState<_GiftDeskTab> createState() => _GiftDeskTabState();
}

class _GiftDeskTabState extends ConsumerState<_GiftDeskTab> {
  _GiftSubTab _subTab = _GiftSubTab.record;
  final _giverController = TextEditingController();
  final _amountController = TextEditingController();
  final _itemNameController = TextEditingController();
  final _noteController = TextEditingController();
  String _method = 'CASH';
  bool _saving = false;
  final List<({String giver, int amount, String method})> _recentRecorded = [];
  final _vndFmt = NumberFormat.decimalPattern('vi_VN');

  @override
  void initState() {
    super.initState();
    final canRecord = widget.access.can(WeddingPermissions.giftRecord) ||
        widget.access.can(WeddingPermissions.giftEdit);
    if (!canRecord && widget.access.canViewGiftTotals) {
      _subTab = _GiftSubTab.reconcile;
    }
  }

  @override
  void dispose() {
    _giverController.dispose();
    _amountController.dispose();
    _itemNameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submitGift() async {
    final giver = _giverController.text.trim();
    final digits = _amountController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final amount = int.tryParse(digits) ?? 0;
    final itemName = _itemNameController.text.trim();

    if (giver.isEmpty ||
        (_method == 'ITEM' && itemName.isEmpty) ||
        (_method != 'ITEM' && amount <= 0)) {
      context.showSnackBar(
        _method == 'ITEM'
            ? 'Hãy nhập tên người mừng và tên quà hiện vật.'
            : 'Hãy nhập tên người mừng và số tiền hợp lệ.',
        isError: true,
      );
      return;
    }

    setState(() => _saving = true);
    final idempotencyKey =
        'mobile_desk_gift_${DateTime.now().millisecondsSinceEpoch}';
    try {
      await ref.read(opsRepositoryProvider).recordGift(
            weddingId: widget.weddingId,
            receptionId: widget.reception?.id,
            giverName: giver,
            method: _method,
            amountVnd: _method == 'ITEM' ? null : amount,
            itemName: _method == 'ITEM' ? itemName : null,
            note: _noteController.text,
            idempotencyKey: idempotencyKey,
          );
      setState(() {
        _recentRecorded.insert(
          0,
          (giver: giver, amount: amount, method: _method),
        );
        _giverController.clear();
        _amountController.clear();
        _itemNameController.clear();
        _noteController.clear();
      });
      if (widget.access.canViewGiftTotals) {
        ref.invalidate(opsGiftSummaryProvider(widget.weddingId));
        ref.invalidate(opsGiftListProvider(widget.weddingId));
      }
      if (mounted) {
        context.showSnackBar('Đã ghi nhận mừng cưới của "$giver".');
      }
    } on NetworkFailure {
      await ref.read(offlineQueueProvider.notifier).enqueue(
            OfflineOperation(
              id: idempotencyKey,
              type: OfflineOpType.giftDesk,
              weddingId: widget.weddingId,
              receptionId: widget.reception?.id,
              label: 'Quà mừng: $giver ($_method)',
              payload: {
                'giverName': giver,
                'method': _method,
                'amountVnd': _method == 'ITEM' ? null : amount,
                'itemName': _method == 'ITEM' ? itemName : null,
                'note': _noteController.text,
              },
              createdAt: DateTime.now(),
            ),
          );
      setState(() {
        _giverController.clear();
        _amountController.clear();
        _itemNameController.clear();
        _noteController.clear();
      });
      if (mounted) {
        context.showSnackBar(
          'Mất mạng — đã lưu quà mừng của "$giver" vào hàng đợi offline!',
        );
      }
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final canRecord = widget.access.can(WeddingPermissions.giftRecord) ||
        widget.access.can(WeddingPermissions.giftEdit);
    final canViewTotals = widget.access.canViewGiftTotals;
    final showSegments = canRecord && canViewTotals;

    return Column(
      children: [
        UiStickyHeader(
          safeTop: widget.safeTop,
          kicker: '${widget.reception?.name ?? 'LỄ CƯỚI'} · QUÀ MỪNG',
          title: 'Bàn lễ tân & Quà mừng',
          leading: widget.onBack != null
              ? InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: widget.onBack,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.chevron_left_rounded,
                      size: 22,
                      color: ui.textSecondary,
                    ),
                  ),
                )
              : null,
          trailing: !canViewTotals
              ? UiStatusPill(
                  text: 'Ẩn tổng',
                  background: ui.blueBg,
                  foreground: ui.blueText,
                  roundedFull: true,
                )
              : null,
          bottom: showSegments
              ? UiSegmentedControl<_GiftSubTab>(
                  selected: _subTab,
                  items: const [
                    (value: _GiftSubTab.record, label: 'Ghi nhận nhanh'),
                    (value: _GiftSubTab.reconcile, label: 'Sổ & Đối soát'),
                  ],
                  onChanged: (v) => setState(() => _subTab = v),
                )
              : null,
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_subTab == _GiftSubTab.reconcile && canViewTotals)
                OpsGiftReconciliationSection(
                  weddingId: widget.weddingId,
                  canEdit: widget.access.isOwner ||
                      widget.access.can(WeddingPermissions.giftEdit),
                )
              else ...[
                if (!canViewTotals) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: ui.blueBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.visibility_off_outlined,
                          size: 16,
                          color: ui.blueText,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Chế độ ghi nhận bảo mật (GIFT_RECORD): chỉ nhập phong bì, tổng tiền mừng chỉ hiển thị cho Chủ tiệc.',
                            style: TextStyle(fontSize: 11.5, color: ui.blueText),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                const UiSectionHeading('Ghi nhận phong bì / quà mừng'),
                const SizedBox(height: 8),
                UiSectionCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _giverController,
                        decoration: const InputDecoration(
                          labelText: 'Tên khách / gia đình mừng',
                          hintText: 'VD: Gia đình chú Bảy',
                        ),
                      ),
                      const SizedBox(height: 12),
                      UiSegmentedControl<String>(
                        selected: _method,
                        items: const [
                          (value: 'CASH', label: 'Tiền mặt'),
                          (value: 'TRANSFER', label: 'Chuyển khoản'),
                          (value: 'ITEM', label: 'Hiện vật'),
                        ],
                        onChanged: (v) => setState(() => _method = v),
                      ),
                      const SizedBox(height: 12),
                      if (_method == 'ITEM')
                        TextField(
                          controller: _itemNameController,
                          decoration: const InputDecoration(
                            labelText: 'Tên quà hiện vật',
                            hintText: 'VD: 1 chỉ vàng SJC',
                          ),
                        )
                      else ...[
                        TextField(
                          controller: _amountController,
                          keyboardType: TextInputType.number,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: ui.textPrimary,
                            fontFeatures: AppUiTokens.tabularNums,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Số tiền (VNĐ)',
                            hintText: '1000000',
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            for (final entry in const [
                              (500000, '500k'),
                              (1000000, '1tr'),
                              (2000000, '2tr'),
                              (5000000, '5tr'),
                            ]) ...[
                              if (entry.$1 != 500000) const SizedBox(width: 6),
                              Expanded(
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () => _amountController.text =
                                      '${entry.$1}',
                                  child: Container(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 8),
                                    decoration: BoxDecoration(
                                      color: ui.surfaceMuted,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: ui.border),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      entry.$2,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: ui.textPrimary,
                                        fontFeatures: AppUiTokens.tabularNums,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextField(
                        controller: _noteController,
                        decoration: const InputDecoration(
                          labelText: 'Ghi chú (tùy chọn)',
                        ),
                      ),
                      const SizedBox(height: 16),
                      UiPrimaryButton(
                        label: 'Lưu quà mừng',
                        icon: Icons.check_rounded,
                        loading: _saving,
                        onPressed: _submitGift,
                      ),
                    ],
                  ),
                ),
                if (_recentRecorded.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  UiSectionHeading(
                    'Đã ghi trong phiên này (${_recentRecorded.length})',
                  ),
                  const SizedBox(height: 8),
                  UiSectionCard(
                    child: Column(
                      children: [
                        for (var i = 0; i < _recentRecorded.length; i++) ...[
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
                                        _recentRecorded[i].giver,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w500,
                                          color: ui.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        _recentRecorded[i].method,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: ui.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (canViewTotals)
                                  Text(
                                    '${_vndFmt.format(_recentRecorded[i].amount)} đ',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: ui.emeraldText,
                                      fontFeatures: AppUiTokens.tabularNums,
                                    ),
                                  )
                                else
                                  Icon(
                                    Icons.check_circle_rounded,
                                    size: 18,
                                    color: ui.emeraldSolid,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Control Center Tab — 3-Segment Minimalist Design (Tổng quan / Duyệt & Thiệp / Thông báo)
// ---------------------------------------------------------------------------

enum _ControlSubTab { overview, approvals, alerts }

class _ControlAndNotificationsTab extends ConsumerStatefulWidget {
  const _ControlAndNotificationsTab({
    required this.weddingId,
    required this.reception,
    required this.receptions,
    required this.onSelectReception,
    required this.access,
    required this.onJumpToTab,
    this.onBack,
    this.safeTop = true,
  });

  final String weddingId;
  final ReceptionSummary? reception;
  final List<ReceptionSummary> receptions;
  final ValueChanged<String> onSelectReception;
  final WeddingAccess access;
  final ValueChanged<OpsTab> onJumpToTab;
  final VoidCallback? onBack;
  final bool safeTop;

  @override
  ConsumerState<_ControlAndNotificationsTab> createState() =>
      _ControlAndNotificationsTabState();
}

class _ControlAndNotificationsTabState
    extends ConsumerState<_ControlAndNotificationsTab> {
  _ControlSubTab _subTab = _ControlSubTab.overview;
  bool _busy = false;
  String _notifFilter = 'ALL';

  Future<void> _handleNotificationTap(OpsNotificationItem item) async {
    if (!item.isRead) {
      try {
        await ref.read(opsRepositoryProvider).markNotificationRead(item.id);
        ref.invalidate(opsNotificationsProvider(widget.weddingId));
        ref.invalidate(opsUnreadCountProvider(widget.weddingId));
      } catch (_) {}
    }
    if (item.type.startsWith('GIFT_')) {
      widget.onJumpToTab(OpsTab.gifts);
    } else if (item.type == 'CHECKIN_NO_SEAT' ||
        item.type == 'RESERVE_TABLE_OPENED' ||
        item.type == 'CAPACITY_EXCEEDED') {
      widget.onJumpToTab(OpsTab.seating);
    } else if (item.type == 'ARRIVAL_PENDING_REVIEW') {
      widget.onJumpToTab(OpsTab.walkin);
    } else if (item.type == 'VIP_GUEST_ARRIVED' ||
        item.type == 'DUPLICATE_QR_ALERT' ||
        item.type == 'EXCEPTION_ARRIVAL') {
      widget.onJumpToTab(OpsTab.checkin);
    }
  }

  Future<void> _startReception() async {
    final reception = widget.reception;
    if (reception == null) return;
    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).startReception(
            weddingId: widget.weddingId,
            receptionId: reception.id,
          );
      ref.invalidate(receptionsListProvider(widget.weddingId));
      if (mounted) {
        context.showSnackBar('Đã bật chế độ đón khách cho ${reception.name}!');
      }
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setSeatingPublished(bool publish) async {
    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).setSeatingPublished(
            weddingId: widget.weddingId,
            receptionId: widget.reception?.id,
            publish: publish,
          );
      if (mounted) {
        context.showSnackBar(
          publish
              ? 'Đã công bố sơ đồ chỗ ngồi cho khách mời.'
              : 'Đã tạm ẩn sơ đồ chỗ ngồi với khách mời.',
        );
      }
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openInvitationPreview() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _HostInvitationPreviewScreen(
          weddingId: widget.weddingId,
          reception: widget.reception,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final notificationsAsync =
        ref.watch(opsNotificationsProvider(widget.weddingId));

    return Column(
      children: [
        UiStickyHeader(
          safeTop: widget.safeTop,
          kicker: widget.access.isOwner ? 'CHỦ TIỆC · ĐIỀU HÀNH' : 'ĐỒNG TỔ CHỨC',
          title: 'Trung tâm điều hành',
          leading: widget.onBack != null
              ? InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: widget.onBack,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.chevron_left_rounded,
                      size: 22,
                      color: ui.textSecondary,
                    ),
                  ),
                )
              : null,
          trailing: UiStatusPill(
            text: widget.access.isOwner ? 'Chủ tiệc' : 'Co-host',
            background: widget.access.isOwner ? ui.ctaBg : ui.blueBg,
            foreground: widget.access.isOwner ? ui.ctaFg : ui.blueText,
            roundedFull: true,
          ),
          bottom: UiSegmentedControl<_ControlSubTab>(
            selected: _subTab,
            items: const [
              (value: _ControlSubTab.overview, label: 'Tổng quan'),
              (value: _ControlSubTab.approvals, label: 'Duyệt & Thiệp'),
              (value: _ControlSubTab.alerts, label: 'Thông báo'),
            ],
            onChanged: (v) => setState(() => _subTab = v),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(opsNotificationsProvider(widget.weddingId));
              ref.invalidate(receptionsListProvider(widget.weddingId));
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (widget.receptions.length > 1) ...[
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final r in widget.receptions) ...[
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: UiFilterPill(
                              label: r.name,
                              selected: r.id == widget.reception?.id,
                              onTap: () => widget.onSelectReception(r.id),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                if (_subTab == _ControlSubTab.overview) ...[
                  if (widget.access.isOwner) ...[
                    const UiSectionHeading('Điều khiển buổi tiệc'),
                    const SizedBox(height: 8),
                    UiSectionCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (widget.reception != null &&
                              !widget.reception!.isReceiving &&
                              !widget.reception!.isFinalized) ...[
                            UiPrimaryButton(
                              label:
                                  'Bắt đầu đón khách · ${widget.reception!.name}',
                              icon: Icons.play_arrow_rounded,
                              loading: _busy,
                              onPressed: _startReception,
                            ),
                            const SizedBox(height: 10),
                          ],
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _busy
                                      ? null
                                      : () => _setSeatingPublished(true),
                                  icon: const Icon(Icons.public_rounded, size: 16),
                                  label: const Text('Công bố sơ đồ'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _busy
                                      ? null
                                      : () => _setSeatingPublished(false),
                                  icon: const Icon(
                                    Icons.visibility_off_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Ẩn sơ đồ'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (widget.access.isOwner ||
                      widget.access.can(WeddingPermissions.weddingEdit) ||
                      widget.access.can(WeddingPermissions.invitationSend)) ...[
                    const UiSectionHeading('Thiệp mời điện tử'),
                    const SizedBox(height: 8),
                    UiSectionCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: ui.roseTintBg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: ui.roseTintBorder),
                            ),
                            child: Icon(
                              Icons.mail_outline_rounded,
                              size: 19,
                              color: ui.roseAccent,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Xem trước mẫu thiệp mời',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: ui.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  widget.reception != null
                                      ? 'Bản thiết kế hiển thị cho khách · ${widget.reception!.name}'
                                      : 'Xem bìa mở thiệp & bố cục thiết kế Studio',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: ui.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: _openInvitationPreview,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('Xem thiệp'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  OpsOwnerToolsSection(
                    weddingId: widget.weddingId,
                    reception: widget.reception,
                    access: widget.access,
                    mode: OpsOwnerToolsMode.overviewOnly,
                  ),
                  const UiSectionHeading('Quyền hạn hiện tại'),
                  const SizedBox(height: 8),
                  UiSectionCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.access.isOwner
                              ? 'Toàn quyền Chủ tiệc'
                              : 'Đồng tổ chức (${widget.access.permissions.length} quyền)',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: ui.textPrimary,
                          ),
                        ),
                        if (!widget.access.isOwner) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: widget.access.permissions
                                .map(
                                  (p) => UiStatusPill(
                                    text: p,
                                    background: ui.surfaceSubtle,
                                    foreground: ui.textSecondary,
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ] else if (_subTab == _ControlSubTab.approvals) ...[
                  OpsOwnerToolsSection(
                    weddingId: widget.weddingId,
                    reception: widget.reception,
                    access: widget.access,
                    mode: OpsOwnerToolsMode.rsvpOnly,
                  ),
                  if (widget.reception != null &&
                      widget.access.can(WeddingPermissions.guestEdit))
                    OpsHandDeliverySection(
                      weddingId: widget.weddingId,
                      receptionId: widget.reception!.id,
                    ),
                ] else ...[
                  OpsOwnerToolsSection(
                    weddingId: widget.weddingId,
                    reception: widget.reception,
                    access: widget.access,
                    mode: OpsOwnerToolsMode.coHostsOnly,
                  ),
                  const UiSectionHeading('Thông báo vận hành'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final entry in const [
                        ('ALL', 'Tất cả'),
                        ('ACTION', 'Cần xử lý'),
                        ('UNREAD', 'Chưa đọc'),
                      ]) ...[
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: UiFilterPill(
                            label: entry.$2,
                            selected: _notifFilter == entry.$1,
                            onTap: () =>
                                setState(() => _notifFilter = entry.$1),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  AsyncValueWidget<List<OpsNotificationItem>>(
                    value: notificationsAsync,
                    onRetry: () => ref
                        .invalidate(opsNotificationsProvider(widget.weddingId)),
                    data: (items) {
                      final visible = items.where((n) {
                        if (_notifFilter == 'ACTION') return n.isActionRequired;
                        if (_notifFilter == 'UNREAD') return !n.isRead;
                        return true;
                      }).toList();
                      return UiSectionCard(
                        child: visible.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(20),
                                child: Center(
                                  child: Text(
                                    'Không có thông báo phù hợp.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: ui.textMuted,
                                    ),
                                  ),
                                ),
                              )
                            : Column(
                                children: [
                                  for (var i = 0; i < visible.length; i++) ...[
                                    if (i > 0)
                                      Divider(height: 1, color: ui.divider),
                                    InkWell(
                                      onTap: () =>
                                          _handleNotificationTap(visible[i]),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              margin: const EdgeInsets.only(
                                                top: 5,
                                              ),
                                              width: 8,
                                              height: 8,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: visible[i].isRead
                                                    ? ui.border
                                                    : ui.emeraldSolid,
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    visible[i].title,
                                                    style: TextStyle(
                                                      fontSize: 13.5,
                                                      fontWeight:
                                                          visible[i].isRead
                                                              ? FontWeight.w500
                                                              : FontWeight.w600,
                                                      color: ui.textPrimary,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    visible[i].message,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: ui.textMuted,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            if (visible[i].isActionRequired) ...[
                                              const SizedBox(width: 8),
                                              UiStatusPill(
                                                text: 'Cần xử lý',
                                                background: ui.amberBg,
                                                foreground: ui.amberText,
                                              ),
                                            ],
                                          ],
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
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _HostInvitationPreviewScreen extends ConsumerWidget {
  const _HostInvitationPreviewScreen({
    required this.weddingId,
    required this.reception,
  });

  final String weddingId;
  final ReceptionSummary? reception;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final key = (weddingId: weddingId, receptionId: reception?.id);
    final previewAsync = ref.watch(opsInvitationPreviewProvider(key));
    final webBaseUrl = ref.watch(studioWebBaseUrlProvider);
    final apiOrigin = ref.watch(studioApiOriginProvider);

    return Scaffold(
      backgroundColor: ui.bg,
      body: Column(
        children: [
          UiStickyHeader(
            kicker: reception?.name ?? 'THIỆP MỜI',
            title: 'Xem trước thiệp mời',
            leading: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => Navigator.of(context).maybePop(),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.chevron_left_rounded,
                  size: 22,
                  color: ui.textSecondary,
                ),
              ),
            ),
          ),
          Expanded(
            child: AsyncValueWidget<GuestInvitationDetail>(
              value: previewAsync,
              onRetry: () => ref.invalidate(opsInvitationPreviewProvider(key)),
              data: (detail) {
                final hasDesign = detail.document?.hasRenderableContent == true;
                if (!hasDesign) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: UiSectionCard(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.design_services_outlined,
                              size: 32,
                              color: ui.textMuted,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Chưa có bản thiết kế thiệp Studio',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: ui.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Hãy chọn mẫu và thiết kế thiệp trên InviteMe Web Studio, sau đó quay lại đây để xem trước trên di động.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: ui.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    StudioInvitationViewer(
                      detail: detail,
                      webBaseUrl: webBaseUrl,
                      apiOrigin: apiOrigin,
                      isHostPreview: true,
                      onOpenRsvp: () => context.showSnackBar(
                        'Đây là bản xem trước — khách bấm nút này sẽ mở màn hình RSVP.',
                      ),
                      onOpenGifts: () => context.showSnackBar(
                        'Đây là bản xem trước — khách bấm nút này sẽ mở mục Mừng cưới.',
                      ),
                      onOpenWishes: () => context.showSnackBar(
                        'Đây là bản xem trước — khách bấm nút này sẽ mở Sổ lưu bút.',
                      ),
                      onAddToCalendar: () => context.showSnackBar(
                        'Đây là bản xem trước — khách bấm nút này sẽ thêm lịch cưới.',
                      ),
                      onOpenMaps: () => context.showSnackBar(
                        'Đây là bản xem trước — khách bấm nút này sẽ mở Google Maps.',
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
