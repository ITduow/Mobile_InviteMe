import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../shared/ui/app_ui_components.dart';
import '../../../../shared/ui/app_ui_tokens.dart';
import '../../../guest/domain/entities/guest_models.dart';
import '../../../weddings/domain/wedding_models.dart';
import '../../domain/ops_models.dart';
import '../providers/ops_providers.dart';
import '../widgets/checkin_hub/checkin_assign_seat_sheet.dart';
import '../widgets/checkin_hub/checkin_hub_palette.dart';
import '../widgets/checkin_hub/checkin_table_editor_sheets.dart';

const double _kTableCellSize = 234.0;
const double _kTableSpacing = 270.0;
const double _kTopOffset = 202.0;
const double _kBrideStartX = 32.0;
const double _kAisleWidth = 128.0;
const double _kGridSnap = 10.0;

String canvasObjectLabel(String type) {
  return switch (type) {
    'entrance' => 'Cửa vào',
    'giftTable' => 'Bàn lễ tân / Quà',
    'danceFloor' => 'Sàn nhảy',
    'aisle' => 'Lối đi',
    'stage' => 'Sân khấu',
    _ => 'Vật thể',
  };
}

IconData canvasObjectIcon(String type) {
  return switch (type) {
    'entrance' => Icons.door_front_door_outlined,
    'giftTable' => Icons.card_giftcard_outlined,
    'danceFloor' => Icons.music_note_rounded,
    'aisle' => Icons.straighten_rounded,
    'stage' => Icons.theater_comedy_outlined,
    _ => Icons.widgets_outlined,
  };
}

({double w, double h}) defaultCanvasObjectSize(String type) {
  return switch (type) {
    'danceFloor' => (w: 240, h: 150),
    'aisle' => (w: 88, h: 340),
    'stage' => (w: 250, h: 112),
    'giftTable' => (w: 164, h: 68),
    'entrance' => (w: 164, h: 56),
    _ => (w: 140, h: 64),
  };
}

String _seatInitials(String fullName, int fallbackSeat) {
  final parts = fullName
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '$fallbackSeat';
  if (parts.length == 1) {
    return parts.first.substring(0, math.min(2, parts.first.length)).toUpperCase();
  }
  return '${parts[parts.length - 2][0]}${parts.last[0]}'.toUpperCase();
}

enum _StudioMode { view, dragSeats, dragLayout }

enum _StudioSelectionKind { none, table, stage, object }

final class _SeatDragPayload {
  const _SeatDragPayload({
    required this.placeId,
    required this.name,
    required this.isSeated,
    required this.checkedIn,
    this.sourceTableId,
    this.sourceTableName,
    this.sourceSeatNumber,
  });

  final String placeId;
  final String name;
  final bool isSeated;
  final bool checkedIn;
  final String? sourceTableId;
  final String? sourceTableName;
  final int? sourceSeatNumber;
}

/// Full-screen interactive Seating Studio with 1:1 Web `SeatingCanvas` parity:
/// - **Kéo ghế**: Drag & drop (or 2-tap) any seat/guest directly between tables,
///   swap two guests, or drag from/to the Unseated Guest Queue tray!
/// - **Kéo bàn**: Drag & drop Tables, Stage, and Hall Objects (`UPDATE_CANVAS_LAYOUT`),
///   switch table shapes (`round` / `twoSided` / `fourSided`), and add/delete objects.
/// - **Xem**: Pan/zoom freely, tap any table to view details, check-in, edit, merge, delete.
/// - Auto-Arrange / Auto-Generate preview & apply, Reserve Planner, Publish toggle.
class SeatingStudioScreen extends ConsumerStatefulWidget {
  const SeatingStudioScreen({
    super.key,
    required this.weddingId,
    required this.reception,
    required this.access,
    this.initialEditMode = true,
  });

  final String weddingId;
  final ReceptionSummary? reception;
  final WeddingAccess access;
  final bool initialEditMode;

  @override
  ConsumerState<SeatingStudioScreen> createState() =>
      _SeatingStudioScreenState();
}

class _SeatingStudioScreenState extends ConsumerState<SeatingStudioScreen> {
  final TransformationController _transform = TransformationController();
  late _StudioMode _mode;
  bool _busy = false;
  bool _hasUnsavedLayout = false;
  bool _isDraggingItem = false;
  bool _trayExpanded = true;

  int? _hydratedPlanVersion;
  int _hydratedTableCount = -1;
  Size? _lastViewportSize;

  // Mutable working layout state (synced to backend via UPDATE_CANVAS_LAYOUT)
  final Map<String, ({double x, double y, String shape})> _tablePositions = {};
  OpsCanvasPoint _stage = const OpsCanvasPoint(
    x: 420,
    y: 44,
    width: 250,
    height: 108,
  );
  List<OpsCanvasObject> _objects = [];

  _StudioSelectionKind _selKind = _StudioSelectionKind.none;
  String? _selId;

  // Selected guest for 2-tap move/swap in Kéo ghế mode
  _SeatDragPayload? _pickedSeat;

  String? get _receptionId => widget.reception?.id;

  bool get _canEditSeating => widget.access.can(WeddingPermissions.seatingEdit);

