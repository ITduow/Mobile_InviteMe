import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../core/error/app_failure.dart';
import '../../../../../core/offline/offline_queue_service.dart';
import '../../../../../core/services/qr_scanner_service.dart';
import '../../../../../shared/widgets/async_value_widget.dart';
import '../../../../weddings/domain/wedding_models.dart';
import '../../../domain/ops_models.dart';
import '../../providers/ops_providers.dart';
import '../../screens/seating_studio_screen.dart';
import 'checkin_all_guests_tab.dart';
import 'checkin_assign_seat_sheet.dart';
import 'checkin_group_detail_view.dart';
import 'checkin_groups_tab.dart';
import 'checkin_hub_palette.dart';
import 'checkin_table_editor_sheets.dart';
import 'checkin_tables_tab.dart';
import 'checkin_walkin_and_companion_sheets.dart';
import 'fast_gate_result_sheet.dart';
import 'ops_conflict_dialog.dart';
import 'ops_seating_comparison_sheet.dart';

enum CheckInHubSubTab { groups, tables, guests }

/// Unified 1:1 Reception / Check-in Hub matching the iPhone Prototype.
class CheckInHubView extends ConsumerStatefulWidget {
  const CheckInHubView({
    super.key,
    required this.weddingId,
    required this.reception,
    required this.access,
    this.initialSubTab = CheckInHubSubTab.groups,
    this.onBack,
    this.liveAutoRefresh,
    this.onToggleLive,
    this.safeTop = false,
  });

  final String weddingId;
  final ReceptionSummary? reception;
  final WeddingAccess access;
  final CheckInHubSubTab initialSubTab;
  final VoidCallback? onBack;
  final bool? liveAutoRefresh;
  final VoidCallback? onToggleLive;
  final bool safeTop;

  @override
  ConsumerState<CheckInHubView> createState() => _CheckInHubViewState();
}

class _CheckInHubViewState extends ConsumerState<CheckInHubView> {
  late CheckInHubSubTab _subTab;
  String? _activeGroupId;
  String _groupSearch = '';
  String _guestSearch = '';
  CheckInGuestFilter _guestFilter = CheckInGuestFilter.all;
  bool _tableMapMode = false;
  bool _busy = false;
  bool _fastGateContinuous = false;

  String? _toastMessage;
  Future<void> Function()? _toastUndoAction;
  Timer? _toastTimer;

  String? get _receptionId => widget.reception?.id;

  @override
  void initState() {
    super.initState();
    _subTab = widget.initialSubTab;
  }

