import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/ops_models.dart';

final class PositionedOpsTable {
  const PositionedOpsTable({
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

final class OpsFloorScene {
  const OpsFloorScene({
    required this.tables,
    required this.minX,
    required this.minY,
    required this.width,
    required this.height,
    required this.aisleCenterX,
    required this.hasBothSides,
  });

  final List<PositionedOpsTable> tables;
  final double minX;
  final double minY;
  final double width;
  final double height;
  final double aisleCenterX;
  final bool hasBothSides;
}

OpsFloorScene computeOpsFloorScene(OpsSeatingPlan plan) {
  const double tableSize = 234;
  const double spacing = 270;
  const double topOffset = 180;
  const double brideStartX = 32;
  const double aisleWidth = 128;
  const double padding = 96;

  final brideCols = math.max(1, plan.brideTablesPerRow);
  final groomCols = math.max(1, plan.groomTablesPerRow);
  final hasBride = plan.tables.any((t) => t.side == 'BRIDE');
  final hasGroom = plan.tables.any((t) => t.side == 'GROOM');
  final hasBoth = hasBride && hasGroom;

  final aisleStart = brideCols * spacing + 14;
  final groomStart = aisleStart + aisleWidth + 18;
  final aisleCenter = aisleStart + aisleWidth / 2;

  var looseIdx = 0;
  final lastRow = plan.tables.fold<int>(0, (m, t) => math.max(m, t.row ?? 0));

  final positioned = plan.tables.map((t) {
    double left;
    double top;
    if (t.x != null && t.y != null) {
      left = t.x!;
      top = t.y!;
    } else if (t.row != null && t.column != null) {
      final colIdx = math.max(0, t.column! - 1);
      final rowIdx = math.max(0, t.row! - 1);
      if (t.side == 'GROOM' && hasBoth) {
        left = groomStart + colIdx * spacing;
      } else {
        left = brideStartX + colIdx * spacing;
      }
      top = topOffset + rowIdx * spacing;
    } else {
      final cols = math.max(2, hasBoth ? brideCols + groomCols : brideCols);
      final colIdx = looseIdx % cols;
      final rowIdx = lastRow + (looseIdx ~/ cols);
      looseIdx++;
      left = brideStartX + colIdx * spacing;
      top = topOffset + rowIdx * spacing;
    }

    return PositionedOpsTable(
      table: t,
      cx: left + tableSize / 2,
      cy: top + tableSize / 2,
      size: tableSize,
    );
  }).toList();

  if (positioned.isEmpty) {
    return OpsFloorScene(
      tables: const [],
      minX: 0,
      minY: 0,
      width: 640,
      height: 480,
      aisleCenterX: aisleCenter,
      hasBothSides: hasBoth,
    );
  }

  final minX =
      positioned.map((p) => p.cx - p.size / 2).reduce(math.min) - padding;
  final minY =
      math.min(40.0, positioned.map((p) => p.cy - p.size / 2).reduce(math.min)) -
          padding;
  final maxX =
      positioned.map((p) => p.cx + p.size / 2).reduce(math.max) + padding;
  final maxY =
      positioned.map((p) => p.cy + p.size / 2).reduce(math.max) + padding;

  return OpsFloorScene(
    tables: positioned,
    minX: minX,
    minY: minY,
    width: math.max(600, maxX - minX),
    height: math.max(480, maxY - minY),
    aisleCenterX: aisleCenter,
    hasBothSides: hasBoth,
  );
}

class OpsFloorMapCanvas extends StatefulWidget {
  const OpsFloorMapCanvas({
    super.key,
    required this.plan,
    required this.onTableTap,
  });

  final OpsSeatingPlan plan;
  final ValueChanged<OpsSeatingTable> onTableTap;

  @override
  State<OpsFloorMapCanvas> createState() => _OpsFloorMapCanvasState();
}

class _OpsFloorMapCanvasState extends State<OpsFloorMapCanvas> {
  final _transform = TransformationController();
  late OpsFloorScene _scene;

  @override
  void initState() {
    super.initState();
    _scene = computeOpsFloorScene(widget.plan);
    _transform.value = Matrix4.diagonal3Values(0.48, 0.48, 1.0);
  }

  @override
  void didUpdateWidget(covariant OpsFloorMapCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.plan != widget.plan) {
      _scene = computeOpsFloorScene(widget.plan);
    }
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: Wrap(
            spacing: 10,
            runSpacing: 4,
            children: [
              _LegendDot(color: AppColors.success, label: 'Đủ mâm ≥80%'),
              _LegendDot(color: AppColors.warning, label: 'Đang vào'),
              _LegendDot(color: Colors.grey, label: 'Chưa ai đến'),
              _LegendDot(color: AppColors.reserveBorder, label: 'Dự phòng'),
            ],
          ),
        ),
        Expanded(
          child: Container(
            color: AppColors.surfaceLight,
            child: InteractiveViewer(
              transformationController: _transform,
              constrained: false,
              boundaryMargin: const EdgeInsets.all(140),
              minScale: 0.22,
              maxScale: 1.8,
              child: GestureDetector(
                onTapUp: (details) {
                  final worldX = details.localPosition.dx + _scene.minX;
                  final worldY = details.localPosition.dy + _scene.minY;
                  for (final item in _scene.tables) {
                    final dx = worldX - item.cx;
                    final dy = worldY - item.cy;
                    if (math.sqrt(dx * dx + dy * dy) <= item.size * 0.45) {
                      widget.onTableTap(item.table);
                      break;
                    }
                  }
                },
                child: SizedBox(
                  width: _scene.width,
                  height: _scene.height,
                  child: CustomPaint(
                    painter: _OpsFloorPainter(scene: _scene),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _OpsFloorPainter extends CustomPainter {
  const _OpsFloorPainter({required this.scene});

  final OpsFloorScene scene;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(-scene.minX, -scene.minY);

    // Stage banner
    final stageX = scene.hasBothSides
        ? scene.aisleCenterX - 130
        : (scene.minX + scene.width / 2) - 130;
    final stageRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(stageX, 42, 260, 76),
      const Radius.circular(18),
    );
    canvas.drawRRect(
      stageRect,
      Paint()..color = AppColors.primary.withValues(alpha: 0.12),
    );
    canvas.drawRRect(
      stageRect,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    _paintCenteredText(
      canvas,
      'SÂN KHẤU',
      Offset(stageX + 130, 80),
      const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: AppColors.primary,
      ),
    );

    if (scene.hasBothSides) {
      final aislePaint = Paint()
        ..color = AppColors.brideBorder.withValues(alpha: 0.25)
        ..strokeWidth = 2;
      canvas.drawLine(
        Offset(scene.aisleCenterX, 130),
        Offset(scene.aisleCenterX, scene.minY + scene.height - 60),
        aislePaint,
      );
    }

    for (final item in scene.tables) {
      final t = item.table;
      final Color ringColor = t.isReserve
          ? AppColors.reserveBorder
          : t.isReady
              ? AppColors.success
              : t.arrivedCount > 0
                  ? AppColors.warning
                  : Colors.grey;
      final Color fillColor = t.isReserve
          ? AppColors.reserveSoft
          : t.side == 'BRIDE'
              ? AppColors.brideSoft
              : t.side == 'GROOM'
                  ? AppColors.groomSoft
                  : Colors.white;

      final center = Offset(item.cx, item.cy);
      const radius = 64.0;

      if (t.shape == 'twoSided' || t.shape == 'fourSided') {
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: center, width: 150, height: 84),
          const Radius.circular(16),
        );
        canvas.drawRRect(rect, Paint()..color = fillColor);
        canvas.drawRRect(
          rect,
          Paint()
            ..color = ringColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = t.isReserve ? 3.5 : 3,
        );
      } else {
        canvas.drawCircle(center, radius, Paint()..color = fillColor);
        canvas.drawCircle(
          center,
          radius,
          Paint()
            ..color = ringColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = t.isReserve ? 3.5 : 3,
        );
      }

      // Draw seat dots around circle
      final count = t.capacity.clamp(1, 16);
      final arrivedSeats =
          t.guests.where((g) => g.checkedIn).map((g) => g.seatNumber).toSet();
      final assignedSeats = t.guests.map((g) => g.seatNumber).toSet();
      for (var i = 0; i < count; i++) {
        final seatNo = i + 1;
        final angle = -math.pi / 2 + (i * 2 * math.pi) / count;
        final sx = item.cx + math.cos(angle) * 86;
        final sy = item.cy + math.sin(angle) * 86;
        final dotColor = arrivedSeats.contains(seatNo)
            ? AppColors.success
            : assignedSeats.contains(seatNo)
                ? ringColor.withValues(alpha: 0.45)
                : Colors.black12;
        canvas.drawCircle(Offset(sx, sy), 9, Paint()..color = dotColor);
      }

      _paintCenteredText(
        canvas,
        t.name,
        Offset(item.cx, item.cy - 12),
        const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: Colors.black87,
        ),
      );
      _paintCenteredText(
        canvas,
        '${t.arrivedCount}/${t.assignedCount} đến',
        Offset(item.cx, item.cy + 10),
        TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: ringColor,
        ),
      );
      if (t.isReserve) {
        _paintCenteredText(
          canvas,
          t.isExtraEmergency
              ? 'KHẨN CẤP'
              : t.isOpen
                  ? 'DP · MỞ'
                  : 'DỰ PHÒNG',
          Offset(item.cx, item.cy + 28),
          const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.reserveBorder,
          ),
        );
      }
    }

    canvas.restore();
  }

  void _paintCenteredText(
    Canvas canvas,
    String text,
    Offset center,
    TextStyle style,
  ) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: 130);
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _OpsFloorPainter oldDelegate) =>
      oldDelegate.scene != scene;
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }
}