  @override
  void initState() {
    super.initState();
    _mode = (widget.initialEditMode && _canEditSeating)
        ? _StudioMode.dragSeats
        : _StudioMode.view;
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _refreshAll() {
    final key = (weddingId: widget.weddingId, receptionId: _receptionId);
    ref.invalidate(opsSeatingPlanProvider(key));
    ref.invalidate(opsSeatingPublicationProvider(key));
    ref.invalidate(opsArrivalsProvider(key));
  }

  void _hydrateLayoutIfNeeded(OpsSeatingPlan plan) {
    if (_hasUnsavedLayout && _hydratedPlanVersion == plan.version) {
      for (final t in plan.tables) {
        if (!_tablePositions.containsKey(t.id)) {
          _tablePositions[t.id] = _defaultPosForTable(plan, t);
        }
      }
      final validIds = plan.tables.map((t) => t.id).toSet();
      _tablePositions.removeWhere((id, _) => !validIds.contains(id));
      return;
    }

    if (_hydratedPlanVersion == plan.version &&
        _hydratedTableCount == plan.tables.length) {
      return;
    }

    _hydratedPlanVersion = plan.version;
    _hydratedTableCount = plan.tables.length;
    _tablePositions.clear();
    for (final t in plan.tables) {
      _tablePositions[t.id] = _defaultPosForTable(plan, t);
    }

    OpsCanvasObject? embeddedStage;
    if (plan.canvasStage == null) {
      for (final obj in plan.canvasObjects) {
        if (obj.type == 'stage') {
          embeddedStage = obj;
          break;
        }
      }
    }

    if (plan.canvasStage != null) {
      _stage = OpsCanvasPoint(
        x: plan.canvasStage!.x,
        y: plan.canvasStage!.y,
        width: plan.canvasStage!.width ?? 250,
        height: plan.canvasStage!.height ?? 112,
      );
      _objects = List<OpsCanvasObject>.from(plan.canvasObjects);
    } else if (embeddedStage != null) {
      _stage = OpsCanvasPoint(
        x: embeddedStage.x,
        y: embeddedStage.y,
        width: embeddedStage.width ?? 250,
        height: embeddedStage.height ?? 112,
      );
      _objects = plan.canvasObjects
          .where((o) => o.id != embeddedStage!.id)
          .toList();
    } else {
      final bounds = _computeContentBounds();
      final centerX = (bounds.minX + bounds.maxX) / 2;
      _stage = OpsCanvasPoint(
        x: _snap(centerX - 125),
        y: math.min(20.0, bounds.minY - 112 - 28),
        width: 250,
        height: 112,
      );
      _objects = List<OpsCanvasObject>.from(plan.canvasObjects);
    }
    _hasUnsavedLayout = false;
  }

  ({double x, double y, String shape}) _defaultPosForTable(
    OpsSeatingPlan plan,
    OpsSeatingTable table,
  ) {
    if (table.x != null && table.y != null) {
      return (x: table.x!, y: table.y!, shape: table.shape);
    }
    final mode = plan.receptionMode ?? 'JOINT';
    final single = mode == 'BRIDE' || mode == 'GROOM';
    final brideCols = math.max(1, plan.brideTablesPerRow);
    final groomCols = math.max(1, plan.groomTablesPerRow);
    final looseCols =
        single ? (mode == 'BRIDE' ? brideCols : groomCols) : brideCols;
    final aisleStart = brideCols * _kTableSpacing + 14;
    final groomStart = aisleStart + _kAisleWidth + 18;
    if (table.row != null && table.column != null && table.side != null) {
      final r = math.max(1, table.row!) - 1;
      final c = math.max(1, table.column!) - 1;
      return (
        x: (!single && table.side == 'GROOM' ? groomStart : _kBrideStartX) +
            c * _kTableSpacing,
        y: _kTopOffset + r * _kTableSpacing,
        shape: table.shape,
      );
    }
    final looseTables = plan.tables
        .where((t) => t.side == null || t.row == null || t.column == null)
        .toList();
    final lastRow = plan.tables.fold<int>(
      0,
      (prev, t) => math.max(prev, t.row ?? 0),
    );
    final idx = math.max(0, looseTables.indexWhere((t) => t.id == table.id));
    final r = lastRow + (idx ~/ looseCols);
    final c = idx % looseCols;
    return (
      x: _kBrideStartX + c * _kTableSpacing,
      y: _kTopOffset + r * _kTableSpacing,
      shape: table.shape,
    );
  }

  ({double minX, double minY, double maxX, double maxY})
      _computeContentBounds() {
    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = double.negativeInfinity;
    var maxY = double.negativeInfinity;

    void include(double x, double y, double w, double h) {
      if (x < minX) minX = x;
      if (y < minY) minY = y;
      if (x + w > maxX) maxX = x + w;
      if (y + h > maxY) maxY = y + h;
    }

    for (final p in _tablePositions.values) {
      include(p.x, p.y, _kTableCellSize, _kTableCellSize);
    }
    for (final o in _objects) {
      final def = defaultCanvasObjectSize(o.type);
      include(o.x, o.y, o.width ?? def.w, o.height ?? def.h);
    }
    if (!minX.isFinite) {
      return (minX: 0, minY: 160, maxX: 900, maxY: 760);
    }
    return (minX: minX, minY: minY, maxX: maxX, maxY: maxY);
  }

  ({double minX, double minY, double width, double height})
      _computeWorldBounds() {
    final b = _computeContentBounds();
    var minX = math.min(b.minX, _stage.x);
    var minY = math.min(b.minY, _stage.y);
    var maxX = math.max(b.maxX, _stage.x + (_stage.width ?? 250));
    var maxY = math.max(b.maxY, _stage.y + (_stage.height ?? 108));
    const margin = 160.0;
    minX -= margin;
    minY -= margin;
    maxX += margin;
    maxY += margin;
    return (
      minX: minX,
      minY: minY,
      width: math.max(960, maxX - minX),
      height: math.max(820, maxY - minY),
    );
  }

  double _snap(double v) => (v / _kGridSnap).round() * _kGridSnap;

  void _fitToViewport(Size viewport) {
    if (viewport.width <= 0 || viewport.height <= 0) return;
    final world = _computeWorldBounds();
    final sx = (viewport.width - 16) / world.width;
    final sy = (viewport.height - 16) / world.height;
    final fitScale = math.min(sx, sy).clamp(0.24, 0.95);
    final dx = (viewport.width - world.width * fitScale) / 2;
    final dy = (viewport.height - world.height * fitScale) / 2;
    _transform.value = Matrix4.identity()
      ..translateByDouble(dx, dy, 0.0, 1.0)
      ..scaleByDouble(fitScale, fitScale, 1.0, 1.0);
  }

  void _zoomBy(double factor, Size viewport) {
    final current = _transform.value.clone();
    final curScale = current.getMaxScaleOnAxis();
    final nextScale = (curScale * factor).clamp(0.2, 2.2);
    final actualFactor = nextScale / curScale;
    final cx = viewport.width / 2;
    final cy = viewport.height / 2;
    final focal = Matrix4.identity()
      ..translateByDouble(cx, cy, 0.0, 1.0)
      ..scaleByDouble(actualFactor, actualFactor, 1.0, 1.0)
      ..translateByDouble(-cx, -cy, 0.0, 1.0);
    _transform.value = focal..multiply(current);
  }

  void _showToast(String message, {bool isError = false}) {
    if (!mounted) return;
    final ui = context.ui;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
          backgroundColor: isError ? ui.redText : ui.ctaBg,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          margin: EdgeInsets.fromLTRB(
            16,
            0,
            16,
            _mode == _StudioMode.dragSeats && _canEditSeating ? 124 : 16,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  /// Handles dropping (or 2-tapping) [payload] onto seat [seatNumber] of [targetTable].
  Future<void> _handleSeatDrop({
    required OpsSeatingPlan plan,
    required _SeatDragPayload payload,
    required OpsSeatingTable targetTable,
    required int seatNumber,
    required OpsSeatedGuest? occupant,
  }) async {
    if (_busy) return;
    if (payload.sourceTableId == targetTable.id &&
        payload.sourceSeatNumber == seatNumber) {
      setState(() => _pickedSeat = null);
      return;
    }
    if (targetTable.isReserve && !targetTable.isOpen) {
      _showToast(
        'Bàn dự phòng ${targetTable.name} đang đóng — hãy mở bàn trước khi xếp khách.',
        isError: true,
      );
      return;
    }

    setState(() {
      _busy = true;
      _pickedSeat = null;
    });
    unawaited(HapticFeedback.lightImpact());
    try {
      final repo = ref.read(opsRepositoryProvider);
      if (occupant == null) {
        // Move/assign into empty seat
        await repo.movePlacesToTable(
          weddingId: widget.weddingId,
          receptionId: _receptionId,
          expectedVersion: plan.version,
          placeIds: [payload.placeId],
          tableId: targetTable.id,
          seatNumber: seatNumber,
        );
        _refreshAll();
        _showToast(
          'Đã xếp ${payload.name} vào ${targetTable.name} · G$seatNumber',
        );
      } else if (occupant.isWalkIn || occupant.placeId == null) {
        _showToast(
          'Ghế G$seatNumber đang là khách vãng lai, không thể đổi chéo trực tiếp.',
          isError: true,
        );
      } else if (occupant.placeId == payload.placeId) {
        // Same guest
      } else if (payload.isSeated) {
        // Both guests are seated -> atomic SWAP_PLACES!
        await repo.swapPlaces(
          weddingId: widget.weddingId,
          receptionId: _receptionId,
          expectedVersion: plan.version,
          firstPlaceId: payload.placeId,
          secondPlaceId: occupant.placeId!,
        );
        _refreshAll();
        _showToast('Đã đổi chéo ${payload.name} ↔ ${occupant.name}');
      } else {
        // Unseated guest dropped onto occupied seat
        if (occupant.checkedIn) {
          _showToast(
            '${occupant.name} đã check-in — hãy chọn ghế trống hoặc chuyển ${occupant.name} trước.',
            isError: true,
          );
          return;
        }
        if (occupant.isDeclined) {
          await repo.movePlacesToTable(
            weddingId: widget.weddingId,
            receptionId: _receptionId,
            expectedVersion: plan.version,
            placeIds: [payload.placeId],
            tableId: targetTable.id,
            seatNumber: seatNumber,
            releasePlaceIds: [occupant.placeId!],
          );
        } else {
          final afterUnassign = await repo.unassignPlaces(
            weddingId: widget.weddingId,
            receptionId: _receptionId,
            expectedVersion: plan.version,
            placeIds: [occupant.placeId!],
          );
          await repo.movePlacesToTable(
            weddingId: widget.weddingId,
            receptionId: _receptionId,
            expectedVersion: afterUnassign.version,
            placeIds: [payload.placeId],
            tableId: targetTable.id,
            seatNumber: seatNumber,
          );
        }
        _refreshAll();
        _showToast(
          'Đã xếp ${payload.name} vào ${targetTable.name} · G$seatNumber (${occupant.name} chuyển về chưa có bàn)',
        );
      }
    } on AppFailure catch (f) {
      _showToast(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Drops a seated guest back onto the Unseated Queue tray to unassign their seat.
  Future<void> _handleUnassignDrop(
    OpsSeatingPlan plan,
    _SeatDragPayload payload,
  ) async {
    if (_busy || !payload.isSeated) return;
    if (payload.checkedIn) {
      _showToast(
        '${payload.name} đã check-in — hãy kéo sang ghế khác thay vì gỡ khỏi bàn.',
        isError: true,
      );
      return;
    }
    setState(() {
      _busy = true;
      _pickedSeat = null;
    });
    unawaited(HapticFeedback.lightImpact());
    try {
      await ref.read(opsRepositoryProvider).unassignPlaces(
            weddingId: widget.weddingId,
            receptionId: _receptionId,
            expectedVersion: plan.version,
            placeIds: [payload.placeId],
          );
      _refreshAll();
      _showToast(
        'Đã gỡ ${payload.name} khỏi ${payload.sourceTableName ?? 'bàn'} về danh sách chờ xếp.',
      );
    } on AppFailure catch (f) {
      _showToast(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _saveLayout(OpsSeatingPlan plan) async {
    setState(() => _busy = true);
    try {
      final validIds = plan.tables.map((t) => t.id).toSet();
      final filteredTables = <String, ({double x, double y, String shape})>{
        for (final entry in _tablePositions.entries)
          if (validIds.contains(entry.key)) entry.key: entry.value,
      };
      await ref.read(opsRepositoryProvider).updateCanvasLayout(
            weddingId: widget.weddingId,
            receptionId: _receptionId,
            expectedVersion: plan.version,
            tables: filteredTables,
            stage: _stage,
            objects: _objects,
            receptionMode: plan.receptionMode,
          );
      setState(() {
        _hasUnsavedLayout = false;
        _hydratedPlanVersion = null;
      });
      _refreshAll();
      if (mounted) {
        context.showSnackBar('Đã lưu bố cục sơ đồ bàn (đồng bộ 1:1 với Web)!');
      }
      return true;
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openPaletteSheet(OpsSeatingPlan plan) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => UiBottomSheetShell(
        title: 'Thêm bàn & vật thể sảnh',
        subtitle: 'Thêm nhanh giống bảng công cụ trên Web InviteMe.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const UiSectionHeading('Bàn tiệc'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _PaletteTile(
                    icon: Icons.circle_outlined,
                    label: 'Bàn tròn',
                    onTap: () => Navigator.of(ctx).pop('table:round'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _PaletteTile(
                    icon: Icons.table_rows_outlined,
                    label: 'Dài 2 mặt',
                    onTap: () => Navigator.of(ctx).pop('table:twoSided'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _PaletteTile(
                    icon: Icons.crop_landscape_rounded,
                    label: 'Dài 4 mặt',
                    onTap: () => Navigator.of(ctx).pop('table:fourSided'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const UiSectionHeading('Vật thể sảnh'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final type in const [
                  'entrance',
                  'giftTable',
                  'danceFloor',
                  'aisle',
                  'stage',
                ])
                  SizedBox(
                    width: 112,
                    child: _PaletteTile(
                      icon: canvasObjectIcon(type),
                      label: canvasObjectLabel(type),
                      onTap: () => Navigator.of(ctx).pop('object:$type'),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;

    if (choice.startsWith('table:')) {
      final shape = choice.substring('table:'.length);
      final draft = await showCreateTableSheet(
        context,
        suggestedIndex: plan.tables.length + 1,
      );
      if (draft == null || !mounted) return;
      setState(() => _busy = true);
      try {
        final repo = ref.read(opsRepositoryProvider);
        late final OpsSeatingPlan updated;
        if (draft.isReserve) {
          updated = await repo.addEmergencyReserveTable(
            weddingId: widget.weddingId,
            receptionId: _receptionId,
            expectedVersion: plan.version,
            capacity: draft.capacity,
            reason: draft.reason ?? 'Kê thêm bàn dự phòng trên di động',
          );
        } else {
          updated = await repo.createTable(
            weddingId: widget.weddingId,
            receptionId: _receptionId,
            expectedVersion: plan.version,
            name: draft.name,
            capacity: draft.capacity,
            side: draft.side,
          );
        }
        final existingIds = plan.tables.map((t) => t.id).toSet();
        final newlyCreated =
            updated.tables.where((t) => !existingIds.contains(t.id)).firstOrNull;
        if (newlyCreated != null) {
          final pos = _defaultPosForTable(updated, newlyCreated);
          _tablePositions[newlyCreated.id] = (
            x: pos.x,
            y: pos.y,
            shape: shape,
          );
          if (shape != 'round') {
            await repo.updateCanvasLayout(
              weddingId: widget.weddingId,
              receptionId: _receptionId,
              expectedVersion: updated.version,
              tables: {
                for (final t in updated.tables)
                  t.id: _tablePositions[t.id] ?? _defaultPosForTable(updated, t),
              },
              stage: _stage,
              objects: _objects,
              receptionMode: updated.receptionMode,
            );
          }
          setState(() {
            _selKind = _StudioSelectionKind.table;
            _selId = newlyCreated.id;
            _hydratedPlanVersion = null;
          });
        }
        _refreshAll();
        if (mounted) {
          context.showSnackBar(
            draft.isReserve
                ? 'Đã kê & mở bàn dự phòng mới!'
                : 'Đã thêm bàn ${draft.name}!',
          );
        }
      } on AppFailure catch (f) {
        if (mounted) context.showSnackBar(f.message, isError: true);
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    } else if (choice.startsWith('object:')) {
      final type = choice.substring('object:'.length);
      final def = defaultCanvasObjectSize(type);
      final bounds = _computeContentBounds();
      final newObj = OpsCanvasObject(
        id: 'obj_${type}_${DateTime.now().millisecondsSinceEpoch}',
        type: type,
        x: _snap((bounds.minX + bounds.maxX) / 2 - def.w / 2),
        y: _snap(bounds.maxY + 24),
        width: def.w,
        height: def.h,
      );
      setState(() {
        _mode = _StudioMode.dragLayout;
        _objects = [..._objects, newObj];
        _selKind = _StudioSelectionKind.object;
        _selId = newObj.id;
        _hasUnsavedLayout = true;
      });
      context.showSnackBar(
        'Đã thêm ${canvasObjectLabel(type)} — kéo để đặt vị trí rồi bấm Lưu bố cục.',
      );
    }
  }

  Future<void> _openReservePlannerSheet(OpsSeatingPlan plan) async {
    final currentReserves = plan.tables.where((t) => t.isReserve).toList();
    var count = currentReserves.length;
    var capacity = currentReserves.isNotEmpty &&
            const [8, 10, 12].contains(currentReserves.first.capacity)
        ? currentReserves.first.capacity
        : 10;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheet) {
          final ui = context.ui;
          return UiBottomSheetShell(
            title: 'Dự trù bàn dự phòng',
            subtitle:
                'Cài đặt tổng số bàn dự phòng chuẩn bị cùng nhà hàng (hiện có ${currentReserves.length} bàn).',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Số bàn dự phòng',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: ui.textPrimary,
                      ),
                    ),
                    Row(
                      children: [
                        IconButton.outlined(
                          onPressed: count > 0
                              ? () => setSheet(() => count--)
                              : null,
                          icon: const Icon(Icons.remove_rounded, size: 16),
                          visualDensity: VisualDensity.compact,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Text(
                            '$count bàn',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: ui.textPrimary,
                              fontFeatures: AppUiTokens.tabularNums,
                            ),
                          ),
                        ),
                        IconButton.outlined(
                          onPressed: count < 30
                              ? () => setSheet(() => count++)
                              : null,
                          icon: const Icon(Icons.add_rounded, size: 16),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Số ghế mỗi bàn dự phòng',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: ui.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                UiSegmentedControl<int>(
                  selected: capacity,
                  items: const [
                    (value: 8, label: '8 ghế'),
                    (value: 10, label: '10 ghế'),
                    (value: 12, label: '12 ghế'),
                  ],
                  onChanged: (v) => setSheet(() => capacity = v),
                ),
                const SizedBox(height: 18),
                UiPrimaryButton(
                  label: 'Lưu cấu hình $count bàn dự phòng',
                  icon: Icons.check_rounded,
                  onPressed: () => Navigator.of(ctx).pop(true),
                ),
              ],
            ),
          );
        },
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).setReserveTables(
            weddingId: widget.weddingId,
            receptionId: _receptionId,
            expectedVersion: plan.version,
            tableCount: count,
            capacity: capacity,
          );
      setState(() => _hydratedPlanVersion = null);
      _refreshAll();
      if (mounted) {
        context.showSnackBar(
          'Đã cập nhật dự trù $count bàn dự phòng ($capacity ghế/bàn).',
        );
      }
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openAutoSuggestSheet(OpsSeatingPlan plan) async {
    final hasMainTables = plan.tables.any((t) => !t.isReserve);
    if (!hasMainTables) {
      await _openGenerateSeatingSheet(plan);
    } else {
      await _openArrangeSeatingSheet(plan);
    }
  }

  Future<void> _openGenerateSeatingSheet(OpsSeatingPlan plan) async {
    var capacity = 10;
    var mode = plan.receptionMode ?? 'JOINT';
    var excludeDeclined = true;
    var loadingPreview = false;
    OpsGeneratePreview? preview;
    String? error;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheet) {
          final ui = context.ui;
          Future<void> loadPreview() async {
            setSheet(() {
              loadingPreview = true;
              error = null;
            });
            try {
              final res =
                  await ref.read(opsRepositoryProvider).previewGenerateSeating(
                        weddingId: widget.weddingId,
                        receptionId: _receptionId,
                        expectedVersion: plan.version,
                        tableCapacity: capacity,
                        receptionMode: mode,
                        excludeDeclined: excludeDeclined,
                      );
              setSheet(() => preview = res);
            } on AppFailure catch (f) {
              setSheet(() => error = f.message);
            } finally {
              setSheet(() => loadingPreview = false);
            }
          }

          return UiBottomSheetShell(
            title: 'Gợi ý tạo sơ đồ bàn tự động',
            subtitle:
                'Hệ thống tự chia bàn theo nhóm khách, gia đình hai bên và số ghế/mâm.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                UiSegmentedControl<int>(
                  selected: capacity,
                  items: const [
                    (value: 8, label: '8 ghế/mâm'),
                    (value: 10, label: '10 ghế/mâm'),
                    (value: 12, label: '12 ghế/mâm'),
                  ],
                  onChanged: (v) => setSheet(() {
                    capacity = v;
                    preview = null;
                  }),
                ),
                const SizedBox(height: 10),
                UiSegmentedControl<String>(
                  selected: mode,
                  items: const [
                    (value: 'JOINT', label: 'Tiệc chung'),
                    (value: 'BRIDE', label: 'Nhà gái'),
                    (value: 'GROOM', label: 'Nhà trai'),
                  ],
                  onChanged: (v) => setSheet(() {
                    mode = v;
                    preview = null;
                  }),
                ),
                const SizedBox(height: 8),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Bỏ qua khách đã báo không đi',
                    style: TextStyle(fontSize: 13),
                  ),
                  value: excludeDeclined,
                  onChanged: (v) => setSheet(() {
                    excludeDeclined = v;
                    preview = null;
                  }),
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    error!,
                    style: TextStyle(fontSize: 12, color: ui.redText),
                  ),
                ],
                if (preview != null) ...[
                  const SizedBox(height: 10),
                  UiStatGrid(
                    stats: [
                      (
                        value: '${preview!.tablesCount}',
                        label: 'Bàn gợi ý',
                        valueColor: null,
                      ),
                      (
                        value: '${preview!.placesCount}',
                        label: 'Suất được xếp',
                        valueColor: ui.emeraldText,
                      ),
                      (
                        value: '${preview!.emptySeats}',
                        label: 'Ghế dư',
                        valueColor: null,
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                if (preview == null)
                  UiPrimaryButton(
                    label: 'Xem trước gợi ý xếp bàn',
                    icon: Icons.auto_awesome_rounded,
                    loading: loadingPreview,
                    onPressed: loadPreview,
                  )
                else
                  UiPrimaryButton(
                    label: 'Áp dụng tạo ${preview!.tablesCount} bàn ngay',
                    icon: Icons.check_rounded,
                    loading: loadingPreview,
                    onPressed: () async {
                      setSheet(() => loadingPreview = true);
                      try {
                        await ref
                            .read(opsRepositoryProvider)
                            .applyGenerateSeating(
                              weddingId: widget.weddingId,
                              receptionId: _receptionId,
                              expectedVersion: preview!.sourceVersion,
                              sourceFingerprint: preview!.sourceFingerprint,
                              algorithmVersion: preview!.algorithmVersion,
                              tableCapacity: capacity,
                              receptionMode: mode,
                              excludeDeclined: excludeDeclined,
                            );
                        setState(() => _hydratedPlanVersion = null);
                        _refreshAll();
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        if (mounted) {
                          this.context.showSnackBar(
                                'Đã áp dụng sơ đồ ${preview!.tablesCount} bàn thành công!',
                              );
                        }
                      } on AppFailure catch (f) {
                        setSheet(() {
                          error = f.message;
                          loadingPreview = false;
                        });
                      }
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openArrangeSeatingSheet(OpsSeatingPlan plan) async {
    var allowCrossGroup = false;
    var loading = false;
    OpsArrangePreview? preview;
    String? error;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheet) {
          final ui = context.ui;
          Future<void> loadPreview() async {
            setSheet(() {
              loading = true;
              error = null;
            });
            try {
              final res =
                  await ref.read(opsRepositoryProvider).previewArrangeSeating(
                        weddingId: widget.weddingId,
                        receptionId: _receptionId,
                        expectedVersion: plan.version,
                        allowCrossGroupFill: allowCrossGroup,
                      );
              setSheet(() => preview = res);
            } on AppFailure catch (f) {
              setSheet(() => error = f.message);
            } finally {
              setSheet(() => loading = false);
            }
          }

          return UiBottomSheetShell(
            title: 'Gợi ý xếp khách chưa có bàn',
            subtitle:
                'Giữ nguyên ghế của khách đã xếp, tự nhả ghế người báo không đi và ghép khách mới vào bàn phù hợp.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Cho phép ghép linh hoạt & dùng bàn DP đã mở',
                    style: TextStyle(fontSize: 13),
                  ),
                  value: allowCrossGroup,
                  onChanged: (v) => setSheet(() {
                    allowCrossGroup = v;
                    preview = null;
                  }),
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    error!,
                    style: TextStyle(fontSize: 12, color: ui.redText),
                  ),
                ],
                if (preview != null) ...[
                  const SizedBox(height: 10),
                  UiStatGrid(
                    stats: [
                      (
                        value: '+${preview!.newlyAssignedCount}',
                        label: 'Xếp mới',
                        valueColor: ui.emeraldText,
                      ),
                      (
                        value: '${preview!.preservedCount}',
                        label: 'Giữ nguyên',
                        valueColor: null,
                      ),
                      (
                        value: '${preview!.releasedCount}',
                        label: 'Nhả ghế vắng',
                        valueColor: ui.amberText,
                      ),
                    ],
                  ),
                  if (preview!.unassignedCount > 0) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Còn ${preview!.unassignedCount} nhóm chưa đủ ghế trống để ghép tự động.',
                      style: TextStyle(fontSize: 11.5, color: ui.amberText),
                    ),
                  ],
                ],
                const SizedBox(height: 14),
                if (preview == null)
                  UiPrimaryButton(
                    label: 'Xem trước kết quả xếp tự động',
                    icon: Icons.auto_awesome_rounded,
                    loading: loading,
                    onPressed: loadPreview,
                  )
                else
                  UiPrimaryButton(
                    label: preview!.newlyAssignedCount == 0 &&
                            preview!.releasedCount == 0
                        ? 'Không có thay đổi mới'
                        : 'Áp dụng xếp chỗ ngay',
                    icon: Icons.check_rounded,
                    loading: loading,
                    onPressed: preview!.newlyAssignedCount == 0 &&
                            preview!.releasedCount == 0
                        ? null
                        : () async {
                            setSheet(() => loading = true);
                            try {
                              await ref
                                  .read(opsRepositoryProvider)
                                  .applyArrangeSeating(
                                    weddingId: widget.weddingId,
                                    receptionId: _receptionId,
                                    expectedVersion: preview!.sourceVersion,
                                    sourceFingerprint:
                                        preview!.sourceFingerprint,
                                    algorithmVersion:
                                        preview!.algorithmVersion,
                                    allowCrossGroupFill: allowCrossGroup,
                                  );
                              setState(() => _hydratedPlanVersion = null);
                              _refreshAll();
                              if (ctx.mounted) Navigator.of(ctx).pop();
                              if (mounted) {
                                this.context.showSnackBar(
                                      'Đã áp dụng xếp thêm ${preview!.newlyAssignedCount} khách!',
                                    );
                              }
                            } on AppFailure catch (f) {
                              setSheet(() {
                                error = f.message;
                                loading = false;
                              });
                            }
                          },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _inspectTableInStudio(
    OpsSeatingPlan plan,
    OpsSeatingTable table,
  ) async {
    final outcome = await showCheckInAssignSeatSheet(
      context: context,
      plan: plan,
      mode: SeatSheetMode.inspect,
      initialTable: table,
      canEditSeating: _canEditSeating,
      canOpenReserve: widget.access.can(WeddingPermissions.checkinManage),
    );
    if (outcome == null || !mounted) return;

    final repo = ref.read(opsRepositoryProvider);
    switch (outcome) {
      case SeatOpenReserveOutcome(:final table):
        setState(() => _busy = true);
        try {
          await repo.openReserveTable(
            weddingId: widget.weddingId,
            receptionId: _receptionId,
            tableId: table.id,
          );
          _refreshAll();
          if (mounted) {
            context.showSnackBar('Đã mở bàn dự phòng ${table.name}');
          }
        } on AppFailure catch (f) {
          if (mounted) context.showSnackBar(f.message, isError: true);
        } finally {
          if (mounted) setState(() => _busy = false);
        }
      case SeatEditTableOutcome(:final table):
        await _editTable(plan, table);
      case SeatMergeTableOutcome(:final table):
        await _mergeTable(plan, table);
      case SeatDeleteTableOutcome(:final table):
        await _deleteTable(plan, table);
      case SeatRequestMoveGuestOutcome(:final placeId):
        final found =
            plan.places.where((p) => p.placeId == placeId).firstOrNull;
        if (found != null) {
          final moveOut = await showCheckInAssignSeatSheet(
            context: context,
            plan: plan,
            mode: SeatSheetMode.move,
            subject: found,
            canEditSeating: _canEditSeating,
            canOpenReserve: widget.access.can(WeddingPermissions.checkinManage),
          );
          if (moveOut == null || !mounted) return;
          setState(() => _busy = true);
          try {
            if (moveOut is SeatAssignOutcome) {
              await repo.movePlacesToTable(
                weddingId: widget.weddingId,
                receptionId: _receptionId,
                expectedVersion: plan.version,
                placeIds: [found.placeId],
                tableId: moveOut.table.id,
                seatNumber: moveOut.seatNumber,
              );
              _refreshAll();
              if (mounted) {
                context.showSnackBar(
                  'Đã chuyển ${found.personName} sang ${moveOut.table.name} · G${moveOut.seatNumber}',
                );
              }
            } else if (moveOut is SeatSwapOrBumpOutcome &&
                moveOut.targetGuest.placeId != null) {
              if (moveOut.action == SeatSwapAction.swap) {
                await repo.swapPlaces(
                  weddingId: widget.weddingId,
                  receptionId: _receptionId,
                  expectedVersion: plan.version,
                  firstPlaceId: found.placeId,
                  secondPlaceId: moveOut.targetGuest.placeId!,
                );
              } else {
                await repo.movePlacesToTable(
                  weddingId: widget.weddingId,
                  receptionId: _receptionId,
                  expectedVersion: plan.version,
                  placeIds: [found.placeId],
                  tableId: moveOut.table.id,
                  seatNumber: moveOut.targetGuest.seatNumber,
                  releasePlaceIds: [moveOut.targetGuest.placeId!],
                );
              }
              _refreshAll();
              if (mounted) context.showSnackBar('Đã cập nhật chỗ ngồi!');
            }
          } on AppFailure catch (f) {
            if (mounted) context.showSnackBar(f.message, isError: true);
          } finally {
            if (mounted) setState(() => _busy = false);
          }
        }
      case SeatAssignOutcome():
      case SeatSwapOrBumpOutcome():
        break;
    }
  }

  Future<void> _editTable(OpsSeatingPlan plan, OpsSeatingTable table) async {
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
      setState(() => _hydratedPlanVersion = null);
      _refreshAll();
      if (mounted) context.showSnackBar('Đã cập nhật bàn ${draft.name}.');
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _mergeTable(OpsSeatingPlan plan, OpsSeatingTable table) async {
    final draft = await showMergeTablesSheet(
      context,
      sourceTable: table,
      allTables: plan.tables,
    );
    if (draft == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).mergeTables(
            weddingId: widget.weddingId,
            receptionId: _receptionId,
            expectedVersion: plan.version,
            sourceTableId: table.id,
            targetTableId: draft.targetTable.id,
            arrivedOnly: draft.arrivedOnly,
          );
      setState(() => _hydratedPlanVersion = null);
      _refreshAll();
      if (mounted) {
        context.showSnackBar(
          'Đã gộp ${table.name} sang ${draft.targetTable.name}.',
        );
      }
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteTable(OpsSeatingPlan plan, OpsSeatingTable table) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Xóa bàn ${table.name}?'),
        content: const Text('Bàn trống sẽ bị xóa khỏi sơ đồ chỗ ngồi.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Xóa bàn'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).deleteTable(
            weddingId: widget.weddingId,
            receptionId: _receptionId,
            expectedVersion: plan.version,
            tableId: table.id,
          );
      setState(() {
        _selKind = _StudioSelectionKind.none;
        _selId = null;
        _hydratedPlanVersion = null;
      });
      _refreshAll();
      if (mounted) context.showSnackBar('Đã xóa bàn ${table.name}.');
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmBack(OpsSeatingPlan? plan) async {
    if (!_hasUnsavedLayout) {
      unawaited(Navigator.of(context).maybePop());
      return;
    }
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Lưu thay đổi bố cục?'),
        content: const Text(
          'Bạn đã di chuyển bàn hoặc chỉnh vật thể trên sơ đồ nhưng chưa bấm Lưu bố cục.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('discard'),
            child: const Text('Bỏ thay đổi'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop('save'),
            child: const Text('Lưu & Thoát'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (action == 'discard') {
      unawaited(Navigator.of(context).maybePop());
    } else if (action == 'save' && plan != null) {
      final saved = await _saveLayout(plan);
      if (saved && mounted) unawaited(Navigator.of(context).maybePop());
    }
  }

  Future<void> _openStudioToolsSheet(
    OpsSeatingPlan plan,
    bool isPublished,
  ) async {
    final key = (weddingId: widget.weddingId, receptionId: _receptionId);
    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => UiBottomSheetShell(
        title: 'Công cụ sơ đồ bàn',
        subtitle: 'Sắp xếp, dự trù và công bố sơ đồ cho khách mời.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _StudioSheetActionRow(
              icon: Icons.add_box_outlined,
              title: 'Thêm bàn / Vật thể',
              subtitle:
                  'Thêm bàn tròn, bàn dài 2/4 mặt, cửa vào, lễ tân, sân khấu',
              onTap: () => Navigator.of(ctx).pop('palette'),
            ),
            const SizedBox(height: 8),
            _StudioSheetActionRow(
              icon: Icons.auto_awesome_outlined,
              title: 'Gợi ý xếp bàn',
              subtitle:
                  'Tự động xếp khách chưa có bàn hoặc khởi tạo lại toàn bộ sơ đồ',
              onTap: () => Navigator.of(ctx).pop('suggest'),
            ),
            const SizedBox(height: 8),
            _StudioSheetActionRow(
              icon: Icons.event_seat_outlined,
              title: 'Dự trù bàn DP',
              subtitle:
                  'Cài đặt số lượng và sức chứa bàn dự phòng cho ngày tiệc',
              onTap: () => Navigator.of(ctx).pop('reserve'),
            ),
            const SizedBox(height: 8),
            _StudioSheetActionRow(
              icon: isPublished
                  ? Icons.public_rounded
                  : Icons.visibility_off_outlined,
              title: isPublished ? 'Đang công bố' : 'Đang ẩn',
              subtitle: isPublished
                  ? 'Khách mời đang xem được bàn & ghế · Chạm để thu hồi'
                  : 'Đang ẩn với khách · Chạm để công bố sơ đồ cho khách',
              highlighted: isPublished,
              onTap: () => Navigator.of(ctx).pop('publish'),
            ),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    switch (action) {
      case 'palette':
        await _openPaletteSheet(plan);
      case 'suggest':
        await _openAutoSuggestSheet(plan);
      case 'reserve':
        await _openReservePlannerSheet(plan);
      case 'publish':
        setState(() => _busy = true);
        try {
          await ref.read(opsRepositoryProvider).setSeatingPublished(
                weddingId: widget.weddingId,
                receptionId: _receptionId,
                publish: !isPublished,
              );
          ref.invalidate(opsSeatingPublicationProvider(key));
          _showToast(
            !isPublished
                ? 'Đã công bố sơ đồ cho khách.'
                : 'Đã ẩn sơ đồ với khách.',
          );
        } on AppFailure catch (f) {
          _showToast(f.message, isError: true);
        } finally {
          if (mounted) setState(() => _busy = false);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final key = (weddingId: widget.weddingId, receptionId: _receptionId);
    final planAsync = ref.watch(opsSeatingPlanProvider(key));
    final isPublished =
        ref.watch(opsSeatingPublicationProvider(key)).valueOrNull ?? false;
    final plan = planAsync.valueOrNull;

    if (plan != null) {
      _hydrateLayoutIfNeeded(plan);
    }

    return Scaffold(
      backgroundColor: ui.bg,
      body: Column(
        children: [
          UiStickyHeader(
            kicker:
                '${widget.reception?.name ?? 'SƠ ĐỒ TIỆC'} · ${plan?.tables.length ?? 0} BÀN${isPublished ? ' · ĐÃ CÔNG BỐ' : ''}',
            title: 'Studio Sơ đồ bàn',
            leading: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => _confirmBack(plan),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.chevron_left_rounded,
                  size: 24,
                  color: ui.textSecondary,
                ),
              ),
            ),
            trailing: _canEditSeating && plan != null
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FilledButton.icon(
                        onPressed: (_busy || !_hasUnsavedLayout)
                            ? null
                            : () => _saveLayout(plan),
                        style: FilledButton.styleFrom(
                          backgroundColor: _hasUnsavedLayout
                              ? CheckInHubPalette.emerald600
                              : ui.surfaceSubtle,
                          foregroundColor:
                              _hasUnsavedLayout ? Colors.white : ui.textMuted,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.save_outlined, size: 15),
                        label: Text(
                          _hasUnsavedLayout ? 'Lưu bố cục' : 'Đã lưu',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Tooltip(
                        message: 'Công cụ sơ đồ',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: _busy
                              ? null
                              : () => _openStudioToolsSheet(plan, isPublished),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: ui.surfaceMuted,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: ui.border),
                            ),
                            child: Icon(
                              Icons.tune_rounded,
                              size: 18,
                              color: ui.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : null,
          ),
          Expanded(
            child: plan == null
                ? const UiLoadingSkeleton(cardCount: 2)
                : _buildStudioCanvas(context, plan),
          ),
          if (_mode == _StudioMode.dragSeats && plan != null)
            _buildUnseatedQueueTray(context, plan),
        ],
      ),
    );
  }

  Widget _buildUnseatedQueueTray(BuildContext context, OpsSeatingPlan plan) {
    final ui = context.ui;
    final unseated = plan.places
        .where(
          (p) =>
              !p.isSeated &&
              !p.isDeclined &&
              !p.placeId.startsWith('arrival_'),
        )
        .toList();

    return DragTarget<_SeatDragPayload>(
      onWillAcceptWithDetails: (details) =>
          details.data.isSeated && !details.data.checkedIn,
      onAcceptWithDetails: (details) =>
          _handleUnassignDrop(plan, details.data),
      builder: (context, candidateData, rejectedData) {
        final hoveringUnseat = candidateData.isNotEmpty;
        return Container(
          decoration: BoxDecoration(
            color: hoveringUnseat ? ui.amberBg : ui.surface,
            border: Border(
              top: BorderSide(
                color: hoveringUnseat ? ui.amberBorder : ui.divider,
                width: hoveringUnseat ? 2 : 1,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        hoveringUnseat
                            ? Icons.person_remove_outlined
                            : Icons.people_outline_rounded,
                        size: 14,
                        color: hoveringUnseat ? ui.amberText : ui.textMuted,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          hoveringUnseat
                              ? 'Thả vào đây để gỡ ${candidateData.first!.name} khỏi bàn'
                              : _pickedSeat != null
                                  ? 'Đang chọn: ${_pickedSeat!.name} · Chạm ghế đích để chuyển/đổi chỗ'
                                  : 'Khách chưa có bàn (${unseated.length}) · Kéo lên ghế trống để xếp',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: hoveringUnseat
                                ? ui.amberText
                                : _pickedSeat != null
                                    ? ui.blueText
                                    : ui.textSecondary,
                          ),
                        ),
                      ),
                      if (_pickedSeat != null) ...[
                        if (_pickedSeat!.isSeated && !_pickedSeat!.checkedIn)
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => _handleUnassignDrop(plan, _pickedSeat!),
                            style: TextButton.styleFrom(
                              foregroundColor: ui.redText,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Gỡ ghế',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        TextButton(
                          onPressed: () => setState(() => _pickedSeat = null),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Bỏ chọn',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                      if (unseated.isNotEmpty)
                        Tooltip(
                          message: _trayExpanded
                              ? 'Thu gọn danh sách'
                              : 'Mở danh sách',
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => setState(
                              () => _trayExpanded = !_trayExpanded,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(2),
                              child: Icon(
                                _trayExpanded
                                    ? Icons.keyboard_arrow_down_rounded
                                    : Icons.keyboard_arrow_up_rounded,
                                size: 20,
                                color: ui.textMuted,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (unseated.isNotEmpty && _trayExpanded) ...[
                    const SizedBox(height: 7),
                    SizedBox(
                      height: 36,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: unseated.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 6),
                        itemBuilder: (context, index) {
                          final item = unseated[index];
                          final payload = _SeatDragPayload(
                            placeId: item.placeId,
                            name: item.personName,
                            isSeated: false,
                            checkedIn: item.isCheckedIn,
                          );
                          final isPicked =
                              _pickedSeat?.placeId == item.placeId;
                          final chip = GestureDetector(
                            onTap: () => setState(() {
                              _pickedSeat = isPicked ? null : payload;
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: isPicked ? ui.ctaBg : ui.surfaceMuted,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: isPicked ? ui.ctaBg : ui.border,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.drag_indicator_rounded,
                                    size: 13,
                                    color: isPicked ? ui.ctaFg : ui.textMuted,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    item.personName,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color:
                                          isPicked ? ui.ctaFg : ui.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );

                          return Draggable<_SeatDragPayload>(
                            data: payload,
                            onDragStarted: () => setState(() {
                              _isDraggingItem = true;
                              _pickedSeat = null;
                            }),
                            onDragEnd: (_) =>
                                setState(() => _isDraggingItem = false),
                            onDraggableCanceled: (_, _) =>
                                setState(() => _isDraggingItem = false),
                            feedback: _DragSeatFeedbackPill(payload: payload),
                            childWhenDragging: Opacity(opacity: 0.35, child: chip),
                            child: chip,
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStudioCanvas(BuildContext context, OpsSeatingPlan plan) {
    final ui = context.ui;
    final world = _computeWorldBounds();
    final tableById = {for (final t in plan.tables) t.id: t};
    final isLayoutDrag = _mode == _StudioMode.dragLayout;
    final isSeatDrag = _mode == _StudioMode.dragSeats;

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = Size(constraints.maxWidth, constraints.maxHeight);
        if (_lastViewportSize == null ||
            (_lastViewportSize!.width - viewport.width).abs() > 2 ||
            (_lastViewportSize!.height - viewport.height).abs() > 2) {
          _lastViewportSize = viewport;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _fitToViewport(viewport);
          });
        }

        return Stack(
          children: [
            InteractiveViewer(
              transformationController: _transform,
              constrained: false,
              panEnabled: !_isDraggingItem,
              scaleEnabled: !_isDraggingItem,
              boundaryMargin: const EdgeInsets.all(360),
              minScale: 0.2,
              maxScale: 2.2,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () {
                  if (_selKind != _StudioSelectionKind.none ||
                      _pickedSeat != null) {
                    setState(() {
                      _selKind = _StudioSelectionKind.none;
                      _selId = null;
                      _pickedSeat = null;
                    });
                  }
                },
                child: SizedBox(
                  width: world.width,
                  height: world.height,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      if (isLayoutDrag || isSeatDrag)
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _DotGridPainter(
                              color: ui.border.withValues(alpha: 0.6),
                            ),
                          ),
                        ),

                      // 1. Stage
                      Positioned(
                        left: _stage.x - world.minX,
                        top: _stage.y - world.minY,
                        width: _stage.width ?? 250,
                        height: _stage.height ?? 108,
                        child: _DraggableStudioItem(
                          editMode: isLayoutDrag,
                          selected: _selKind == _StudioSelectionKind.stage,
                          getScale: () => _transform.value
                              .getMaxScaleOnAxis()
                              .clamp(0.2, 2.5),
                          onSelect: () {
                            if (isLayoutDrag) {
                              setState(() {
                                _selKind = _StudioSelectionKind.stage;
                                _selId = 'stage';
                              });
                            }
                          },
                          onDragStart: () =>
                              setState(() => _isDraggingItem = true),
                          onDragDelta: (dx, dy) {
                            setState(() {
                              _stage = _stage.copyWith(
                                x: _stage.x + dx,
                                y: _stage.y + dy,
                              );
                              _hasUnsavedLayout = true;
                            });
                          },
                          onDragEnd: () {
                            setState(() {
                              _isDraggingItem = false;
                              _stage = _stage.copyWith(
                                x: _snap(_stage.x),
                                y: _snap(_stage.y),
                              );
                            });
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFF1F2937),
                              borderRadius: BorderRadius.circular(20),
                              border: _selKind == _StudioSelectionKind.stage
                                  ? Border.all(
                                      color: CheckInHubPalette.emerald400,
                                      width: 3,
                                    )
                                  : null,
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              'SÂN KHẤU',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.4,
                              ),
                            ),
                          ),
                        ),
                      ),

                      // 2. Hall objects
                      for (final obj in _objects)
                        Builder(
                          builder: (_) {
                            final def = defaultCanvasObjectSize(obj.type);
                            final w = obj.width ?? def.w;
                            final h = obj.height ?? def.h;
                            final isSelected =
                                _selKind == _StudioSelectionKind.object &&
                                    _selId == obj.id;
                            return Positioned(
                              left: obj.x - world.minX,
                              top: obj.y - world.minY,
                              width: w,
                              height: h,
                              child: _DraggableStudioItem(
                                editMode: isLayoutDrag,
                                selected: isSelected,
                                getScale: () => _transform.value
                                    .getMaxScaleOnAxis()
                                    .clamp(0.2, 2.5),
                                onSelect: () {
                                  if (isLayoutDrag) {
                                    setState(() {
                                      _selKind = _StudioSelectionKind.object;
                                      _selId = obj.id;
                                    });
                                  }
                                },
                                onDragStart: () =>
                                    setState(() => _isDraggingItem = true),
                                onDragDelta: (dx, dy) {
                                  setState(() {
                                    _objects = _objects
                                        .map(
                                          (o) => o.id == obj.id
                                              ? o.copyWith(
                                                  x: o.x + dx,
                                                  y: o.y + dy,
                                                )
                                              : o,
                                        )
                                        .toList();
                                    _hasUnsavedLayout = true;
                                  });
                                },
                                onDragEnd: () {
                                  setState(() {
                                    _isDraggingItem = false;
                                    _objects = _objects
                                        .map(
                                          (o) => o.id == obj.id
                                              ? o.copyWith(
                                                  x: _snap(o.x),
                                                  y: _snap(o.y),
                                                )
                                              : o,
                                        )
                                        .toList();
                                  });
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: obj.type == 'aisle'
                                        ? const Color(0xFFFAFAF9)
                                        : const Color(0xFFFFFBEB),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: isSelected
                                          ? CheckInHubPalette.gray900
                                          : const Color(0xFFD6D3D1),
                                      width: isSelected ? 2.5 : 1.5,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  padding: const EdgeInsets.all(6),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        canvasObjectIcon(obj.type),
                                        size: 20,
                                        color: const Color(0xFF57534E),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        canvasObjectLabel(obj.type),
                                        maxLines: 2,
                                        textAlign: TextAlign.center,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF44403C),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),

                      // 3. Tables (+ Interactive Draggable Seats in Kéo ghế mode!)
                      for (final table in plan.tables)
                        Builder(
                          builder: (_) {
                            final pos = _tablePositions[table.id] ??
                                _defaultPosForTable(plan, table);
                            final isSelected =
                                _selKind == _StudioSelectionKind.table &&
                                    _selId == table.id;
                            return Positioned(
                              left: pos.x - world.minX,
                              top: pos.y - world.minY,
                              width: _kTableCellSize,
                              height: _kTableCellSize,
                              child: isSeatDrag
                                  ? _InteractiveSeatTableNode(
                                      table: table,
                                      shape: pos.shape,
                                      pickedSeat: _pickedSeat,
                                      onInspectTable: () =>
                                          _inspectTableInStudio(plan, table),
                                      onDragStart: () => setState(
                                        () => _isDraggingItem = true,
                                      ),
                                      onDragEnd: () => setState(
                                        () => _isDraggingItem = false,
                                      ),
                                      onTapSeat: (seatNum, occupant) {
                                        if (_pickedSeat != null) {
                                          _handleSeatDrop(
                                            plan: plan,
                                            payload: _pickedSeat!,
                                            targetTable: table,
                                            seatNumber: seatNum,
                                            occupant: occupant,
                                          );
                                        } else if (occupant != null &&
                                            !occupant.isWalkIn &&
                                            occupant.placeId != null) {
                                          setState(() {
                                            _pickedSeat = _SeatDragPayload(
                                              placeId: occupant.placeId!,
                                              name: occupant.name,
                                              isSeated: true,
                                              checkedIn: occupant.checkedIn,
                                              sourceTableId: table.id,
                                              sourceTableName: table.name,
                                              sourceSeatNumber: seatNum,
                                            );
                                          });
                                        }
                                      },
                                      onAcceptSeatDrop:
                                          (payload, seatNum, occupant) =>
                                              _handleSeatDrop(
                                        plan: plan,
                                        payload: payload,
                                        targetTable: table,
                                        seatNumber: seatNum,
                                        occupant: occupant,
                                      ),
                                    )
                                  : _DraggableStudioItem(
                                      editMode: isLayoutDrag,
                                      selected: isSelected,
                                      getScale: () => _transform.value
                                          .getMaxScaleOnAxis()
                                          .clamp(0.2, 2.5),
                                      onSelect: () {
                                        if (isLayoutDrag) {
                                          setState(() {
                                            _selKind =
                                                _StudioSelectionKind.table;
                                            _selId = table.id;
                                          });
                                        } else {
                                          _inspectTableInStudio(plan, table);
                                        }
                                      },
                                      onDragStart: () => setState(
                                        () => _isDraggingItem = true,
                                      ),
                                      onDragDelta: (dx, dy) {
                                        setState(() {
                                          final cur =
                                              _tablePositions[table.id] ?? pos;
                                          _tablePositions[table.id] = (
                                            x: cur.x + dx,
                                            y: cur.y + dy,
                                            shape: cur.shape,
                                          );
                                          _hasUnsavedLayout = true;
                                        });
                                      },
                                      onDragEnd: () {
                                        setState(() {
                                          _isDraggingItem = false;
                                          final cur =
                                              _tablePositions[table.id] ?? pos;
                                          _tablePositions[table.id] = (
                                            x: _snap(cur.x),
                                            y: _snap(cur.y),
                                            shape: cur.shape,
                                          );
                                        });
                                      },
                                      child: CustomPaint(
                                        painter: _SingleStudioTablePainter(
                                          table: table,
                                          shape: pos.shape,
                                          selected: isSelected,
                                        ),
                                      ),
                                    ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),

            // Floating Top Mode Pill + Quick Add (maximizes floor map canvas area)
            if (_canEditSeating)
              Positioned(
                top: 10,
                left: 12,
                right: 12,
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: ui.surface.withValues(alpha: 0.96),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: ui.border),
                          boxShadow: [
                            BoxShadow(
                              color: ui.cardShadow,
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: UiSegmentedControl<_StudioMode>(
                          selected: _mode,
                          items: const [
                            (value: _StudioMode.dragSeats, label: 'Kéo ghế'),
                            (value: _StudioMode.dragLayout, label: 'Kéo bàn'),
                            (value: _StudioMode.view, label: 'Xem'),
                          ],
                          onChanged: (v) => setState(() {
                            _mode = v;
                            _pickedSeat = null;
                            if (v != _StudioMode.dragLayout) {
                              _selKind = _StudioSelectionKind.none;
                              _selId = null;
                            }
                          }),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: 'Thêm bàn / Vật thể',
                      child: Material(
                        color: ui.ctaBg,
                        elevation: 2,
                        shadowColor: ui.cardShadow,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: _busy ? null : () => _openPaletteSheet(plan),
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: Icon(
                              Icons.add_rounded,
                              size: 22,
                              color: ui.ctaFg,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Floating zoom controls
            Positioned(
              right: 12,
              bottom: (isLayoutDrag && _selKind != _StudioSelectionKind.none)
                  ? 144
                  : 14,
              child: Container(
                decoration: BoxDecoration(
                  color: ui.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: ui.border),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _StudioZoomBtn(
                      icon: Icons.add_rounded,
                      tooltip: 'Phóng to',
                      onTap: () => _zoomBy(1.25, viewport),
                    ),
                    Divider(height: 1, color: ui.divider),
                    _StudioZoomBtn(
                      icon: Icons.remove_rounded,
                      tooltip: 'Thu nhỏ',
                      onTap: () => _zoomBy(0.8, viewport),
                    ),
                    Divider(height: 1, color: ui.divider),
                    _StudioZoomBtn(
                      icon: Icons.fit_screen_rounded,
                      tooltip: 'Vừa màn hình',
                      onTap: () => _fitToViewport(viewport),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom selection inspector bar (in Kéo bàn mode)
            if (isLayoutDrag && _selKind != _StudioSelectionKind.none)
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: SafeArea(
                  top: false,
                  child: _buildSelectionBar(plan, tableById),
                ),
              ),

            if (_busy)
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: LinearProgressIndicator(minHeight: 2.5),
              ),
          ],
        );
      },
    );
  }

  Widget _buildSelectionBar(
    OpsSeatingPlan plan,
    Map<String, OpsSeatingTable> tableById,
  ) {
    final ui = context.ui;
    if (_selKind == _StudioSelectionKind.table && _selId != null) {
      final table = tableById[_selId!];
      if (table == null) return const SizedBox.shrink();
      final pos = _tablePositions[table.id] ?? _defaultPosForTable(plan, table);
      return UiSectionCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${table.name} · ${table.assignedCount}/${table.capacity} ghế',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: ui.textPrimary,
                      fontFeatures: AppUiTokens.tabularNums,
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => _inspectTableInStudio(plan, table),
                  child: Text(
                    'Xem khách',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: ui.blueText,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            UiSegmentedControl<String>(
              selected: pos.shape,
              items: const [
                (value: 'round', label: 'Bàn tròn'),
                (value: 'twoSided', label: 'Dài 2 mặt'),
                (value: 'fourSided', label: 'Dài 4 mặt'),
              ],
              onChanged: (shape) => setState(() {
                _tablePositions[table.id] = (x: pos.x, y: pos.y, shape: shape);
                _hasUnsavedLayout = true;
              }),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : () => _editTable(plan, table),
                    icon: const Icon(Icons.edit_outlined, size: 14),
                    label: const Text('Sửa bàn', style: TextStyle(fontSize: 12)),
                  ),
                ),
                if (table.assignedCount > 0 && plan.tables.length > 1) ...[
                  const SizedBox(width: 6),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : () => _mergeTable(plan, table),
                      icon: const Icon(Icons.merge_type_rounded, size: 14),
                      label:
                          const Text('Gộp bàn', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                ],
                if (table.assignedCount == 0) ...[
                  const SizedBox(width: 6),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : () => _deleteTable(plan, table),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ui.redText,
                        side: BorderSide(color: ui.redBorder),
                      ),
                      icon: const Icon(Icons.delete_outline_rounded, size: 14),
                      label: const Text('Xóa', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      );
    }

    if (_selKind == _StudioSelectionKind.stage) {
      return UiSectionCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Sân khấu (${(_stage.width ?? 250).round()} × ${(_stage.height ?? 108).round()})',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: ui.textPrimary,
                fontFeatures: AppUiTokens.tabularNums,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final preset in const [
                  ('Nhỏ', 200.0, 88.0),
                  ('Vừa', 250.0, 108.0),
                  ('Lớn', 340.0, 128.0),
                ]) ...[
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: OutlinedButton(
                        onPressed: () => setState(() {
                          _stage = _stage.copyWith(
                            width: preset.$2,
                            height: preset.$3,
                          );
                          _hasUnsavedLayout = true;
                        }),
                        child: Text(
                          preset.$1,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  ),
                ],
                OutlinedButton(
                  onPressed: () {
                    final b = _computeContentBounds();
                    setState(() {
                      _stage = _stage.copyWith(
                        x: _snap(
                          (b.minX + b.maxX) / 2 - (_stage.width ?? 250) / 2,
                        ),
                      );
                      _hasUnsavedLayout = true;
                    });
                  },
                  child: const Text('Căn giữa', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (_selKind == _StudioSelectionKind.object && _selId != null) {
      final obj = _objects.where((o) => o.id == _selId).firstOrNull;
      if (obj == null) return const SizedBox.shrink();
      final def = defaultCanvasObjectSize(obj.type);
      return UiSectionCard(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(canvasObjectIcon(obj.type), size: 18, color: ui.textPrimary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                canvasObjectLabel(obj.type),
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: ui.textPrimary,
                ),
              ),
            ),
            OutlinedButton(
              onPressed: () {
                final curW = obj.width ?? def.w;
                final nextScale = curW > def.w * 1.15 ? 1.0 : 1.3;
                setState(() {
                  _objects = _objects
                      .map(
                        (o) => o.id == obj.id
                            ? o.copyWith(
                                width: def.w * nextScale,
                                height: def.h * nextScale,
                              )
                            : o,
                      )
                      .toList();
                  _hasUnsavedLayout = true;
                });
              },
              child: const Text('Đổi cỡ', style: TextStyle(fontSize: 12)),
            ),
            const SizedBox(width: 6),
            OutlinedButton.icon(
              onPressed: () => setState(() {
                _objects = _objects.where((o) => o.id != obj.id).toList();
                _selKind = _StudioSelectionKind.none;
                _selId = null;
                _hasUnsavedLayout = true;
              }),
              style: OutlinedButton.styleFrom(
                foregroundColor: ui.redText,
                side: BorderSide(color: ui.redBorder),
              ),
              icon: const Icon(Icons.delete_outline_rounded, size: 14),
              label: const Text('Xóa', style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

/// Interactive Table Node for `Kéo ghế` mode: renders the center table body +
/// real Draggable & DragTarget seat circles around the table!
class _InteractiveSeatTableNode extends StatelessWidget {
  const _InteractiveSeatTableNode({
    required this.table,
    required this.shape,
    required this.pickedSeat,
    required this.onInspectTable,
    required this.onDragStart,
    required this.onDragEnd,
    required this.onTapSeat,
    required this.onAcceptSeatDrop,
  });

  final OpsSeatingTable table;
  final String shape;
  final _SeatDragPayload? pickedSeat;
  final VoidCallback onInspectTable;
  final VoidCallback onDragStart;
  final VoidCallback onDragEnd;
  final void Function(int seatNumber, OpsSeatedGuest? occupant) onTapSeat;
  final void Function(
    _SeatDragPayload payload,
    int seatNumber,
    OpsSeatedGuest? occupant,
  ) onAcceptSeatDrop;

  @override
  Widget build(BuildContext context) {
    final isRect = shape == 'twoSided' || shape == 'fourSided';
    final isClosedReserve = table.isReserve && !table.isOpen;
    final guestBySeat = {for (final g in table.guests) g.seatNumber: g};
    final dots = seatPositionsForShape(shape, table.capacity);

    const cx = _kTableCellSize / 2;
    const cy = _kTableCellSize / 2;
    const seatDim = 30.0;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Center table body (tap to inspect table)
        Positioned.fill(
          child: GestureDetector(
            onTap: onInspectTable,
            child: CustomPaint(
              painter: _SingleStudioTablePainter(
                table: table,
                shape: shape,
                selected: false,
                drawSeatDots: false,
              ),
            ),
          ),
        ),
        // Interactive Draggable + DragTarget seat badges around the table
        for (final dot in dots)
          Builder(
            builder: (_) {
              final occ = guestBySeat[dot.seatNumber];
              final sx = cx + dot.x * (isRect ? 1.12 : 1.18) - seatDim / 2;
              final sy = cy + dot.y * 1.18 - seatDim / 2;
              final canDrag = !isClosedReserve &&
                  occ != null &&
                  !occ.isWalkIn &&
                  occ.placeId != null;
              final isPicked = occ?.placeId != null &&
                  pickedSeat?.placeId == occ!.placeId;

              return Positioned(
                left: sx,
                top: sy,
                width: seatDim,
                height: seatDim,
                child: DragTarget<_SeatDragPayload>(
                  onWillAcceptWithDetails: (details) =>
                      !isClosedReserve &&
                      details.data.placeId != occ?.placeId,
                  onAcceptWithDetails: (details) =>
                      onAcceptSeatDrop(details.data, dot.seatNumber, occ),
                  builder: (context, candidateData, rejectedData) {
                    final hovering = candidateData.isNotEmpty;
                    final bg = hovering
                        ? (occ == null
                            ? CheckInHubPalette.emerald500
                            : const Color(0xFF2563EB))
                        : isPicked
                            ? const Color(0xFF2563EB)
                            : occ == null
                                ? Colors.white
                                : occ.checkedIn
                                    ? CheckInHubPalette.emerald500
                                    : const Color(0xFF334155);
                    final border = hovering
                        ? Colors.white
                        : isPicked
                            ? const Color(0xFF93C5FD)
                            : occ == null
                                ? const Color(0xFFCBD5E1)
                                : Colors.white;
                    final label = occ == null
                        ? '${dot.seatNumber}'
                        : _seatInitials(occ.name, dot.seatNumber);
                    final labelColor =
                        (hovering || isPicked || occ != null)
                            ? Colors.white
                            : const Color(0xFF64748B);

                    final seatWidget = Tooltip(
                      message: occ == null
                          ? '${table.name} · Ghế G${dot.seatNumber} (Trống)'
                          : '${occ.name} (${table.name} · G${dot.seatNumber})',
                      child: GestureDetector(
                        key: Key('studio-seat-${table.id}-${dot.seatNumber}'),
                        onTap: isClosedReserve
                            ? null
                            : () => onTapSeat(dot.seatNumber, occ),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          width: seatDim,
                          height: seatDim,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: bg,
                            border: Border.all(
                              color: border,
                              width: hovering || isPicked ? 2.6 : 1.6,
                            ),
                            boxShadow: [
                              if (hovering || isPicked || occ != null)
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: hovering ? 0.25 : 0.12,
                                  ),
                                  blurRadius: hovering ? 8 : 3,
                                ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            label,
                            style: TextStyle(
                              fontSize: occ == null ? 10 : 9.5,
                              fontWeight: FontWeight.w700,
                              color: labelColor,
                              fontFeatures: AppUiTokens.tabularNums,
                            ),
                          ),
                        ),
                      ),
                    );

                    if (!canDrag) return seatWidget;

                    final payload = _SeatDragPayload(
                      placeId: occ.placeId!,
                      name: occ.name,
                      isSeated: true,
                      checkedIn: occ.checkedIn,
                      sourceTableId: table.id,
                      sourceTableName: table.name,
                      sourceSeatNumber: dot.seatNumber,
                    );

                    return Draggable<_SeatDragPayload>(
                      data: payload,
                      onDragStarted: onDragStart,
                      onDragEnd: (_) => onDragEnd(),
                      onDraggableCanceled: (_, _) => onDragEnd(),
                      feedback: _DragSeatFeedbackPill(payload: payload),
                      childWhenDragging: Opacity(
                        opacity: 0.3,
                        child: seatWidget,
                      ),
                      child: seatWidget,
                    );
                  },
                ),
              );
            },
          ),
      ],
    );
  }
}

class _DragSeatFeedbackPill extends StatelessWidget {
  const _DragSeatFeedbackPill({required this.payload});

  final _SeatDragPayload payload;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF111827),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: CheckInHubPalette.emerald400, width: 1.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x44000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              payload.checkedIn
                  ? Icons.check_circle_rounded
                  : Icons.event_seat_rounded,
              size: 14,
              color: CheckInHubPalette.emerald400,
            ),
            const SizedBox(width: 6),
            Text(
              payload.sourceTableName != null &&
                      payload.sourceSeatNumber != null
                  ? '${payload.name} · ${payload.sourceTableName} G${payload.sourceSeatNumber}'
                  : payload.name,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DraggableStudioItem extends StatelessWidget {
  const _DraggableStudioItem({
    required this.editMode,
    required this.selected,
    required this.getScale,
    required this.onSelect,
    required this.onDragStart,
    required this.onDragDelta,
    required this.onDragEnd,
    required this.child,
  });

  final bool editMode;
  final bool selected;
  final double Function() getScale;
  final VoidCallback onSelect;
  final VoidCallback onDragStart;
  final void Function(double dx, double dy) onDragDelta;
  final VoidCallback onDragEnd;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!editMode) {
      return GestureDetector(onTap: onSelect, child: child);
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onSelect,
      onPanStart: (_) {
        onSelect();
        onDragStart();
      },
      onPanUpdate: (details) {
        final scale = getScale();
        onDragDelta(details.delta.dx / scale, details.delta.dy / scale);
      },
      onPanEnd: (_) => onDragEnd(),
      onPanCancel: onDragEnd,
      child: child,
    );
  }
}

class _SingleStudioTablePainter extends CustomPainter {
  const _SingleStudioTablePainter({
    required this.table,
    required this.shape,
    required this.selected,
    this.drawSeatDots = true,
  });

  final OpsSeatingTable table;
  final String shape;
  final bool selected;
  final bool drawSeatDots;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final isRect = shape == 'twoSided' || shape == 'fourSided';
    final isClosedReserve = table.isReserve && !table.isOpen;
    final guestBySeat = {for (final g in table.guests) g.seatNumber: g};

    if (selected) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(4, 4, size.width - 8, size.height - 8),
          const Radius.circular(24),
        ),
        Paint()..color = CheckInHubPalette.emerald500.withValues(alpha: 0.14),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(4, 4, size.width - 8, size.height - 8),
          const Radius.circular(24),
        ),
        Paint()
          ..color = CheckInHubPalette.emerald600
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }

    if (drawSeatDots) {
      final dots = seatPositionsForShape(shape, table.capacity);
      for (final dot in dots) {
        final occ = guestBySeat[dot.seatNumber];
        final dx = cx + dot.x * (isRect ? 1.06 : 1.12);
        final dy = cy + dot.y * 1.12;
        final dotColor = occ == null
            ? const Color(0xFFE5E7EB)
            : occ.checkedIn
                ? CheckInHubPalette.emerald500
                : CheckInHubPalette.gray500;
        canvas.drawCircle(
          Offset(dx, dy),
          occ != null ? 8.0 : 6.5,
          Paint()..color = dotColor,
        );
      }
    }

    final fillColor = isClosedReserve
        ? const Color(0xFFF9FAFB)
        : table.isReserve
            ? AppColors.reserveSoft
            : table.freeSeats == 0
                ? const Color(0xFF18181B)
                : table.side == 'BRIDE'
                    ? AppColors.brideSoft
                    : table.side == 'GROOM'
                        ? AppColors.groomSoft
                        : Colors.white;
    final strokeColor = isClosedReserve
        ? const Color(0xFFD1D5DB)
        : table.isReserve
            ? AppColors.reserveBorder
            : table.freeSeats == 0
                ? const Color(0xFF18181B)
                : table.side == 'BRIDE'
                    ? AppColors.brideBorder
                    : table.side == 'GROOM'
                        ? AppColors.groomBorder
                        : const Color(0xFFD1D5DB);
    final titleColor = isClosedReserve
        ? const Color(0xFF6B7280)
        : table.isReserve
            ? const Color(0xFF5B21B6)
            : table.freeSeats == 0
                ? Colors.white
                : const Color(0xFF111827);
    final subColor = isClosedReserve
        ? const Color(0xFF9CA3AF)
        : table.freeSeats == 0 && !table.isReserve
            ? const Color(0xFFD1D5DB)
            : CheckInHubPalette.emerald700;

    if (isRect) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: size.width * 0.66,
          height: size.height * 0.44,
        ),
        const Radius.circular(16),
      );
      canvas.drawRRect(rect, Paint()..color = fillColor);
      canvas.drawRRect(
        rect,
        Paint()
          ..color = strokeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    } else {
      canvas.drawCircle(
        Offset(cx, cy),
        size.width * 0.27,
        Paint()..color = fillColor,
      );
      canvas.drawCircle(
        Offset(cx, cy),
        size.width * 0.27,
        Paint()
          ..color = strokeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }

    _paintCentered(
      canvas,
      table.name,
      Offset(cx, cy - 10),
      color: titleColor,
      fontSize: 15,
      fontWeight: FontWeight.w700,
    );
    _paintCentered(
      canvas,
      isClosedReserve
          ? 'DP · Đóng'
          : '${table.assignedCount}/${table.capacity} (${table.arrivedCount} đến)',
      Offset(cx, cy + 12),
      color: subColor,
      fontSize: 11,
      fontWeight: FontWeight.w600,
    );
  }

  void _paintCentered(
    Canvas canvas,
    String text,
    Offset center, {
    required Color color,
    required double fontSize,
    required FontWeight fontWeight,
  }) {
    final p = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: fontWeight,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    p.paint(canvas, Offset(center.dx - p.width / 2, center.dy - p.height / 2));
  }

  @override
  bool shouldRepaint(covariant _SingleStudioTablePainter oldDelegate) =>
      oldDelegate.table != table ||
      oldDelegate.shape != shape ||
      oldDelegate.selected != selected ||
      oldDelegate.drawSeatDots != drawSeatDots;
}

class _DotGridPainter extends CustomPainter {
  const _DotGridPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const step = 36.0;
    for (double x = 18; x < size.width; x += step) {
      for (double y = 18; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 1.2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _StudioSheetActionRow extends StatelessWidget {
  const _StudioSheetActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Material(
      color: highlighted ? ui.emeraldBg : ui.surfaceMuted,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: highlighted ? ui.emeraldBorder : ui.border,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: highlighted ? ui.emeraldSolid : ui.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: highlighted ? null : Border.all(color: ui.border),
                ),
                child: Icon(
                  icon,
                  size: 19,
                  color: highlighted ? Colors.white : ui.textPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: highlighted ? ui.emeraldText : ui.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: highlighted ? ui.emeraldText : ui.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: highlighted ? ui.emeraldText : ui.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaletteTile extends StatelessWidget {
  const _PaletteTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
        decoration: BoxDecoration(
          color: ui.surfaceMuted,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: ui.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: ui.textPrimary),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: ui.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StudioZoomBtn extends StatelessWidget {
  const _StudioZoomBtn({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: 34,
          child: Icon(icon, size: 18, color: ui.textPrimary),
        ),
      ),
    );
  }
}