  @override
  void didUpdateWidget(covariant CheckInHubView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSubTab != widget.initialSubTab) {
      _subTab = widget.initialSubTab;
      _activeGroupId = null;
    }
    if (oldWidget.reception?.id != widget.reception?.id) {
      _activeGroupId = null;
    }
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    super.dispose();
  }

  void _refreshPlan() {
    final key = (weddingId: widget.weddingId, receptionId: _receptionId);
    ref.invalidate(opsSeatingPlanProvider(key));
    ref.invalidate(opsArrivalsProvider(key));
  }

  Future<void> _handleMutationFailure(AppFailure f) async {
    if (!mounted) return;
    if (isVersionConflictFailure(f)) {
      final shouldReload = await showSeatingConflictDialog(
        context,
        detailMessage: f.message,
      );
      if (shouldReload && mounted) {
        _refreshPlan();
        _showToast('Đã tải sơ đồ mới nhất');
      }
      return;
    }
    _showToast(f.message);
  }

  void _showToast(String message, {Future<void> Function()? onUndo}) {
    _toastTimer?.cancel();
    setState(() {
      _toastMessage = message;
      _toastUndoAction = onUndo;
    });
    _toastTimer = Timer(Duration(milliseconds: onUndo != null ? 5000 : 2500), () {
      if (mounted) {
        setState(() {
          _toastMessage = null;
          _toastUndoAction = null;
        });
      }
    });
  }

  Future<void> _runUndo() async {
    final fn = _toastUndoAction;
    _toastTimer?.cancel();
    setState(() {
      _toastMessage = null;
      _toastUndoAction = null;
    });
    if (fn != null) {
      try {
        await fn();
        _showToast('Đã hoàn tác thay đổi');
      } on AppFailure catch (f) {
        _showToast(f.message);
      }
    }
  }

  Future<String?> _captureQrCode(QrScannerService scanner) async {
    if (scanner.isCameraSupported) {
      final scanResult = await scanner.scanQr();
      if (!mounted) return null;
      switch (scanResult.status) {
        case QrScanStatus.scanned:
          return scanResult.rawValue;
        case QrScanStatus.cancelled:
          return null;
        case QrScanStatus.failed:
          _showToast(
            scanResult.errorMessage ??
                'Không mở được camera. Vui lòng nhập mã thủ công.',
          );
          return showCheckInQrLookupSheet(
            context,
            onScanCamera: scanner.scanQr,
          );
        case QrScanStatus.unsupported:
          return showCheckInQrLookupSheet(context);
      }
    }
    return showCheckInQrLookupSheet(context);
  }

  Future<void> _handleQrLookup(
    OpsSeatingPlan plan, {
    bool forceContinuous = false,
  }) async {
    final scanner = ref.read(qrScannerServiceProvider);
    final isContinuous = _fastGateContinuous || forceContinuous;

    while (mounted) {
      final code = await _captureQrCode(scanner);
      if (code == null || code.isEmpty || !mounted) return;

      setState(() => _busy = true);
      OpsSeatLookupResult? lookup;
      String? lookupError;
      var offlineMatch = false;

      try {
        lookup = await ref.read(opsRepositoryProvider).lookupByCode(
              weddingId: widget.weddingId,
              receptionId: _receptionId,
              code: code,
            );
      } on NetworkFailure catch (f) {
        final localMatch = plan.lookupOfflineByCode(code);
        if (localMatch != null) {
          lookup = localMatch;
          offlineMatch = true;
        } else {
          lookupError =
              '${f.message} Không tìm thấy mã này trong bản lưu offline.';
        }
      } on AppFailure catch (f) {
        lookupError = f.message;
      } finally {
        if (mounted) setState(() => _busy = false);
      }

      if (!mounted) return;

      if (lookup == null) {
        unawaited(scanner.playFeedback(QrFeedbackTone.error));
        if (!isContinuous) {
          _showToast(lookupError ?? 'Không tìm thấy vé mời hợp lệ');
          return;
        }
        final action = await showFastGateResultSheet(
          context: context,
          lookup: null,
          errorMessage: lookupError,
          continuousMode: true,
        );
        if (action == FastGateAction.scanNext) continue;
        return;
      }

      final pendingPlaces =
          lookup.places.where((p) => p.eligible && !p.checkedIn).toList();
      final tone = pendingPlaces.isEmpty
          ? QrFeedbackTone.warning
          : QrFeedbackTone.success;
      unawaited(scanner.playFeedback(tone));

      if (!isContinuous) {
        setState(() => _activeGroupId = lookup!.guestId);
        _showToast(
          offlineMatch
              ? 'Đã mở nhóm ${lookup.recipientName} (offline)'
              : 'Đã mở nhóm ${lookup.recipientName}',
        );
        return;
      }

      final action = await showFastGateResultSheet(
        context: context,
        lookup: lookup,
        isOfflineMatch: offlineMatch,
        continuousMode: true,
      );
      if (!mounted) return;

      switch (action) {
        case FastGateAction.checkInAllAndContinue:
          if (pendingPlaces.isNotEmpty) {
            await _checkInPlaces(
              guestId: lookup.guestId,
              placeIds: pendingPlaces.map((p) => p.placeId).toList(),
              label:
                  'Đã điểm danh ${pendingPlaces.length} khách · ${lookup.recipientName}',
            );
            unawaited(scanner.playFeedback(QrFeedbackTone.success));
          }
          continue;
        case FastGateAction.scanNext:
          continue;
        case FastGateAction.openDetail:
          setState(() => _activeGroupId = lookup!.guestId);
          return;
        case FastGateAction.stop:
        case null:
          return;
      }
    }
  }

  Future<void> _checkInPlaces({
    required String guestId,
    required List<String> placeIds,
    required String label,
    String? singleUndoPlaceId,
  }) async {
    if (placeIds.isEmpty) return;
    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).checkInPlaces(
            weddingId: widget.weddingId,
            receptionId: _receptionId,
            guestId: guestId,
            placeIds: placeIds,
          );
      _refreshPlan();
      if (mounted) {
        _showToast(
          label,
          onUndo: singleUndoPlaceId != null
              ? () async {
                  await ref.read(opsRepositoryProvider).voidCheckIn(
                        weddingId: widget.weddingId,
                        receptionId: _receptionId,
                        placeId: singleUndoPlaceId,
                        reason: 'Hoàn tác nhanh tại quầy check-in',
                      );
                  _refreshPlan();
                }
              : null,
        );
      }
    } on NetworkFailure {
      await ref.read(offlineQueueProvider.notifier).enqueue(
            OfflineOperation(
              id: 'checkin_${guestId}_${DateTime.now().millisecondsSinceEpoch}',
              type: OfflineOpType.checkIn,
              weddingId: widget.weddingId,
              receptionId: _receptionId,
              label: label,
              payload: {'guestId': guestId, 'placeIds': placeIds},
              createdAt: DateTime.now(),
            ),
          );
      if (mounted) {
        _showToast('Mất mạng — đã lưu Check-in vào hàng đợi offline');
      }
    } on AppFailure catch (f) {
      await _handleMutationFailure(f);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _voidCheckIn(OpsSeatingPlaceItem item) async {
    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).voidCheckIn(
            weddingId: widget.weddingId,
            receptionId: _receptionId,
            placeId: item.placeId,
            reason: 'Hoàn tác điểm danh tại quầy lễ tân',
          );
      _refreshPlan();
      if (mounted) {
        _showToast(
          'Đã hoàn tác ${item.personName}',
          onUndo: () async {
            await ref.read(opsRepositoryProvider).checkInPlaces(
                  weddingId: widget.weddingId,
                  receptionId: _receptionId,
                  guestId: item.guestId,
                  placeIds: [item.placeId],
                );
            _refreshPlan();
          },
        );
      }
    } on AppFailure catch (f) {
      await _handleMutationFailure(f);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmReleaseSeat(
    OpsSeatingPlan plan,
    OpsSeatingPlaceItem item,
  ) async {
    final tableName = plan.tableById(item.tableId)?.name ?? '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Báo vắng & nhả ghế?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        content: Text(
          'Xác nhận ${item.personName} không đến và nhả ghế $tableName · ${item.seatCode}?',
          style: const TextStyle(
            fontSize: 13,
            color: CheckInHubPalette.gray600,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: CheckInHubPalette.amber600,
              foregroundColor: CheckInHubPalette.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Xác nhận nhả ghế'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final prevTableId = item.tableId;
    final prevSeat = item.seatNumber;
    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).releaseGuestSeats(
            weddingId: widget.weddingId,
            receptionId: _receptionId,
            guestId: item.guestId,
            placeIds: [item.placeId],
          );
      _refreshPlan();
      if (mounted) {
        _showToast(
          'Đã báo vắng & nhả ghế cho ${item.personName}',
          onUndo: prevTableId != null
              ? () async {
                  final latest = await ref.read(
                    opsSeatingPlanProvider(
                      (weddingId: widget.weddingId, receptionId: _receptionId),
                    ).future,
                  );
                  await ref.read(opsRepositoryProvider).movePlacesToTable(
                        weddingId: widget.weddingId,
                        receptionId: _receptionId,
                        expectedVersion: latest.version,
                        placeIds: [item.placeId],
                        tableId: prevTableId,
                        seatNumber: prevSeat,
                      );
                  _refreshPlan();
                }
              : null,
        );
      }
    } on AppFailure catch (f) {
      await _handleMutationFailure(f);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openSeatFlow({
    required OpsSeatingPlan plan,
    required SeatSheetMode mode,
    OpsSeatingPlaceItem? subject,
    OpsSeatingTable? initialTable,
  }) async {
    final canEdit = widget.access.can(WeddingPermissions.seatingEdit);
    final canOpenReserve = widget.access.can(WeddingPermissions.checkinManage);
    final outcome = await showCheckInAssignSeatSheet(
      context: context,
      plan: plan,
      mode: mode,
      subject: subject,
      initialTable: initialTable,
      canEditSeating: canEdit,
      canOpenReserve: canOpenReserve,
    );
    if (outcome == null || !mounted) return;

    switch (outcome) {
      case SeatRequestMoveGuestOutcome(:final placeId):
        final found =
            plan.places.where((p) => p.placeId == placeId).firstOrNull;
        if (found != null) {
          await _openSeatFlow(
            plan: plan,
            mode: SeatSheetMode.move,
            subject: found,
          );
        }
      case SeatOpenReserveOutcome(:final table):
        await _openReserveTable(table);
      case SeatEditTableOutcome(:final table):
        await _handleEditTable(plan, table);
      case SeatMergeTableOutcome(:final table):
        await _handleMergeTables(plan, table);
      case SeatDeleteTableOutcome(:final table):
        await _handleDeleteTable(plan, table);
      case SeatAssignOutcome(:final table, :final seatNumber, :final isMove):
        if (subject == null) return;
        await _applyAssignOrMove(
          plan: plan,
          subject: subject,
          table: table,
          seatNumber: seatNumber,
          isMove: isMove,
        );
      case SeatSwapOrBumpOutcome(
          :final table,
          :final targetGuest,
          :final action,
        ):
        if (subject == null || targetGuest.placeId == null) return;
        await _applySwapOrBump(
          plan: plan,
          guestA: subject,
          table: table,
          guestB: targetGuest,
          action: action,
        );
    }
  }

  Future<void> _openReserveTable(OpsSeatingTable table) async {
    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).openReserveTable(
            weddingId: widget.weddingId,
            receptionId: _receptionId,
            tableId: table.id,
          );
      _refreshPlan();
      if (mounted) _showToast('Đã mở bàn dự phòng ${table.name}');
    } on AppFailure catch (f) {
      await _handleMutationFailure(f);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleCreateTable(OpsSeatingPlan plan) async {
    final draft = await showCreateTableSheet(
      context,
      suggestedIndex: plan.tables.length + 1,
    );
    if (draft == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final repo = ref.read(opsRepositoryProvider);
      if (draft.isReserve) {
        await repo.addEmergencyReserveTable(
          weddingId: widget.weddingId,
          receptionId: _receptionId,
          expectedVersion: plan.version,
          capacity: draft.capacity,
          reason: draft.reason ?? 'Kê thêm bàn dự phòng trên di động',
        );
      } else {
        await repo.createTable(
          weddingId: widget.weddingId,
          receptionId: _receptionId,
          expectedVersion: plan.version,
          name: draft.name,
          capacity: draft.capacity,
          side: draft.side,
        );
      }
      _refreshPlan();
      if (mounted) {
        _showToast(
          draft.isReserve
              ? 'Đã kê & mở thêm bàn dự phòng (${draft.capacity} ghế)'
              : 'Đã thêm bàn ${draft.name} (${draft.capacity} ghế)',
        );
      }
    } on AppFailure catch (f) {
      await _handleMutationFailure(f);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleEditTable(
    OpsSeatingPlan plan,
    OpsSeatingTable table,
  ) async {
    final draft = await showEditTableSheet(context, table: table);
    if (draft == null || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).updateTable(
            weddingId: widget.weddingId,
            receptionId: _receptionId,
            expectedVersion: plan.version,
            tableId: table.id,
            name: draft.name,
            capacity: draft.capacity,
            side: draft.side,
          );
      _refreshPlan();
      if (mounted) {
        _showToast('Đã cập nhật ${draft.name} (${draft.capacity} ghế)');
      }
    } on AppFailure catch (f) {
      await _handleMutationFailure(f);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleMergeTables(
    OpsSeatingPlan plan,
    OpsSeatingTable sourceTable,
  ) async {
    final draft = await showMergeTablesSheet(
      context,
      sourceTable: sourceTable,
      allTables: plan.tables,
    );
    if (draft == null || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).mergeTables(
            weddingId: widget.weddingId,
            receptionId: _receptionId,
            expectedVersion: plan.version,
            sourceTableId: sourceTable.id,
            targetTableId: draft.targetTable.id,
            arrivedOnly: draft.arrivedOnly,
          );
      _refreshPlan();
      if (mounted) {
        _showToast(
          'Đã gộp ${sourceTable.name} sang ${draft.targetTable.name}',
        );
      }
    } on AppFailure catch (f) {
      await _handleMutationFailure(f);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleDeleteTable(
    OpsSeatingPlan plan,
    OpsSeatingTable table,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Xóa bàn ${table.name}?',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        content: const Text(
          'Bàn đang trống sẽ bị xóa khỏi sơ đồ chỗ ngồi. Bạn có thể tạo lại bàn mới bất cứ lúc nào.',
          style: TextStyle(fontSize: 13, color: CheckInHubPalette.gray600),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: CheckInHubPalette.red700,
              foregroundColor: CheckInHubPalette.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Xóa bàn'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).deleteTable(
            weddingId: widget.weddingId,
            receptionId: _receptionId,
            expectedVersion: plan.version,
            tableId: table.id,
          );
      _refreshPlan();
      if (mounted) _showToast('Đã xóa bàn ${table.name}');
    } on AppFailure catch (f) {
      await _handleMutationFailure(f);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleToggleSeatingPublished(bool currentlyPublished) async {
    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).setSeatingPublished(
            weddingId: widget.weddingId,
            receptionId: _receptionId,
            publish: !currentlyPublished,
          );
      ref.invalidate(
        opsSeatingPublicationProvider(
          (weddingId: widget.weddingId, receptionId: _receptionId),
        ),
      );
      if (mounted) {
        _showToast(
          !currentlyPublished
              ? 'Đã công bố sơ đồ chỗ ngồi cho khách mời'
              : 'Đã tạm ẩn sơ đồ chỗ ngồi với khách mời',
        );
      }
    } on AppFailure catch (f) {
      await _handleMutationFailure(f);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _applyAssignOrMove({
    required OpsSeatingPlan plan,
    required OpsSeatingPlaceItem subject,
    required OpsSeatingTable table,
    required int seatNumber,
    required bool isMove,
  }) async {
    setState(() => _busy = true);
    try {
      final repo = ref.read(opsRepositoryProvider);
      var currentVersion = plan.version;
      if (table.isReserve && !table.isOpen) {
        await repo.openReserveTable(
          weddingId: widget.weddingId,
          receptionId: _receptionId,
          tableId: table.id,
        );
        final refreshed = await repo.getSeatingPlan(
          weddingId: widget.weddingId,
          receptionId: _receptionId,
        );
        currentVersion = refreshed.version;
      }

      final prevTableId = subject.tableId;
      final prevSeat = subject.seatNumber;

      await repo.movePlacesToTable(
        weddingId: widget.weddingId,
        receptionId: _receptionId,
        expectedVersion: currentVersion,
        placeIds: [subject.placeId],
        tableId: table.id,
        seatNumber: seatNumber,
      );

      if (!isMove && !subject.isCheckedIn) {
        await repo.checkInPlaces(
          weddingId: widget.weddingId,
          receptionId: _receptionId,
          guestId: subject.guestId,
          placeIds: [subject.placeId],
        );
      }

      _refreshPlan();
      if (mounted) {
        _showToast(
          isMove
              ? 'Đã chuyển ${subject.personName} sang ${table.name} · G$seatNumber'
              : 'Đã xếp ${subject.personName} vào ${table.name} · G$seatNumber & check-in',
          onUndo: prevTableId != null
              ? () async {
                  final latest = await repo.getSeatingPlan(
                    weddingId: widget.weddingId,
                    receptionId: _receptionId,
                  );
                  await repo.movePlacesToTable(
                    weddingId: widget.weddingId,
                    receptionId: _receptionId,
                    expectedVersion: latest.version,
                    placeIds: [subject.placeId],
                    tableId: prevTableId,
                    seatNumber: prevSeat,
                  );
                  _refreshPlan();
                }
              : null,
        );
      }
    } on AppFailure catch (f) {
      await _handleMutationFailure(f);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _applySwapOrBump({
    required OpsSeatingPlan plan,
    required OpsSeatingPlaceItem guestA,
    required OpsSeatingTable table,
    required OpsSeatedGuest guestB,
    required SeatSwapAction action,
  }) async {
    final targetPlaceId = guestB.placeId!;
    setState(() => _busy = true);
    try {
      final repo = ref.read(opsRepositoryProvider);
      if (action == SeatSwapAction.swap) {
        await repo.swapPlaces(
          weddingId: widget.weddingId,
          receptionId: _receptionId,
          expectedVersion: plan.version,
          firstPlaceId: guestA.placeId,
          secondPlaceId: targetPlaceId,
        );
        _refreshPlan();
        if (mounted) {
          _showToast(
            'Đã đổi chỗ ${guestA.personName} ↔ ${guestB.name}',
            onUndo: () async {
              final latest = await repo.getSeatingPlan(
                weddingId: widget.weddingId,
                receptionId: _receptionId,
              );
              await repo.swapPlaces(
                weddingId: widget.weddingId,
                receptionId: _receptionId,
                expectedVersion: latest.version,
                firstPlaceId: guestA.placeId,
                secondPlaceId: targetPlaceId,
              );
              _refreshPlan();
            },
          );
        }
      } else {
        await repo.movePlacesToTable(
          weddingId: widget.weddingId,
          receptionId: _receptionId,
          expectedVersion: plan.version,
          placeIds: [guestA.placeId],
          tableId: table.id,
          seatNumber: guestB.seatNumber,
          releasePlaceIds: [targetPlaceId],
        );
        _refreshPlan();
        if (mounted) {
          _showToast(
            'Đã chuyển ${guestA.personName} vào ${table.name} · G${guestB.seatNumber} (đẩy ${guestB.name} về chưa có bàn)',
          );
        }
      }
    } on AppFailure catch (f) {
      await _handleMutationFailure(f);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleAutoArrange(OpsSeatingPlan plan) async {
    setState(() => _busy = true);
    try {
      final preview =
          await ref.read(opsRepositoryProvider).previewAutoArrangeSeating(
                weddingId: widget.weddingId,
                receptionId: _receptionId,
                expectedVersion: plan.version,
              );
      if (!mounted) return;
      setState(() => _busy = false);

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: CheckInHubPalette.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Row(
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                size: 20,
                color: Color(0xFFC9335A),
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Gợi ý xếp bàn tự động',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Hệ thống giữ nguyên các ghế đã xếp và tự động xếp thêm khách chưa có chỗ vào các bàn còn trống:',
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.45,
                  color: CheckInHubPalette.gray600,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: CheckInHubPalette.gray50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: CheckInHubPalette.gray200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '• Sẽ xếp thêm mới: ${preview.newlyAssignedCount} chỗ',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: CheckInHubPalette.emerald700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '• Giữ nguyên đã xếp: ${preview.preservedCount} chỗ',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: CheckInHubPalette.gray700,
                      ),
                    ),
                    if (preview.releasedCount > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        '• Giải phóng ghế khách không đi: ${preview.releasedCount} chỗ',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: CheckInHubPalette.amber800,
                        ),
                      ),
                    ],
                    if (preview.unassignedCount > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        '• Còn thiếu chỗ: ${preview.unassignedCount} nhóm (cần mở thêm bàn)',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: CheckInHubPalette.red700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (preview.warnings.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  preview.warnings.take(2).join('\n'),
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: CheckInHubPalette.amber800,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: preview.newlyAssignedCount == 0 &&
                      preview.releasedCount == 0
                  ? null
                  : () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: CheckInHubPalette.gray900,
                foregroundColor: CheckInHubPalette.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Áp dụng xếp bàn'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;

      setState(() => _busy = true);
      await ref.read(opsRepositoryProvider).applyAutoArrangeSeating(
            weddingId: widget.weddingId,
            receptionId: _receptionId,
            preview: preview,
          );
      _refreshPlan();
      if (mounted) {
        _showToast(
          'Đã áp dụng gợi ý xếp thêm ${preview.newlyAssignedCount} chỗ ngồi',
        );
      }
    } on AppFailure catch (f) {
      await _handleMutationFailure(f);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleAddWalkIn(OpsSeatingPlan plan) async {
    final draft = await showCheckInWalkInSheet(
      context: context,
      existingPlaces: plan.places,
    );
    if (draft == null || !mounted) return;

    setState(() => _busy = true);
    final clientId = 'walkin_${DateTime.now().millisecondsSinceEpoch}';
    try {
      final repo = ref.read(opsRepositoryProvider);
      if (widget.access.can(WeddingPermissions.walkInManage)) {
        final created = await repo.addWalkInOrCompanion(
          weddingId: widget.weddingId,
          receptionId: _receptionId,
          recipientName: draft.name,
          people: draft.peopleCount,
          names: [
            draft.name,
            for (var i = 2; i <= draft.peopleCount; i++) '${draft.name} #$i',
          ],
          confirmDifferentPerson: draft.confirmDifferentPerson,
          idempotencyKey: clientId,
        );
        final latest = await repo.getSeatingPlan(
          weddingId: widget.weddingId,
          receptionId: _receptionId,
        );
        _refreshPlan();
        if (mounted && created.placeIds.isNotEmpty) {
          final firstPlace = latest.places
              .where((p) => p.placeId == created.placeIds.first)
              .firstOrNull;
          if (firstPlace != null) {
            setState(() => _busy = false);
            await _openSeatFlow(
              plan: latest,
              mode: SeatSheetMode.assign,
              subject: firstPlace,
            );
            return;
          }
        }
        if (mounted) _showToast('Đã thêm khách vãng lai ${draft.name}');
      } else {
        await repo.recordWalkIn(
          weddingId: widget.weddingId,
          receptionId: _receptionId,
          clientId: clientId,
          guestName: draft.name,
          peopleCount: draft.peopleCount,
        );
        _refreshPlan();
        if (mounted) {
          _showToast('Đã ghi nhận khách vãng lai ${draft.name}');
        }
      }
    } on NetworkFailure {
      await ref.read(offlineQueueProvider.notifier).enqueue(
            OfflineOperation(
              id: clientId,
              type: OfflineOpType.walkIn,
              weddingId: widget.weddingId,
              receptionId: _receptionId,
              label: 'Vãng lai: ${draft.name} (${draft.peopleCount} người)',
              payload: {
                'clientId': clientId,
                'guestName': draft.name,
                'peopleCount': draft.peopleCount,
              },
              createdAt: DateTime.now(),
            ),
          );
      if (mounted) {
        _showToast('Mất mạng — đã lưu khách vãng lai vào hàng đợi offline');
      }
    } on AppFailure catch (f) {
      await _handleMutationFailure(f);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleAddCompanion(OpsSeatingPlan plan, String guestId) async {
    final grp = plan.places.where((p) => p.guestId == guestId).firstOrNull;
    if (grp == null) return;
    final draft = await showCheckInCompanionSheet(
      context: context,
      groupName: grp.groupName,
    );
    if (draft == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final repo = ref.read(opsRepositoryProvider);
      final created = await repo.addWalkInOrCompanion(
        weddingId: widget.weddingId,
        receptionId: _receptionId,
        guestId: guestId,
        people: 1,
        names: [draft.name],
      );
      final latest = await repo.getSeatingPlan(
        weddingId: widget.weddingId,
        receptionId: _receptionId,
      );
      _refreshPlan();
      if (mounted && created.placeIds.isNotEmpty) {
        final newPlace = latest.places
            .where((p) => p.placeId == created.placeIds.first)
            .firstOrNull;
        if (newPlace != null) {
          setState(() => _busy = false);
          await _openSeatFlow(
            plan: latest,
            mode: SeatSheetMode.assign,
            subject: newPlace,
          );
          return;
        }
      }
      if (mounted) _showToast('Đã thêm ${draft.name} vào ${grp.groupName}');
    } on AppFailure catch (f) {
      await _handleMutationFailure(f);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final key = (weddingId: widget.weddingId, receptionId: _receptionId);
    final planAsync = ref.watch(opsSeatingPlanProvider(key));
    final isPublished =
        ref.watch(opsSeatingPublicationProvider(key)).valueOrNull ?? false;
    final canCheckIn = widget.access.can(WeddingPermissions.checkinManage);
    final canEditSeating = widget.access.can(WeddingPermissions.seatingEdit);

    return AsyncValueWidget<OpsSeatingPlan>(
      value: planAsync,
      onRetry: _refreshPlan,
      data: (plan) {
        final inDetail = _activeGroupId != null;
        return Stack(
          children: [
            ColoredBox(
              color: CheckInHubPalette.white,
              child: Column(
                children: [
                  if (inDetail)
                    _DetailStickyHeader(
                      groupId: _activeGroupId!,
                      safeTop: widget.safeTop,
                      onBack: () => setState(() => _activeGroupId = null),
                    )
                  else
                    _MainStickyHeader(
                      reception: widget.reception,
                      plan: plan,
                      subTab: _subTab,
                      onSubTabChanged: (t) => setState(() => _subTab = t),
                      onScanQr: canCheckIn ? () => _handleQrLookup(plan) : null,
                      onTapCapacityBar: () =>
                          setState(() => _subTab = CheckInHubSubTab.tables),
                      onBack: widget.onBack,
                      isOwner: widget.access.isOwner,
                      liveAutoRefresh: widget.liveAutoRefresh,
                      onToggleLive: widget.onToggleLive,
                      safeTop: widget.safeTop,
                    ),
                  if (plan.isOfflineFallback)
                    _OfflineStatusStrip(
                      cachedAt: plan.cachedAt,
                      onRetry: _refreshPlan,
                    ),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () async {
                        _refreshPlan();
                        await ref.read(opsSeatingPlanProvider(key).future);
                      },
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 84),
                        child: inDetail
                            ? CheckInGroupDetailView(
                                plan: plan,
                                guestId: _activeGroupId!,
                                busy: _busy,
                                canCheckIn: canCheckIn,
                                canEditSeating: canEditSeating,
                                onCheckInGroup: () {
                                  final pending = plan.places
                                      .where(
                                        (p) =>
                                            p.guestId == _activeGroupId &&
                                            p.isSeated &&
                                            !p.isCheckedIn &&
                                            !p.placeId.startsWith('arrival_'),
                                      )
                                      .toList();
                                  if (pending.isEmpty) {
                                    _showToast(
                                      'Không còn khách có ghế chờ điểm danh',
                                    );
                                    return;
                                  }
                                  _checkInPlaces(
                                    guestId: _activeGroupId!,
                                    placeIds:
                                        pending.map((p) => p.placeId).toList(),
                                    label: 'Đã điểm danh ${pending.length} khách',
                                  );
                                },
                                onCheckInPlace: (item) => _checkInPlaces(
                                  guestId: item.guestId,
                                  placeIds: [item.placeId],
                                  label:
                                      'Đã điểm danh ${item.personName} · ${plan.tableById(item.tableId)?.name ?? ''} · ${item.seatCode}',
                                  singleUndoPlaceId: item.placeId,
                                ),
                                onUndoPlace: _voidCheckIn,
                                onMovePlace: (item) => _openSeatFlow(
                                  plan: plan,
                                  mode: SeatSheetMode.move,
                                  subject: item,
                                ),
                                onReleaseSeat: (item) =>
                                    _confirmReleaseSeat(plan, item),
                                onAssignAndCheckIn: (item) => _openSeatFlow(
                                  plan: plan,
                                  mode: SeatSheetMode.assign,
                                  subject: item,
                                ),
                                onAddCompanion: () =>
                                    _handleAddCompanion(plan, _activeGroupId!),
                              )
                            : switch (_subTab) {
                                CheckInHubSubTab.groups => CheckInGroupsTab(
                                    plan: plan,
                                    searchQuery: _groupSearch,
                                    onSearchChanged: (v) =>
                                        setState(() => _groupSearch = v),
                                    onOpenGroup: (id) =>
                                        setState(() => _activeGroupId = id),
                                    onOpenWalkIn: () => _handleAddWalkIn(plan),
                                    onRefresh: _refreshPlan,
                                    canAddWalkIn: canCheckIn,
                                  ),
                                CheckInHubSubTab.tables => CheckInTablesTab(
                                    plan: plan,
                                    isMapMode: _tableMapMode,
                                    canEditSeating: canEditSeating,
                                    isSeatingPublished: isPublished,
                                    busy: _busy,
                                    onToggleMode: () => setState(
                                      () => _tableMapMode = !_tableMapMode,
                                    ),
                                    onInspectTable: (table) => _openSeatFlow(
                                      plan: plan,
                                      mode: SeatSheetMode.inspect,
                                      initialTable: table,
                                    ),
                                    onCreateTable: () =>
                                        _handleCreateTable(plan),
                                    onAutoArrange: () =>
                                        _handleAutoArrange(plan),
                                    onOpenComparison: () {
                                      showModalBottomSheet<void>(
                                        context: context,
                                        isScrollControlled: true,
                                        backgroundColor: Colors.transparent,
                                        builder: (_) =>
                                            OpsSeatingComparisonSheet(
                                          weddingId: widget.weddingId,
                                          receptionId: widget.reception?.id,
                                          canCaptureBaseline: canEditSeating,
                                        ),
                                      );
                                    },
                                    onOpenStudio: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => SeatingStudioScreen(
                                            weddingId: widget.weddingId,
                                            reception: widget.reception,
                                            access: widget.access,
                                          ),
                                        ),
                                      );
                                    },
                                    onTogglePublish: () =>
                                        _handleToggleSeatingPublished(
                                      isPublished,
                                    ),
                                  ),
                                CheckInHubSubTab.guests => CheckInAllGuestsTab(
                                    plan: plan,
                                    searchQuery: _guestSearch,
                                    activeFilter: _guestFilter,
                                    busy: _busy,
                                    canCheckIn: canCheckIn,
                                    canEditSeating: canEditSeating,
                                    onSearchChanged: (v) =>
                                        setState(() => _guestSearch = v),
                                    onFilterChanged: (f) =>
                                        setState(() => _guestFilter = f),
                                    onQuickCheckIn: (item) => _checkInPlaces(
                                      guestId: item.guestId,
                                      placeIds: [item.placeId],
                                      label: 'Đã điểm danh ${item.personName}',
                                      singleUndoPlaceId: item.placeId,
                                    ),
                                    onOpenAssign: (item) => _openSeatFlow(
                                      plan: plan,
                                      mode: SeatSheetMode.assign,
                                      subject: item,
                                    ),
                                  ),
                              },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (!inDetail &&
                _subTab == CheckInHubSubTab.groups &&
                canCheckIn &&
                _toastMessage == null)
              Positioned(
                right: 16,
                bottom: 16,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Material(
                      color: _fastGateContinuous
                          ? CheckInHubPalette.emerald600
                          : CheckInHubPalette.white,
                      elevation: 3,
                      shadowColor: const Color(0x221F1B1A),
                      shape: StadiumBorder(
                        side: BorderSide(
                          color: _fastGateContinuous
                              ? CheckInHubPalette.emerald600
                              : CheckInHubPalette.gray200,
                        ),
                      ),
                      child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: () {
                          setState(
                            () => _fastGateContinuous = !_fastGateContinuous,
                          );
                          _showToast(
                            _fastGateContinuous
                                ? 'Đã bật chế độ Quét cổng liên tục'
                                : 'Đã tắt chế độ Quét liên tục',
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.bolt_rounded,
                                size: 16,
                                color: _fastGateContinuous
                                    ? CheckInHubPalette.white
                                    : CheckInHubPalette.gray700,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Liên tục',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: _fastGateContinuous
                                      ? CheckInHubPalette.white
                                      : CheckInHubPalette.gray800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Material(
                      color: _fastGateContinuous
                          ? CheckInHubPalette.emerald600
                          : CheckInHubPalette.gray900,
                      elevation: 4,
                      shadowColor: const Color(0x331F1B1A),
                      borderRadius: BorderRadius.circular(999),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => _handleQrLookup(plan),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.qr_code_scanner_rounded,
                                size: 18,
                                color: CheckInHubPalette.white,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                _fastGateContinuous
                                    ? 'Quét cổng'
                                    : 'Quét nhanh',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: CheckInHubPalette.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (_toastMessage != null)
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: Center(
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: CheckInHubPalette.gray900,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x33000000),
                            blurRadius: 14,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 15,
                            color: CheckInHubPalette.emerald400,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              _toastMessage!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: CheckInHubPalette.white,
                              ),
                            ),
                          ),
                          if (_toastUndoAction != null) ...[
                            const SizedBox(width: 12),
                            GestureDetector(
                              onTap: _runUndo,
                              child: const Text(
                                'Hoàn tác',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: CheckInHubPalette.amber300,
                                  decoration: TextDecoration.underline,
                                  decorationColor: CheckInHubPalette.amber300,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _MainStickyHeader extends StatelessWidget {
  const _MainStickyHeader({
    required this.reception,
    required this.plan,
    required this.subTab,
    required this.onSubTabChanged,
    required this.onScanQr,
    required this.onTapCapacityBar,
    this.onBack,
    this.isOwner,
    this.liveAutoRefresh,
    this.onToggleLive,
    this.safeTop = false,
  });

  final ReceptionSummary? reception;
  final OpsSeatingPlan plan;
  final CheckInHubSubTab subTab;
  final ValueChanged<CheckInHubSubTab> onSubTabChanged;
  final VoidCallback? onScanQr;
  final VoidCallback onTapCapacityBar;
  final VoidCallback? onBack;
  final bool? isOwner;
  final bool? liveAutoRefresh;
  final VoidCallback? onToggleLive;
  final bool safeTop;

  @override
  Widget build(BuildContext context) {
    final status = (reception?.status ?? 'ACTIVE').toUpperCase();
    final topPad = safeTop ? MediaQuery.of(context).padding.top : 0.0;
    final capLevel = plan.capacityLevel;
    final (capBg, capBorder, capText) = switch (capLevel) {
      OpsCapacityLevel.full => (
          CheckInHubPalette.red50,
          CheckInHubPalette.red200,
          CheckInHubPalette.red700,
        ),
      OpsCapacityLevel.reserveOnly => (
          CheckInHubPalette.amber50,
          CheckInHubPalette.amber300,
          CheckInHubPalette.amber800,
        ),
      OpsCapacityLevel.warning => (
          CheckInHubPalette.amber50,
          CheckInHubPalette.amber200,
          CheckInHubPalette.amber700,
        ),
      OpsCapacityLevel.normal => (
          CheckInHubPalette.gray50,
          CheckInHubPalette.gray100,
          CheckInHubPalette.gray600,
        ),
    };

    return Container(
      padding: EdgeInsets.fromLTRB(16, topPad + 12, 16, 12),
      decoration: const BoxDecoration(
        color: CheckInHubPalette.white,
        border: Border(
          bottom: BorderSide(color: CheckInHubPalette.gray100),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (onBack != null)
                Padding(
                  padding: const EdgeInsets.only(right: 6, top: 2),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: onBack,
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(
                        Icons.chevron_left_rounded,
                        size: 22,
                        color: CheckInHubPalette.gray700,
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            '${(reception?.name ?? 'BUỔI TIỆC').toUpperCase()} · HÔM NAY',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.0,
                              color: CheckInHubPalette.gray400,
                            ),
                          ),
                        ),
                        if (isOwner != null) ...[
                          const SizedBox(width: 6),
                          Text(
                            isOwner! ? '· Chủ tiệc' : '· Đồng tổ chức',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: CheckInHubPalette.gray500,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Đón khách / Check-in',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.3,
                        color: CheckInHubPalette.gray900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (liveAutoRefresh != null && onToggleLive != null) ...[
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: onToggleLive,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: liveAutoRefresh!
                              ? CheckInHubPalette.emerald50
                              : CheckInHubPalette.gray100,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: liveAutoRefresh!
                                ? CheckInHubPalette.emerald200
                                : CheckInHubPalette.gray200,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: liveAutoRefresh!
                                    ? CheckInHubPalette.emerald500
                                    : CheckInHubPalette.gray400,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              liveAutoRefresh! ? 'Live' : 'Tạm dừng',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: liveAutoRefresh!
                                    ? CheckInHubPalette.emerald700
                                    : CheckInHubPalette.gray500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: CheckInHubPalette.emerald50,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: CheckInHubPalette.emerald200,
                        ),
                      ),
                      child: Text(
                        status,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.4,
                          color: CheckInHubPalette.emerald700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (onScanQr != null) ...[
                    ElevatedButton.icon(
                      onPressed: onScanQr,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: CheckInHubPalette.gray900,
                        foregroundColor: CheckInHubPalette.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: const Icon(Icons.qr_code_scanner_rounded, size: 14),
                      label: const Text(
                        'Quét QR',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: CheckInHubPalette.gray100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _SegmentTabButton(
                  label: 'Đón khách',
                  selected: subTab == CheckInHubSubTab.groups,
                  onTap: () => onSubTabChanged(CheckInHubSubTab.groups),
                ),
                _SegmentTabButton(
                  label: 'Bàn (${plan.tables.length})',
                  selected: subTab == CheckInHubSubTab.tables,
                  onTap: () => onSubTabChanged(CheckInHubSubTab.tables),
                ),
                _SegmentTabButton(
                  label: 'Khách (${plan.places.length})',
                  selected: subTab == CheckInHubSubTab.guests,
                  onTap: () => onSubTabChanged(CheckInHubSubTab.guests),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _CompactStatBox(
                  value: '${plan.arrivedCount}',
                  label: 'Đã đến',
                  valueColor: CheckInHubPalette.emerald600,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CompactStatBox(
                  value: '${plan.seatedPendingCount}',
                  label: 'Chưa đến',
                  valueColor: CheckInHubPalette.gray900,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CompactStatBox(
                  value: '${plan.unseatedCount}',
                  label: 'Chưa có bàn',
                  valueColor: CheckInHubPalette.amber600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onTapCapacityBar,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: capBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: capBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      plan.capacitySummaryText,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: capLevel == OpsCapacityLevel.normal
                            ? FontWeight.w400
                            : FontWeight.w500,
                        color: capText,
                        fontFeatures: CheckInHubPalette.tabularNums,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: capText.withValues(alpha: 0.7),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailStickyHeader extends StatelessWidget {
  const _DetailStickyHeader({
    required this.groupId,
    required this.onBack,
    this.safeTop = false,
  });

  final String groupId;
  final VoidCallback onBack;
  final bool safeTop;

  @override
  Widget build(BuildContext context) {
    final topPad = safeTop ? MediaQuery.of(context).padding.top : 0.0;
    final shortCode =
        groupId.length > 6 ? groupId.substring(0, 6).toUpperCase() : groupId.toUpperCase();
    return Container(
      padding: EdgeInsets.fromLTRB(12, topPad + 10, 12, 10),
      decoration: const BoxDecoration(
        color: CheckInHubPalette.white,
        border: Border(
          bottom: BorderSide(color: CheckInHubPalette.gray100),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TextButton.icon(
            onPressed: onBack,
            style: TextButton.styleFrom(
              foregroundColor: CheckInHubPalette.gray600,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: const Icon(Icons.chevron_left_rounded, size: 20),
            label: const Text(
              'Quay lại',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: CheckInHubPalette.gray100,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.qr_code_rounded,
                  size: 14,
                  color: CheckInHubPalette.gray600,
                ),
                const SizedBox(width: 5),
                Text(
                  'QR-$shortCode',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: CheckInHubPalette.gray600,
                    fontFeatures: CheckInHubPalette.tabularNums,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentTabButton extends StatelessWidget {
  const _SegmentTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: selected ? CheckInHubPalette.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x0F000000),
                      blurRadius: 3,
                      offset: Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: selected
                  ? CheckInHubPalette.gray900
                  : CheckInHubPalette.gray500,
              fontFeatures: CheckInHubPalette.tabularNums,
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactStatBox extends StatelessWidget {
  const _CompactStatBox({
    required this.value,
    required this.label,
    required this.valueColor,
  });

  final String value;
  final String label;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: CheckInHubPalette.gray50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CheckInHubPalette.gray100),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: valueColor,
              fontFeatures: CheckInHubPalette.tabularNums,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: CheckInHubPalette.gray500,
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflineStatusStrip extends StatelessWidget {
  const _OfflineStatusStrip({
    required this.cachedAt,
    required this.onRetry,
  });

  final DateTime? cachedAt;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final timeStr = cachedAt != null
        ? DateFormat('HH:mm').format(cachedAt!.toLocal())
        : null;
    final label = timeStr != null
        ? 'Đang xem dữ liệu offline (lưu lúc $timeStr) · Check-in sẽ tự lưu chờ đồng bộ'
        : 'Đang xem dữ liệu offline · Check-in sẽ tự lưu chờ đồng bộ';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: const BoxDecoration(
        color: CheckInHubPalette.amber50,
        border: Border(
          bottom: BorderSide(color: CheckInHubPalette.amber200),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 16,
            color: CheckInHubPalette.amber800,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: CheckInHubPalette.amber800,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: CheckInHubPalette.amber800,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              backgroundColor: CheckInHubPalette.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
                side: const BorderSide(color: CheckInHubPalette.amber200),
              ),
            ),
            child: const Text(
              'Thử lại',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
