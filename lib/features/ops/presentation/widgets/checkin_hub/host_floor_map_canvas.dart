import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../shared/ui/app_ui_tokens.dart';
import '../../../../guest/domain/entities/guest_models.dart';
import '../../../domain/ops_models.dart';
import 'checkin_hub_palette.dart';

String _hostObjectLabel(String type) => switch (type) {
      'entrance' => 'Cửa vào',
      'giftTable' => 'Bàn lễ tân',
      'danceFloor' => 'Sàn nhảy',
      'aisle' => 'Lối đi',
      'stage' => 'Sân khấu',
      _ => 'Vật thể',
    };

final class _HostPositionedTable {
  const _HostPositionedTable({
    required this.table,
    required this.cx,
    required this.cy,
    required this.size,
  });

  final OpsSeatingTable table;
  final double cx;
  final double cy;
  final double size;
}

final class _HostFloorScene {
  const _HostFloorScene({
    required this.tables,
    required this.stage,
    required this.zones,
    required this.aisle,
    required this.reserveZone,
    required this.objects,
    required this.minX,
    required this.minY,
    required this.width,
    required this.height,
  });

  final List<_HostPositionedTable> tables;
  final GuestMapRect stage;
  final List<GuestMapRect> zones;
  final GuestMapRect? aisle;
  final GuestMapRect? reserveZone;
  final List<OpsCanvasObject> objects;
  final double minX;
  final double minY;
  final double width;
  final double height;
}

