import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../shared/widgets/async_value_widget.dart';
import '../../../weddings/domain/wedding_models.dart';
import '../../../weddings/presentation/providers/wedding_providers.dart';
import '../../domain/ops_models.dart';
import '../providers/ops_providers.dart';
import '../widgets/ops_gift_reconciliation_section.dart';
import '../widgets/ops_owner_tools_section.dart';

class WeddingOpsShellScreen extends ConsumerStatefulWidget {
  const WeddingOpsShellScreen({
    super.key,
    required this.weddingId,
  });

  final String weddingId;

  @override
  ConsumerState<WeddingOpsShellScreen> createState() =>
      _WeddingOpsShellScreenState();
}

class _WeddingOpsShellScreenState extends ConsumerState<WeddingOpsShellScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final receptionsAsync = ref.watch(receptionsListProvider(widget.weddingId));
    final selectedReceptionId =
        ref.watch(selectedReceptionIdProvider(widget.weddingId));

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

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Vận hành buổi tiệc'),
            if (activeReception != null)
              Text(
                activeReception.name,
                style: context.textTheme.bodySmall,
              ),
          ],
        ),
        actions: [
          if (accessAsync.valueOrNull != null)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: Chip(
                visualDensity: VisualDensity.compact,
                backgroundColor: accessAsync.valueOrNull!.isOwner
                    ? AppColors.brideSoft
                    : AppColors.groomSoft,
                label: Text(
                  accessAsync.valueOrNull!.isOwner
                      ? 'Chủ tiệc'
                      : 'Đồng tổ chức',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: accessAsync.valueOrNull!.isOwner
                        ? AppColors.primary
                        : AppColors.secondary,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: AsyncValueWidget<WeddingAccess>(
        value: accessAsync,
        onRetry: () => ref.invalidate(
          weddingAccessProvider(
            (weddingId: widget.weddingId, receptionId: activeReceptionId),
          ),
        ),
        data: (access) {
          final tabs = access.allowedTabs();
          final safeIndex = _tabIndex.clamp(0, tabs.length - 1);
          final activeTab = tabs[safeIndex];

          return Column(
            children: [
              if (receptions.length > 1)
                SizedBox(
                  height: 48,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 6,
                    ),
                    itemCount: receptions.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: AppSpacing.xs),
                    itemBuilder: (context, index) {
                      final r = receptions[index];
                      final isSelected = r.id == activeReceptionId;
                      return ChoiceChip(
                        label: Text(r.name),
                        selected: isSelected,
                        onSelected: (_) {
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
              Expanded(
                child: switch (activeTab) {
                  OpsTab.checkin => _CheckInTab(
                      weddingId: widget.weddingId,
                      receptionId: activeReceptionId,
                    ),
                  OpsTab.walkin => _WalkInAndReserveTab(
                      weddingId: widget.weddingId,
                      receptionId: activeReceptionId,
                      access: access,
                    ),
                  OpsTab.seating => _LiveSeatingTab(
                      weddingId: widget.weddingId,
                      receptionId: activeReceptionId,
                      access: access,
                    ),
                  OpsTab.gifts => _GiftDeskTab(
                      weddingId: widget.weddingId,
                      receptionId: activeReceptionId,
                      access: access,
                    ),
                  OpsTab.control => _ControlAndNotificationsTab(
                      weddingId: widget.weddingId,
                      reception: activeReception,
                      access: access,
                    ),
                },
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: accessAsync.whenOrNull(
        data: (access) {
          final tabs = access.allowedTabs();
          if (tabs.length < 2) return null;
          final safeIndex = _tabIndex.clamp(0, tabs.length - 1);
          return NavigationBar(
            selectedIndex: safeIndex,
            onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
            destinations: tabs.map(_navDestinationFor).toList(),
          );
        },
      ),
    );
  }

  NavigationDestination _navDestinationFor(OpsTab tab) {
    return switch (tab) {
      OpsTab.checkin => const NavigationDestination(
          icon: Icon(Icons.qr_code_scanner_rounded),
          label: 'Check-in',
        ),
      OpsTab.walkin => const NavigationDestination(
          icon: Icon(Icons.person_add_alt_1_rounded),
          label: 'Vãng lai',
        ),
      OpsTab.seating => const NavigationDestination(
          icon: Icon(Icons.table_restaurant_rounded),
          label: 'Sơ đồ',
        ),
      OpsTab.gifts => const NavigationDestination(
          icon: Icon(Icons.card_giftcard_rounded),
          label: 'Quà mừng',
        ),
      OpsTab.control => const NavigationDestination(
          icon: Icon(Icons.tune_rounded),
          label: 'Điều hành',
        ),
    };
  }
}

// ---------------------------------------------------------------------------
// 1. Check-in Tab (QR code lookup + Name/Phone Search + Multi-place Check-in)
// ---------------------------------------------------------------------------

class _CheckInTab extends ConsumerStatefulWidget {
  const _CheckInTab({
    required this.weddingId,
    required this.receptionId,
  });

  final String weddingId;
  final String? receptionId;

  @override
  ConsumerState<_CheckInTab> createState() => _CheckInTabState();
}

class _CheckInTabState extends ConsumerState<_CheckInTab> {
  final _codeController = TextEditingController();
  final _searchController = TextEditingController();

  bool _busy = false;
  OpsSeatLookupResult? _lookupResult;
  Set<String> _selectedPlaceIds = {};
  List<OpsSearchGuest> _searchResults = const [];
  String? _statusMessage;

  @override
  void dispose() {
    _codeController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _lookupCode() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) return;
    setState(() {
      _busy = true;
      _statusMessage = null;
    });
    try {
      final result = await ref.read(opsRepositoryProvider).lookupByCode(
            weddingId: widget.weddingId,
            receptionId: widget.receptionId,
            code: code,
          );
      setState(() {
        _lookupResult = result;
        _selectedPlaceIds = result.places
            .where((p) => p.eligible && !p.checkedIn)
            .map((p) => p.placeId)
            .toSet();
      });
    } on AppFailure catch (f) {
      setState(() => _statusMessage = f.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _searchGuests() async {
    final q = _searchController.text.trim();
    if (q.isEmpty) return;
    setState(() {
      _busy = true;
      _statusMessage = null;
    });
    try {
      final results = await ref.read(opsRepositoryProvider).searchGuests(
            weddingId: widget.weddingId,
            receptionId: widget.receptionId,
            query: q,
          );
      setState(() => _searchResults = results);
      if (results.isEmpty) {
        setState(() => _statusMessage = 'Không tìm thấy khách phù hợp "$q".');
      }
    } on AppFailure catch (f) {
      setState(() => _statusMessage = f.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmCheckIn() async {
    final lookup = _lookupResult;
    if (lookup == null || _selectedPlaceIds.isEmpty) return;
    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).checkInPlaces(
            weddingId: widget.weddingId,
            receptionId: widget.receptionId,
            guestId: lookup.guestId,
            placeIds: _selectedPlaceIds.toList(),
          );
      if (!mounted) return;
      context.showSnackBar(
        'Đã check-in ${_selectedPlaceIds.length} khách cho ${lookup.recipientName}!',
      );
      await _lookupCode();
      ref.invalidate(
        opsSeatingPlanProvider(
          (weddingId: widget.weddingId, receptionId: widget.receptionId),
        ),
      );
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Tra cứu mã vé QR / Check-in nhanh',
                  style: context.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _codeController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _lookupCode(),
                        decoration: const InputDecoration(
                          labelText: 'Mã QR / Mã vé mời',
                          hintText: 'Nhập hoặc dán mã từ vé khách',
                          prefixIcon: Icon(Icons.qr_code_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    FilledButton(
                      onPressed: _busy ? null : _lookupCode,
                      child: const Text('Tra cứu'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (_statusMessage != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            _statusMessage!,
            style: TextStyle(color: context.colorScheme.error),
          ),
        ],
        if (_lookupResult != null) ...[
          const SizedBox(height: AppSpacing.md),
          Card(
            color: AppColors.brideSoft,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    [
                      if (_lookupResult!.honorific != null &&
                          _lookupResult!.honorific!.isNotEmpty)
                        _lookupResult!.honorific!,
                      _lookupResult!.recipientName,
                    ].join(' '),
                    style: context.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (_lookupResult!.places.isNotEmpty &&
                      _lookupResult!.places.every((p) => p.checkedIn)) ...[
                    const SizedBox(height: 6),
                    const _AlertBanner(
                      color: AppColors.warning,
                      icon: Icons.warning_amber_rounded,
                      message:
                          'Cảnh báo quét trùng: Tất cả thành viên trong vé này đã check-in trước đó.',
                    ),
                  ],
                  if (_lookupResult!.places
                      .any((p) => p.rsvpStatus == 'DECLINED')) ...[
                    const SizedBox(height: 6),
                    const _AlertBanner(
                      color: AppColors.error,
                      icon: Icons.cancel_outlined,
                      message:
                          'Có thành viên đã báo KHÔNG ĐI RSVP. Kiểm tra ghế trống hoặc ghi nhận tại tab Vãng lai.',
                    ),
                  ],
                  if (_lookupResult!.places
                      .any((p) => p.eligible && p.tableName == null)) ...[
                    const SizedBox(height: 6),
                    const _AlertBanner(
                      color: AppColors.secondary,
                      icon: Icons.event_seat_outlined,
                      message:
                          'Khách chưa được xếp bàn — sau khi check-in hãy mở tab Sơ đồ để xếp ghế nhanh.',
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  ..._lookupResult!.places.map((p) {
                    final checked = _selectedPlaceIds.contains(p.placeId);
                    return CheckboxListTile(
                      value: p.checkedIn || checked,
                      onChanged: p.checkedIn || !p.eligible
                          ? null
                          : (val) {
                              setState(() {
                                if (val == true) {
                                  _selectedPlaceIds.add(p.placeId);
                                } else {
                                  _selectedPlaceIds.remove(p.placeId);
                                }
                              });
                            },
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        p.personName?.isNotEmpty == true
                            ? p.personName!
                            : 'Suất #${p.position} (chưa điền tên)',
                      ),
                      subtitle: Text(
                        [
                          if (p.tableName != null)
                            'Bàn ${p.tableName}${p.seatNumber != null ? " · Ghế ${p.seatNumber}" : ""}'
                          else
                            'Chưa xếp bàn',
                          if (p.checkedIn) 'Đã check-in' else p.rsvpStatus,
                        ].join(' · '),
                      ),
                    );
                  }),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.icon(
                    onPressed: _busy || _selectedPlaceIds.isEmpty
                        ? null
                        : _confirmCheckIn,
                    icon: const Icon(Icons.check_circle_outline_rounded),
                    label: Text(
                      _selectedPlaceIds.isEmpty
                          ? 'Đã check-in đủ'
                          : 'Xác nhận Check-in (${_selectedPlaceIds.length})',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Tìm khách theo tên hoặc số điện thoại',
                  style: context.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _searchGuests(),
                        decoration: const InputDecoration(
                          labelText: 'Tên khách hoặc SĐT',
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    OutlinedButton(
                      onPressed: _busy ? null : _searchGuests,
                      child: const Text('Tìm'),
                    ),
                  ],
                ),
                if (_searchResults.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  ..._searchResults.map(
                    (g) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        [
                          if (g.honorific != null && g.honorific!.isNotEmpty)
                            g.honorific!,
                          g.recipientName,
                        ].join(' '),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        [
                          'Đã đến: ${g.checkedInCount}/${g.expectedPeople}',
                          if (g.tableNames.isNotEmpty)
                            'Bàn: ${g.tableNames.join(", ")}',
                        ].join(' · '),
                      ),
                    ),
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

// ---------------------------------------------------------------------------
// 2. Walk-in & Two-Tier Reserve Table Tab
// ---------------------------------------------------------------------------

class _WalkInAndReserveTab extends ConsumerStatefulWidget {
  const _WalkInAndReserveTab({
    required this.weddingId,
    required this.receptionId,
    required this.access,
  });

  final String weddingId;
  final String? receptionId;
  final WeddingAccess access;

  @override
  ConsumerState<_WalkInAndReserveTab> createState() =>
      _WalkInAndReserveTabState();
}

class _WalkInAndReserveTabState extends ConsumerState<_WalkInAndReserveTab> {
  final _guestNameController = TextEditingController();
  int _peopleCount = 1;
  bool _submitting = false;

  @override
  void dispose() {
    _guestNameController.dispose();
    super.dispose();
  }

  void _refreshAll() {
    final key = (weddingId: widget.weddingId, receptionId: widget.receptionId);
    ref.invalidate(opsArrivalsProvider(key));
    ref.invalidate(opsSeatingPlanProvider(key));
  }

  Future<void> _submitWalkIn() async {
    final name = _guestNameController.text.trim();
    if (name.isEmpty) {
      context.showSnackBar('Hãy nhập tên khách vãng lai.', isError: true);
      return;
    }
    setState(() => _submitting = true);
    try {
      await ref.read(opsRepositoryProvider).recordWalkIn(
            weddingId: widget.weddingId,
            receptionId: widget.receptionId,
            clientId: 'walkin_${DateTime.now().millisecondsSinceEpoch}',
            guestName: name,
            peopleCount: _peopleCount,
          );
      _guestNameController.clear();
      setState(() => _peopleCount = 1);
      _refreshAll();
      if (mounted) {
        context.showSnackBar('Đã ghi nhận khách vãng lai "$name".');
      }
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _openReserveTable(OpsReserveTable table) async {
    setState(() => _submitting = true);
    try {
      await ref.read(opsRepositoryProvider).openReserveTable(
            weddingId: widget.weddingId,
            receptionId: widget.receptionId,
            tableId: table.id,
          );
      _refreshAll();
      if (mounted) {
        context.showSnackBar('Đã mở bàn dự phòng ${table.name}.');
      }
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _deleteEmptyReserve(OpsReserveTable table) async {
    setState(() => _submitting = true);
    try {
      final plan = await ref.read(
        opsSeatingPlanProvider(
          (weddingId: widget.weddingId, receptionId: widget.receptionId),
        ).future,
      );
      await ref.read(opsRepositoryProvider).deleteEmptyReserveTable(
            weddingId: widget.weddingId,
            receptionId: widget.receptionId,
            expectedVersion: plan.version,
            tableId: table.id,
          );
      _refreshAll();
      if (mounted) {
        context.showSnackBar('Đã xóa bàn dự phòng trống ${table.name}.');
      }
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _promptEmergencyReserve() async {
    final reasonController = TextEditingController();
    var capacity = 10;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Kê thêm bàn dự phòng khẩn cấp'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Đã dùng hết số bàn dự phòng đặt trước với nhà hàng. Bàn khẩn cấp sẽ được ghi nhận riêng để đối soát sau tiệc.',
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<int>(
                initialValue: capacity,
                decoration: const InputDecoration(labelText: 'Số ghế / bàn'),
                items: const [6, 8, 10, 12]
                    .map(
                      (c) => DropdownMenuItem(value: c, child: Text('$c ghế')),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => capacity = v);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: reasonController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Lý do kê vượt định mức (bắt buộc)',
                  hintText: 'VD: Đoàn họ hàng nhà trai phát sinh thêm 10 khách',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () {
                if (reasonController.text.trim().isEmpty) return;
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Xác nhận kê thêm'),
            ),
          ],
        ),
      ),
    );

    final reason = reasonController.text.trim();
    reasonController.dispose();
    if (confirmed != true || reason.isEmpty) return;

    setState(() => _submitting = true);
    try {
      final plan = await ref.read(
        opsSeatingPlanProvider(
          (weddingId: widget.weddingId, receptionId: widget.receptionId),
        ).future,
      );
      await ref.read(opsRepositoryProvider).addEmergencyReserveTable(
            weddingId: widget.weddingId,
            receptionId: widget.receptionId,
            expectedVersion: plan.version,
            capacity: capacity,
            reason: reason,
          );
      _refreshAll();
      if (mounted) {
        context.showSnackBar('Đã kê thêm 1 bàn dự phòng khẩn cấp ($capacity ghế).');
      }
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _promptAssignTable(
    OpsArrivalItem item,
    OpsArrivalPage page,
  ) async {
    final openReserves = page.reserveTables.where((t) => t.isOpen).toList();
    final options = <({String id, String label})>[
      ...page.mainTables.map(
        (t) => (
          id: t.id,
          label:
              '${t.name} (trống ${t.freeSeats}/${t.capacity}${t.declinedOccupied > 0 ? ', ${t.declinedOccupied} ghế từ chối' : ''})',
        ),
      ),
      ...openReserves.map(
        (t) => (
          id: t.id,
          label: '${t.name} · Dự phòng (${t.occupied}/${t.capacity})',
        ),
      ),
    ];
    if (options.isEmpty) {
      context.showSnackBar(
        'Chưa có bàn khả dụng. Hãy mở bàn dự phòng trước.',
        isError: true,
      );
      return;
    }

    var selectedId = options.first.id;
    var releaseDeclined = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: Text('Xếp bàn cho ${item.guestName}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Chọn bàn'),
                items: options
                    .map(
                      (o) => DropdownMenuItem(
                        value: o.id,
                        child: Text(o.label, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialog(() => selectedId = v);
                },
              ),
              const SizedBox(height: AppSpacing.xs),
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: releaseDeclined,
                title: const Text('Giải phóng ghế khách từ chối nếu cần'),
                onChanged: (v) =>
                    setDialog(() => releaseDeclined = v ?? false),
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
              child: const Text('Xếp vào bàn'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;

    setState(() => _submitting = true);
    try {
      await ref.read(opsRepositoryProvider).assignArrivalTable(
            weddingId: widget.weddingId,
            receptionId: widget.receptionId,
            arrivalId: item.id,
            expectedVersion: item.version,
            tableId: selectedId,
            releaseDeclinedSeats: releaseDeclined,
          );
      _refreshAll();
      if (mounted) {
        context.showSnackBar('Đã xếp bàn cho ${item.guestName}.');
      }
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final key = (weddingId: widget.weddingId, receptionId: widget.receptionId);
    final arrivalsAsync = ref.watch(opsArrivalsProvider(key));

    return AsyncValueWidget<OpsArrivalPage>(
      value: arrivalsAsync,
      onRetry: _refreshAll,
      data: (page) {
        final canDeleteEmpty = widget.access.isOwner ||
            widget.access.isWeddingWide(WeddingPermissions.seatingEdit);

        return RefreshIndicator(
          onRefresh: () async {
            _refreshAll();
            await ref.read(opsArrivalsProvider(key).future);
          },
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  _MetricPill(
                    label: 'Đã vào tiệc',
                    value: '${page.actualEntered}',
                    color: AppColors.success,
                  ),
                  _MetricPill(
                    label: 'Đang chờ xếp chỗ',
                    value: '${page.waitingPeople}',
                    color: AppColors.warning,
                  ),
                  if (page.walkInRoom != null)
                    _MetricPill(
                      label: 'Chỗ trống khả dụng',
                      value: '${page.walkInRoom}',
                      color: AppColors.secondary,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Ghi nhận khách vãng lai',
                        style: context.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextField(
                        controller: _guestNameController,
                        decoration: const InputDecoration(
                          labelText: 'Tên khách / đại diện nhóm',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          const Text('Số người:'),
                          const Spacer(),
                          IconButton(
                            onPressed: _peopleCount > 1
                                ? () => setState(() => _peopleCount--)
                                : null,
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          Text(
                            '$_peopleCount',
                            style: context.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          IconButton(
                            onPressed: _peopleCount < 20
                                ? () => setState(() => _peopleCount++)
                                : null,
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                        ],
                      ),
                      FilledButton.icon(
                        onPressed: _submitting ? null : _submitWalkIn,
                        icon: const Icon(Icons.person_add_alt_1_rounded),
                        label: const Text('Ghi nhận khách vãng lai'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Card(
                color: AppColors.reserveSoft,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.event_seat_rounded,
                            color: AppColors.reserveBorder,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              'Bàn dự phòng (${page.reserveTables.length})',
                              style: context.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (page.reserveTables.isEmpty)
                        Text(
                          'Chưa có bàn dự phòng nào được đặt trước cho buổi tiệc này.',
                          style: context.textTheme.bodySmall,
                        )
                      else
                        ...page.reserveTables.map(
                          (t) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Container(
                              padding: const EdgeInsets.all(AppSpacing.sm),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: t.isExtraEmergency
                                      ? AppColors.warning
                                      : AppColors.reserveBorder,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          t.isExtraEmergency
                                              ? '${t.name} · Phát sinh khẩn cấp'
                                              : t.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          '${t.isOpen ? "Đang mở" : "Chưa mở"} · ${t.occupied}/${t.capacity} ghế',
                                          style: context.textTheme.bodySmall,
                                        ),
                                        if (t.emergencyReserveReason != null &&
                                            t.emergencyReserveReason!
                                                .isNotEmpty)
                                          Text(
                                            'Lý do: ${t.emergencyReserveReason}',
                                            style: context.textTheme.bodySmall,
                                          ),
                                      ],
                                    ),
                                  ),
                                  if (!t.isOpen)
                                    FilledButton.tonal(
                                      onPressed: _submitting
                                          ? null
                                          : () => _openReserveTable(t),
                                      child: const Text('Mở bàn'),
                                    )
                                  else if (t.occupied == 0 && canDeleteEmpty)
                                    TextButton(
                                      onPressed: _submitting
                                          ? null
                                          : () => _deleteEmptyReserve(t),
                                      child: const Text('Xóa trống'),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      if (!page.hasUnopenedReserve) ...[
                        const SizedBox(height: AppSpacing.xs),
                        if (widget.access.isOwner)
                          OutlinedButton.icon(
                            onPressed:
                                _submitting ? null : _promptEmergencyReserve,
                            icon: const Icon(Icons.add_alert_rounded),
                            label: const Text(
                              'Kê thêm bàn khẩn cấp (vượt định mức)',
                            ),
                          )
                        else
                          Text(
                            'Đã mở hết bàn dự phòng đặt trước. Cần Chủ tiệc duyệt nếu muốn kê thêm bàn khẩn cấp vượt định mức nhà hàng.',
                            style: context.textTheme.bodySmall?.copyWith(
                              color: AppColors.warning,
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Danh sách khách vãng lai (${page.items.length})',
                style: context.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              if (page.items.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: Text('Chưa có khách vãng lai nào.'),
                  ),
                )
              else
                ...page.items.map(
                  (item) => Card(
                    child: ListTile(
                      title: Text(
                        '${item.guestName} (${item.peopleCount} người)',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        item.status == 'SEATED'
                            ? 'Đã xếp ghế ${item.seatNumbers.join(", ")}'
                            : 'Đang chờ xếp chỗ',
                      ),
                      trailing: item.status == 'SEATED'
                          ? const Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.success,
                            )
                          : FilledButton.tonal(
                              onPressed: _submitting
                                  ? null
                                  : () => _promptAssignTable(item, page),
                              child: const Text('Xếp bàn'),
                            ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// 3. Live Seating Overview Tab
// ---------------------------------------------------------------------------

class _LiveSeatingTab extends ConsumerStatefulWidget {
  const _LiveSeatingTab({
    required this.weddingId,
    required this.receptionId,
    required this.access,
  });

  final String weddingId;
  final String? receptionId;
  final WeddingAccess access;

  @override
  ConsumerState<_LiveSeatingTab> createState() => _LiveSeatingTabState();
}

class _LiveSeatingTabState extends ConsumerState<_LiveSeatingTab> {
  String _query = '';
  String _filter = 'ALL';
  bool _busy = false;

  void _refresh() {
    ref.invalidate(
      opsSeatingPlanProvider(
        (weddingId: widget.weddingId, receptionId: widget.receptionId),
      ),
    );
  }

  Future<void> _promptSwapPlaces(OpsSeatingPlan plan) async {
    final seated = <({String placeId, String label})>[];
    for (final t in plan.tables) {
      for (final g in t.guests) {
        if (g.placeId != null && !g.isWalkIn) {
          seated.add((
            placeId: g.placeId!,
            label: '${t.name} #${g.seatNumber} · ${g.name}',
          ));
        }
      }
    }
    if (seated.length < 2) {
      context.showSnackBar(
        'Cần ít nhất 2 khách đã xếp ghế để đổi chỗ.',
        isError: true,
      );
      return;
    }

    var firstId = seated[0].placeId;
    var secondId = seated[1].placeId;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: const Text('Đổi chỗ 2 khách'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: firstId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Khách thứ nhất'),
                items: seated
                    .map(
                      (s) => DropdownMenuItem(
                        value: s.placeId,
                        child: Text(s.label, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialog(() => firstId = v);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<String>(
                initialValue: secondId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Khách thứ hai'),
                items: seated
                    .map(
                      (s) => DropdownMenuItem(
                        value: s.placeId,
                        child: Text(s.label, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialog(() => secondId = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: firstId == secondId
                  ? null
                  : () => Navigator.of(ctx).pop(true),
              child: const Text('Đổi chỗ'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || firstId == secondId) return;

    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).swapPlaces(
            weddingId: widget.weddingId,
            receptionId: widget.receptionId,
            expectedVersion: plan.version,
            firstPlaceId: firstId,
            secondPlaceId: secondId,
          );
      _refresh();
      if (mounted) context.showSnackBar('Đã đổi chỗ thành công!');
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _promptMergeTables(OpsSeatingPlan plan) async {
    if (plan.tables.length < 2) {
      context.showSnackBar('Cần ít nhất 2 bàn để gộp.', isError: true);
      return;
    }
    var sourceId = plan.tables.first.id;
    var targetId = plan.tables[1].id;
    var arrivedOnly = false;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: const Text('Gộp bàn vắng'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: sourceId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Bàn chuyển đi'),
                items: plan.tables
                    .map(
                      (t) => DropdownMenuItem(
                        value: t.id,
                        child: Text(
                          '${t.name} (đến ${t.arrivedCount}/${t.assignedCount})',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialog(() => sourceId = v);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<String>(
                initialValue: targetId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Bàn nhận khách'),
                items: plan.tables
                    .map(
                      (t) => DropdownMenuItem(
                        value: t.id,
                        child: Text(
                          '${t.name} (${t.assignedCount}/${t.capacity} ghế)',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialog(() => targetId = v);
                },
              ),
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: arrivedOnly,
                title: const Text('Chỉ gộp khách đã check-in'),
                onChanged: (v) => setDialog(() => arrivedOnly = v ?? false),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: sourceId == targetId
                  ? null
                  : () => Navigator.of(ctx).pop(true),
              child: const Text('Gộp bàn'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || sourceId == targetId) return;

    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).mergeTables(
            weddingId: widget.weddingId,
            receptionId: widget.receptionId,
            expectedVersion: plan.version,
            sourceTableId: sourceId,
            targetTableId: targetId,
            arrivedOnly: arrivedOnly,
          );
      _refresh();
      if (mounted) context.showSnackBar('Đã gộp bàn thành công!');
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final key = (weddingId: widget.weddingId, receptionId: widget.receptionId);
    final planAsync = ref.watch(opsSeatingPlanProvider(key));

    return AsyncValueWidget<OpsSeatingPlan>(
      value: planAsync,
      onRetry: _refresh,
      data: (plan) {
        final q = _query.trim().toLowerCase();
        final filtered = plan.tables.where((t) {
          if (_filter == 'READY' && !t.isReady) return false;
          if (_filter == 'SPARSE' &&
              !(t.assignedCount > 0 && t.arrivedCount * 2 < t.assignedCount)) {
            return false;
          }
          if (_filter == 'RESERVE' && !t.isReserve) return false;
          if (q.isEmpty) return true;
          if (t.name.toLowerCase().contains(q)) return true;
          return t.guests.any((g) => g.name.toLowerCase().contains(q));
        }).toList();
        final readyCount = plan.tables.where((t) => t.isReady).length;
        final canEdit = widget.access.can(WeddingPermissions.seatingEdit);

        return RefreshIndicator(
          onRefresh: () async {
            _refresh();
            await ref.read(opsSeatingPlanProvider(key).future);
          },
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  _MetricPill(
                    label: 'Đã đến',
                    value: '${plan.totalArrived}/${plan.totalAssigned}',
                    color: AppColors.primary,
                  ),
                  _MetricPill(
                    label: 'Đủ mâm (≥80%)',
                    value: '$readyCount/${plan.tables.length}',
                    color: AppColors.success,
                  ),
                  if (plan.arrivedUnseatedCount > 0)
                    _MetricPill(
                      label: 'Đã đến chưa có ghế',
                      value: '${plan.arrivedUnseatedCount}',
                      color: AppColors.warning,
                    ),
                ],
              ),
              if (canEdit) ...[
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : () => _promptSwapPlaces(plan),
                        icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                        label: const Text('Đổi chỗ'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed:
                            _busy ? null : () => _promptMergeTables(plan),
                        icon: const Icon(Icons.merge_rounded, size: 18),
                        label: const Text('Gộp bàn'),
                      ),
                    ),
                  ],
                ),
              ],
              if (plan.unseatedArrived.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Card(
                  color: AppColors.brideSoft,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cảnh báo: ${plan.unseatedArrived.length} khách đã check-in chưa có ghế',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.warning,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: plan.unseatedArrived
                              .map((u) => Chip(
                                    visualDensity: VisualDensity.compact,
                                    label: Text(u.name),
                                  ))
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final entry in const [
                      ('ALL', 'Tất cả'),
                      ('READY', 'Đủ mâm'),
                      ('SPARSE', 'Trống >50%'),
                      ('RESERVE', 'Dự phòng'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(entry.$2),
                          selected: _filter == entry.$1,
                          onSelected: (_) => setState(() => _filter = entry.$1),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  labelText: 'Tìm nhanh tên khách hoặc tên bàn',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ...filtered.map((t) {
                final bgColor = t.isReserve
                    ? AppColors.reserveSoft
                    : t.side == 'BRIDE'
                        ? AppColors.brideSoft
                        : t.side == 'GROOM'
                            ? AppColors.groomSoft
                            : Colors.white;

                return Card(
                  color: bgColor,
                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: ExpansionTile(
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            t.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (t.isExtraEmergency)
                          const _TinyBadge(
                            text: 'Khẩn cấp',
                            color: AppColors.warning,
                          )
                        else if (t.isReserve)
                          _TinyBadge(
                            text: t.isOpen ? 'Dự phòng · Mở' : 'Dự phòng',
                            color: AppColors.reserveBorder,
                          )
                        else if (t.isReady)
                          const _TinyBadge(
                            text: 'Đủ mâm',
                            color: AppColors.success,
                          ),
                      ],
                    ),
                    subtitle: Text(
                      'Đã đến ${t.arrivedCount}/${t.assignedCount} · Sức chứa ${t.capacity} ghế',
                    ),
                    children: t.guests.isEmpty
                        ? const [
                            Padding(
                              padding: EdgeInsets.all(AppSpacing.md),
                              child: Text('Bàn hiện chưa có khách.'),
                            ),
                          ]
                        : t.guests
                            .map(
                              (g) => ListTile(
                                dense: true,
                                leading: CircleAvatar(
                                  radius: 13,
                                  backgroundColor: g.checkedIn
                                      ? AppColors.success
                                      : Colors.black12,
                                  foregroundColor: Colors.white,
                                  child: Text(
                                    '${g.seatNumber}',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ),
                                title: Text(g.name),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (g.isWalkIn)
                                      const _TinyBadge(
                                        text: 'Vãng lai',
                                        color: AppColors.reserveBorder,
                                      ),
                                    if (g.isDeclined)
                                      const _TinyBadge(
                                        text: 'Không đi',
                                        color: AppColors.error,
                                      ),
                                    if (g.checkedIn)
                                      const Padding(
                                        padding: EdgeInsets.only(left: 4),
                                        child: Icon(
                                          Icons.check_circle_rounded,
                                          size: 18,
                                          color: AppColors.success,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// 4. Gift Desk Tab (Blind GIFT_RECORD vs Couple/Viewer Totals)
// ---------------------------------------------------------------------------

class _GiftDeskTab extends ConsumerStatefulWidget {
  const _GiftDeskTab({
    required this.weddingId,
    required this.receptionId,
    required this.access,
  });

  final String weddingId;
  final String? receptionId;
  final WeddingAccess access;

  @override
  ConsumerState<_GiftDeskTab> createState() => _GiftDeskTabState();
}

class _GiftDeskTabState extends ConsumerState<_GiftDeskTab> {
  final _giverController = TextEditingController();
  final _amountController = TextEditingController();
  final _itemNameController = TextEditingController();
  final _noteController = TextEditingController();
  String _method = 'CASH';
  bool _saving = false;
  final List<({String giver, int amount, String method})> _recentRecorded = [];

  final _vndFmt = NumberFormat.decimalPattern('vi_VN');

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
    try {
      await ref.read(opsRepositoryProvider).recordGift(
            weddingId: widget.weddingId,
            receptionId: widget.receptionId,
            giverName: giver,
            method: _method,
            amountVnd: _method == 'ITEM' ? null : amount,
            itemName: _method == 'ITEM' ? itemName : null,
            note: _noteController.text,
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
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canRecord = widget.access.can(WeddingPermissions.giftRecord) ||
        widget.access.can(WeddingPermissions.giftEdit);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (!widget.access.canViewGiftTotals)
          Card(
            color: AppColors.groomSoft,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  const Icon(
                    Icons.visibility_off_rounded,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Chế độ ghi nhận bảo mật (GIFT_RECORD): bạn nhập phong bì nhanh tại bàn lễ tân; tổng tiền mừng chỉ hiển thị cho Chủ tiệc.',
                      style: context.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          OpsGiftReconciliationSection(
            weddingId: widget.weddingId,
            canEdit: widget.access.isOwner ||
                widget.access.can(WeddingPermissions.giftEdit),
          ),
        if (canRecord) ...[
          const SizedBox(height: AppSpacing.md),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Ghi nhận phong bì / quà mừng',
                    style: context.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _giverController,
                    decoration: const InputDecoration(
                      labelText: 'Tên khách / gia đình mừng',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'CASH', label: Text('Tiền mặt')),
                      ButtonSegment(
                        value: 'TRANSFER',
                        label: Text('Chuyển khoản'),
                      ),
                      ButtonSegment(value: 'ITEM', label: Text('Hiện vật')),
                    ],
                    selected: {_method},
                    onSelectionChanged: (set) =>
                        setState(() => _method = set.first),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (_method == 'ITEM')
                    TextField(
                      controller: _itemNameController,
                      decoration: const InputDecoration(
                        labelText: 'Tên quà hiện vật (VD: 1 chỉ vàng)',
                        prefixIcon: Icon(Icons.card_giftcard_outlined),
                      ),
                    )
                  else ...[
                    TextField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Số tiền (VNĐ)',
                        prefixIcon: Icon(Icons.payments_outlined),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      children: [500000, 1000000, 2000000, 5000000].map((v) {
                        return ActionChip(
                          label: Text('${v ~/ 1000}k'),
                          onPressed: () => _amountController.text = '$v',
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _noteController,
                    decoration: const InputDecoration(
                      labelText: 'Ghi chú (tùy chọn)',
                      prefixIcon: Icon(Icons.note_outlined),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton.icon(
                    onPressed: _saving ? null : _submitGift,
                    icon: const Icon(Icons.save_rounded),
                    label: Text(_saving ? 'Đang lưu...' : 'Lưu quà mừng'),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (_recentRecorded.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            'Đã ghi trong phiên này (${_recentRecorded.length})',
            style: context.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          ..._recentRecorded.map(
            (e) => Card(
              child: ListTile(
                dense: true,
                title: Text(e.giver),
                subtitle: Text(e.method),
                trailing: widget.access.canViewGiftTotals
                    ? Text(
                        '${_vndFmt.format(e.amount)} đ',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      )
                    : const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.success,
                      ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 5. Control & Notifications Tab (Owner controls + Co-host operational alerts)
// ---------------------------------------------------------------------------

class _ControlAndNotificationsTab extends ConsumerStatefulWidget {
  const _ControlAndNotificationsTab({
    required this.weddingId,
    required this.reception,
    required this.access,
  });

  final String weddingId;
  final ReceptionSummary? reception;
  final WeddingAccess access;

  @override
  ConsumerState<_ControlAndNotificationsTab> createState() =>
      _ControlAndNotificationsTabState();
}

class _ControlAndNotificationsTabState
    extends ConsumerState<_ControlAndNotificationsTab> {
  bool _busy = false;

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

  @override
  Widget build(BuildContext context) {
    final notificationsAsync =
        ref.watch(opsNotificationsProvider(widget.weddingId));

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(opsNotificationsProvider(widget.weddingId));
        ref.invalidate(receptionsListProvider(widget.weddingId));
        await ref.read(opsNotificationsProvider(widget.weddingId).future);
      },
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          if (widget.access.isOwner) ...[
            Card(
              color: AppColors.brideSoft,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Điều hành nhanh (Chủ tiệc)',
                      style: context.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (widget.reception != null &&
                        !widget.reception!.isReceiving &&
                        !widget.reception!.isFinalized) ...[
                      FilledButton.icon(
                        onPressed: _busy ? null : _startReception,
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(
                          'Bắt đầu đón khách · ${widget.reception!.name}',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _setSeatingPublished(true),
                            icon: const Icon(Icons.public_rounded),
                            label: const Text('Công bố sơ đồ'),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _setSeatingPublished(false),
                            icon: const Icon(Icons.visibility_off_outlined),
                            label: const Text('Ẩn sơ đồ'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          OpsOwnerToolsSection(
            weddingId: widget.weddingId,
            reception: widget.reception,
            access: widget.access,
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.access.isOwner
                        ? 'Quyền hạn: Toàn quyền Chủ tiệc'
                        : 'Quyền hạn Đồng tổ chức (${widget.access.permissions.length})',
                    style: context.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (!widget.access.isOwner) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: widget.access.permissions
                          .map(
                            (p) => Chip(
                              visualDensity: VisualDensity.compact,
                              label: Text(p, style: const TextStyle(fontSize: 11)),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Thông báo vận hành',
            style: context.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          AsyncValueWidget<List<OpsNotificationItem>>(
            value: notificationsAsync,
            onRetry: () =>
                ref.invalidate(opsNotificationsProvider(widget.weddingId)),
            data: (items) {
              if (items.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: Text('Chưa có thông báo vận hành nào.'),
                  ),
                );
              }
              return Column(
                children: items
                    .map(
                      (n) => Card(
                        child: ListTile(
                          leading: Icon(
                            n.isRead
                                ? Icons.notifications_none_rounded
                                : Icons.notifications_active_rounded,
                            color: n.isRead ? Colors.grey : AppColors.primary,
                          ),
                          title: Text(
                            n.title,
                            style: TextStyle(
                              fontWeight:
                                  n.isRead ? FontWeight.w500 : FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(n.message),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _TinyBadge extends StatelessWidget {
  const _TinyBadge({
    required this.text,
    required this.color,
  });

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({
    required this.color,
    required this.icon,
    required this.message,
  });

  final Color color;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