_HostFloorScene _computeHostFloorScene(OpsSeatingPlan plan) {
  const double tableSize = 234;
  const double spacing = 270;
  const double topOffset = 202;
  const double brideStartX = 32;
  const double aisleWidth = 128;
  const double padding = 96;

  final mode = plan.receptionMode ?? 'JOINT';
  final single = mode == 'BRIDE' || mode == 'GROOM';
  final brideCols = math.max(1, plan.brideTablesPerRow);
  final groomCols = math.max(1, plan.groomTablesPerRow);
  final looseCols =
      single ? (mode == 'BRIDE' ? brideCols : groomCols) : brideCols;
  final aisleStart = brideCols * spacing + 14;
  final groomStart = aisleStart + aisleWidth + 18;

  final positionedMainAndExplicit = <_HostPositionedTable>[];
  final unpositionedReserves = <OpsSeatingTable>[];
  final looseTables = plan.tables
      .where(
        (t) =>
            !t.isReserve &&
            (t.side == null || t.row == null || t.column == null),
      )
      .toList();
  final lastRow = plan.tables.fold<int>(
    0,
    (prev, t) => math.max(prev, t.row ?? 0),
  );

  for (final table in plan.tables) {
    if (table.x != null && table.y != null) {
      positionedMainAndExplicit.add(
        _HostPositionedTable(
          table: table,
          cx: table.x! + tableSize / 2,
          cy: table.y! + tableSize / 2,
          size: tableSize,
        ),
      );
    } else if (table.isReserve) {
      unpositionedReserves.add(table);
    } else if (table.row != null && table.column != null && table.side != null) {
      final r = math.max(1, table.row!) - 1;
      final c = math.max(1, table.column!) - 1;
      final x = (!single && table.side == 'GROOM' ? groomStart : brideStartX) +
          c * spacing;
      final y = topOffset + r * spacing;
      positionedMainAndExplicit.add(
        _HostPositionedTable(
          table: table,
          cx: x + tableSize / 2,
          cy: y + tableSize / 2,
          size: tableSize,
        ),
      );
    } else {
      final idx = math.max(0, looseTables.indexOf(table));
      final r = lastRow + (idx ~/ looseCols);
      final c = idx % looseCols;
      final x = brideStartX + c * spacing;
      final y = topOffset + r * spacing;
      positionedMainAndExplicit.add(
        _HostPositionedTable(
          table: table,
          cx: x + tableSize / 2,
          cy: y + tableSize / 2,
          size: tableSize,
        ),
      );
    }
  }

  final positioned = List<_HostPositionedTable>.from(positionedMainAndExplicit);

  OpsCanvasObject? embeddedStage;
  if (plan.canvasStage == null) {
    for (final obj in plan.canvasObjects) {
      if (obj.type == 'stage') {
        embeddedStage = obj;
        break;
      }
    }
  }
  final renderObjects = embeddedStage != null
      ? plan.canvasObjects.where((o) => o.id != embeddedStage!.id).toList()
      : List<OpsCanvasObject>.from(plan.canvasObjects);
  final hasExplicitAisle = renderObjects.any((o) => o.type == 'aisle');

  final zones = <GuestMapRect>[];
  GuestMapRect? aisle;

  GuestMapRect? boxFor(List<_HostPositionedTable> group, String label) {
    if (group.isEmpty) return null;
    final minX = group.map((t) => t.cx - t.size / 2).reduce(math.min) - 24;
    final maxX = group.map((t) => t.cx + t.size / 2).reduce(math.max) + 24;
    final minY = group.map((t) => t.cy - t.size / 2).reduce(math.min) - 44;
    final maxY = group.map((t) => t.cy + t.size / 2).reduce(math.max) + 24;
    return GuestMapRect(
      x: minX,
      y: minY,
      width: maxX - minX,
      height: maxY - minY,
      label: label,
    );
  }

  if (!single && positioned.isNotEmpty) {
    final brideZone = boxFor(
      positioned.where((t) => t.table.side == 'BRIDE').toList(),
      'BRIDE',
    );
    final groomZone = boxFor(
      positioned.where((t) => t.table.side == 'GROOM').toList(),
      'GROOM',
    );
    final separated = brideZone != null && groomZone != null
        ? groomZone.x > brideZone.x + brideZone.width - 16
        : true;

    if (separated) {
      if (brideZone != null) zones.add(brideZone);
      if (groomZone != null) zones.add(groomZone);
    }

    if (!hasExplicitAisle &&
        brideZone != null &&
        groomZone != null &&
        groomZone.x > brideZone.x + brideZone.width) {
      final gapLeft = brideZone.x + brideZone.width;
      final gapWidth = groomZone.x - gapLeft;
      if (gapWidth >= 32) {
        final w = (gapWidth - 16).clamp(40.0, 84.0);
        final topY = math.min(brideZone.y, groomZone.y);
        final bottomY = math.max(
          brideZone.y + brideZone.height,
          groomZone.y + groomZone.height,
        );
        aisle = GuestMapRect(
          x: gapLeft + (gapWidth - w) / 2,
          y: topY,
          width: w,
          height: math.max(160, bottomY - topY),
          label: 'AISLE',
        );
      }
    }
  }

  // Only place unpositioned reserve tables in a strip below main hall;
  // reserve tables with saved (x, y) already stay at their exact coordinates!
  GuestMapRect? reserveZone;
  if (unpositionedReserves.isNotEmpty) {
    final mainBottom = positioned.isNotEmpty
        ? positioned.map((t) => t.cy + t.size / 2).reduce(math.max) + 64
        : topOffset;
    final baseMinX = positioned.isNotEmpty
        ? positioned.map((t) => t.cx - t.size / 2).reduce(math.min)
        : brideStartX;
    const cols = 3;
    final reservePlaced = <_HostPositionedTable>[];
    for (var i = 0; i < unpositionedReserves.length; i++) {
      final r = i ~/ cols;
      final c = i % cols;
      final rx = baseMinX + c * spacing;
      final ry = mainBottom + 36 + r * spacing;
      final item = _HostPositionedTable(
        table: unpositionedReserves[i],
        cx: rx + tableSize / 2,
        cy: ry + tableSize / 2,
        size: tableSize,
      );
      reservePlaced.add(item);
      positioned.add(item);
    }
    reserveZone = boxFor(reservePlaced, 'RESERVE');
  }

  final lefts = <double>[];
  final rights = <double>[];
  final tops = <double>[];
  final bottoms = <double>[];

  void addBox(double x, double y, double w, double h) {
    lefts.add(x);
    rights.add(x + w);
    tops.add(y);
    bottoms.add(y + h);
  }

  for (final t in positioned) {
    addBox(t.cx - t.size / 2, t.cy - t.size / 2, t.size, t.size);
  }
  for (final z in zones) {
    addBox(z.x, z.y, z.width, z.height);
  }
  if (aisle != null) {
    addBox(aisle.x, aisle.y, aisle.width, aisle.height);
  }
  if (reserveZone != null) {
    addBox(reserveZone.x, reserveZone.y, reserveZone.width, reserveZone.height);
  }
  for (final obj in renderObjects) {
    final dims = guestMapObjectDimensions(obj.type, obj.width, obj.height);
    addBox(obj.x, obj.y, dims.width, dims.height);
  }

  final centerX = lefts.isNotEmpty
      ? (lefts.reduce(math.min) + rights.reduce(math.max)) / 2
      : aisleStart + aisleWidth / 2;
  final stageCenterX = aisle != null ? (aisle.x + aisle.width / 2) : centerX;
  final minContentTop =
      tops.isNotEmpty ? tops.reduce(math.min) : topOffset - 44;
  final stage = plan.canvasStage != null
      ? GuestMapRect(
          x: plan.canvasStage!.x,
          y: plan.canvasStage!.y,
          width: plan.canvasStage!.width ?? 250,
          height: plan.canvasStage!.height ?? 112,
        )
      : embeddedStage != null
          ? GuestMapRect(
              x: embeddedStage.x,
              y: embeddedStage.y,
              width: embeddedStage.width ?? 250,
              height: embeddedStage.height ?? 112,
            )
          : GuestMapRect(
              x: stageCenterX - 125,
              y: math.min(20.0, minContentTop - 112 - 28),
              width: 250,
              height: 112,
            );
  addBox(stage.x, stage.y, stage.width, stage.height);

  final minX = (lefts.isNotEmpty ? lefts.reduce(math.min) : 0.0) - padding;
  final minY = (tops.isNotEmpty ? tops.reduce(math.min) : 0.0) - padding;
  final maxX = (rights.isNotEmpty ? rights.reduce(math.max) : 900.0) + padding;
  final maxY = (bottoms.isNotEmpty ? bottoms.reduce(math.max) : 640.0) + padding;

  return _HostFloorScene(
    tables: positioned,
    stage: stage,
    zones: zones,
    aisle: aisle,
    reserveZone: reserveZone,
    objects: renderObjects,
    minX: minX,
    minY: minY,
    width: math.max(480, maxX - minX),
    height: math.max(380, maxY - minY),
  );
}

/// Interactive, zoomable & tappable Host/Co-host Floor Map Canvas showing live
/// seat occupancy dots (arrived / assigned / empty) around every table.
class HostFloorMapCanvas extends StatefulWidget {
  const HostFloorMapCanvas({
    super.key,
    required this.plan,
    required this.onInspectTable,
  });

  final OpsSeatingPlan plan;
  final ValueChanged<OpsSeatingTable> onInspectTable;

  @override
  State<HostFloorMapCanvas> createState() => _HostFloorMapCanvasState();
}

class _HostFloorMapCanvasState extends State<HostFloorMapCanvas> {
  final TransformationController _transform = TransformationController();
  late _HostFloorScene _scene;
  Size? _lastViewportSize;

  @override
  void initState() {
    super.initState();
    _scene = _computeHostFloorScene(widget.plan);
  }

  @override
  void didUpdateWidget(covariant HostFloorMapCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.plan != widget.plan) {
      _scene = _computeHostFloorScene(widget.plan);
      if (oldWidget.plan.tables.length != widget.plan.tables.length) {
        _lastViewportSize = null;
      }
    }
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _fitToViewport(Size viewport) {
    if (viewport.width <= 0 || viewport.height <= 0) return;
    final scaleX = (viewport.width - 16) / _scene.width;
    final scaleY = (viewport.height - 16) / _scene.height;
    final fitScale = math.min(scaleX, scaleY).clamp(0.24, 1.0);
    final dx = (viewport.width - _scene.width * fitScale) / 2;
    final dy = (viewport.height - _scene.height * fitScale) / 2;
    _transform.value = Matrix4.identity()
      ..translateByDouble(dx, dy, 0.0, 1.0)
      ..scaleByDouble(fitScale, fitScale, 1.0, 1.0);
  }

  void _zoomBy(double factor, Size viewport) {
    final current = _transform.value.clone();
    final curScale = current.getMaxScaleOnAxis();
    final nextScale = (curScale * factor).clamp(0.22, 2.2);
    final actualFactor = nextScale / curScale;
    final cx = viewport.width / 2;
    final cy = viewport.height / 2;
    final focal = Matrix4.identity()
      ..translateByDouble(cx, cy, 0.0, 1.0)
      ..scaleByDouble(actualFactor, actualFactor, 1.0, 1.0)
      ..translateByDouble(-cx, -cy, 0.0, 1.0);
    _transform.value = focal..multiply(current);
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Container(
      decoration: BoxDecoration(
        color: CheckInHubPalette.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CheckInHubPalette.gray200),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 440,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final viewport = Size(
                  constraints.maxWidth,
                  constraints.maxHeight,
                );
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
                      boundaryMargin: const EdgeInsets.all(240),
                      minScale: 0.22,
                      maxScale: 2.2,
                      child: GestureDetector(
                        onTapUp: (details) {
                          final tap = details.localPosition;
                          final worldX = tap.dx + _scene.minX;
                          final worldY = tap.dy + _scene.minY;
                          for (final item in _scene.tables) {
                            final dx = worldX - item.cx;
                            final dy = worldY - item.cy;
                            if (math.sqrt(dx * dx + dy * dy) <= item.size / 2) {
                              widget.onInspectTable(item.table);
                              break;
                            }
                          }
                        },
                        child: SizedBox(
                          width: _scene.width,
                          height: _scene.height,
                          child: CustomPaint(
                            painter: _HostFloorPainter(scene: _scene),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 10,
                      bottom: 10,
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
                            _ZoomIconBtn(
                              icon: Icons.add_rounded,
                              tooltip: 'Phóng to',
                              onTap: () => _zoomBy(1.25, viewport),
                            ),
                            Divider(height: 1, color: ui.divider),
                            _ZoomIconBtn(
                              icon: Icons.remove_rounded,
                              tooltip: 'Thu nhỏ',
                              onTap: () => _zoomBy(0.8, viewport),
                            ),
                            Divider(height: 1, color: ui.divider),
                            _ZoomIconBtn(
                              icon: Icons.fit_screen_rounded,
                              tooltip: 'Vừa màn hình',
                              onTap: () => _fitToViewport(viewport),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: const BoxDecoration(
              color: CheckInHubPalette.gray50,
              border: Border(top: BorderSide(color: CheckInHubPalette.gray200)),
            ),
            child: const Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                _SeatLegendChip(
                  color: CheckInHubPalette.emerald500,
                  label: 'Đã đến',
                ),
                _SeatLegendChip(
                  color: CheckInHubPalette.gray500,
                  label: 'Đã xếp chỗ',
                ),
                _SeatLegendChip(
                  color: CheckInHubPalette.gray200,
                  label: 'Ghế trống',
                ),
                _SeatLegendChip(
                  color: Color(0xFF7C3AED),
                  label: 'Dự phòng',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HostFloorPainter extends CustomPainter {
  const _HostFloorPainter({required this.scene});

  final _HostFloorScene scene;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(-scene.minX, -scene.minY);

    // 1. Bride / Groom zones
    for (final zone in scene.zones) {
      final isBride = zone.label == 'BRIDE';
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(zone.x, zone.y, zone.width, zone.height),
        const Radius.circular(24),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..color = (isBride ? AppColors.brideSoft : AppColors.groomSoft)
              .withValues(alpha: 0.65),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..color = isBride ? AppColors.brideBorder : AppColors.groomBorder
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      _drawText(
        canvas,
        isBride ? 'KHU NHÀ GÁI' : 'KHU NHÀ TRAI',
        Offset(zone.x + 18, zone.y + 14),
        color: isBride ? const Color(0xFF9F1239) : const Color(0xFF075985),
        fontSize: 13,
        fontWeight: FontWeight.w700,
      );
    }

    // 2. Reserve zone
    final rz = scene.reserveZone;
    if (rz != null) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(rz.x, rz.y, rz.width, rz.height),
        const Radius.circular(22),
      );
      canvas.drawRRect(
        rect,
        Paint()..color = AppColors.reserveSoft.withValues(alpha: 0.55),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..color = AppColors.reserveBorder
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      _drawText(
        canvas,
        'KHU BÀN DỰ PHÒNG',
        Offset(rz.x + 18, rz.y + 14),
        color: const Color(0xFF5B21B6),
        fontSize: 13,
        fontWeight: FontWeight.w700,
      );
    }

    // 3. Central aisle
    final aisle = scene.aisle;
    if (aisle != null) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(aisle.x, aisle.y, aisle.width, aisle.height),
        const Radius.circular(18),
      );
      canvas.drawRRect(rect, Paint()..color = const Color(0xFFFAFAF9));
      canvas.drawRRect(
        rect,
        Paint()
          ..color = const Color(0xFFD6D3D1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      _drawCenteredText(
        canvas,
        'LỐI ĐI',
        Offset(aisle.x + aisle.width / 2, aisle.y + 24),
        color: const Color(0xFF78716C),
        fontSize: 11,
        fontWeight: FontWeight.w700,
      );
    }

    // 4. Stage
    final stageRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        scene.stage.x,
        scene.stage.y,
        scene.stage.width,
        scene.stage.height,
      ),
      const Radius.circular(20),
    );
    canvas.drawRRect(stageRect, Paint()..color = const Color(0xFF1F2937));
    _drawCenteredText(
      canvas,
      'SÂN KHẤU',
      Offset(
        scene.stage.x + scene.stage.width / 2,
        scene.stage.y + scene.stage.height / 2,
      ),
      color: Colors.white,
      fontSize: 16,
      fontWeight: FontWeight.w700,
    );

    // 4.5. Saved Canvas Objects (entrance, giftTable, danceFloor, aisle)
    for (final obj in scene.objects) {
      final dims = guestMapObjectDimensions(obj.type, obj.width, obj.height);
      final w = dims.width;
      final h = dims.height;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(obj.x, obj.y, w, h),
        const Radius.circular(14),
      );
      canvas.drawRRect(rect, Paint()..color = const Color(0xFFFFFBEB));
      canvas.drawRRect(
        rect,
        Paint()
          ..color = const Color(0xFFD6D3D1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      _drawCenteredText(
        canvas,
        _hostObjectLabel(obj.type),
        Offset(obj.x + w / 2, obj.y + h / 2),
        color: const Color(0xFF57534E),
        fontSize: 12,
        fontWeight: FontWeight.w600,
      );
    }

    // 5. Tables + live seat dots
    for (final item in scene.tables) {
      final t = item.table;
      final isRect = t.shape == 'twoSided' || t.shape == 'fourSided';
      final isClosedReserve = t.isReserve && !t.isOpen;
      final guestBySeat = {for (final g in t.guests) g.seatNumber: g};

      final dots = seatPositionsForShape(t.shape, t.capacity);
      for (final dot in dots) {
        final occ = guestBySeat[dot.seatNumber];
        final dx = item.cx + dot.x * (isRect ? 1.08 : 1.15);
        final dy = item.cy + dot.y * 1.15;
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

      final fillColor = isClosedReserve
          ? const Color(0xFFF9FAFB)
          : t.isReserve
              ? AppColors.reserveSoft
              : t.freeSeats == 0
                  ? const Color(0xFF18181B)
                  : t.side == 'BRIDE'
                      ? AppColors.brideSoft
                      : t.side == 'GROOM'
                          ? AppColors.groomSoft
                          : Colors.white;
      final strokeColor = isClosedReserve
          ? const Color(0xFFD1D5DB)
          : t.isReserve
              ? AppColors.reserveBorder
              : t.freeSeats == 0
                  ? const Color(0xFF18181B)
                  : t.side == 'BRIDE'
                      ? AppColors.brideBorder
                      : t.side == 'GROOM'
                          ? AppColors.groomBorder
                          : const Color(0xFFD1D5DB);
      final titleColor = isClosedReserve
          ? const Color(0xFF6B7280)
          : t.isReserve
              ? const Color(0xFF5B21B6)
              : t.freeSeats == 0
                  ? Colors.white
                  : const Color(0xFF111827);
      final subColor = isClosedReserve
          ? const Color(0xFF9CA3AF)
          : t.freeSeats == 0 && !t.isReserve
              ? const Color(0xFFD1D5DB)
              : CheckInHubPalette.emerald700;

      if (isRect) {
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(item.cx, item.cy),
            width: item.size * 0.72,
            height: item.size * 0.5,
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
          Offset(item.cx, item.cy),
          item.size * 0.29,
          Paint()..color = fillColor,
        );
        canvas.drawCircle(
          Offset(item.cx, item.cy),
          item.size * 0.29,
          Paint()
            ..color = strokeColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
      }

      _drawCenteredText(
        canvas,
        t.name,
        Offset(item.cx, item.cy - 10),
        color: titleColor,
        fontSize: 15,
        fontWeight: FontWeight.w700,
      );
      _drawCenteredText(
        canvas,
        isClosedReserve
            ? 'DP · Đóng'
            : '${t.assignedCount}/${t.capacity} (${t.arrivedCount} đến)',
        Offset(item.cx, item.cy + 12),
        color: subColor,
        fontSize: 11,
        fontWeight: FontWeight.w600,
      );
    }

    canvas.restore();
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset offset, {
    required Color color,
    required double fontSize,
    required FontWeight fontWeight,
  }) {
    final painter = TextPainter(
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
    painter.paint(canvas, offset);
  }

  void _drawCenteredText(
    Canvas canvas,
    String text,
    Offset center, {
    required Color color,
    required double fontSize,
    required FontWeight fontWeight,
  }) {
    final painter = TextPainter(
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
    painter.paint(
      canvas,
      Offset(center.dx - painter.width / 2, center.dy - painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _HostFloorPainter oldDelegate) =>
      oldDelegate.scene != scene;
}

class _ZoomIconBtn extends StatelessWidget {
  const _ZoomIconBtn({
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
          width: 34,
          height: 32,
          child: Icon(icon, size: 17, color: ui.textPrimary),
        ),
      ),
    );
  }
}

class _SeatLegendChip extends StatelessWidget {
  const _SeatLegendChip({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            color: CheckInHubPalette.gray600,
          ),
        ),
      ],
    );
  }
}
