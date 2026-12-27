import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/guest_models.dart';

class GuestFloorMapCanvas extends StatefulWidget {
  const GuestFloorMapCanvas({
    super.key,
    required this.reception,
  });

  final GuestMapReception reception;

  @override
  State<GuestFloorMapCanvas> createState() => _GuestFloorMapCanvasState();
}

class _GuestFloorMapCanvasState extends State<GuestFloorMapCanvas> {
  final TransformationController _transform = TransformationController();
  late GuestFloorScene _scene;

  @override
  void initState() {
    super.initState();
    _scene = computeGuestFloorScene(widget.reception);
  }

  @override
  void didUpdateWidget(covariant GuestFloorMapCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reception != widget.reception) {
      _scene = computeGuestFloorScene(widget.reception);
    }
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _showSeatSheet(PositionedGuestTable positioned) {
    final table = positioned.table;
    final members = widget.reception.seats
        .where((s) => s.tableId == table.id && s.status != 'UNUSED')
        .toList();

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '★ Bàn của bạn: ${table.name}',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                ),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  height: 220,
                  width: 220,
                  child: CustomPaint(
                    painter: _TableSeatDetailPainter(
                      table: table,
                      primaryColor: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (members.isNotEmpty)
                  ...members.map(
                    (m) => ListTile(
                      dense: true,
                      leading: const Icon(
                        Icons.event_seat_rounded,
                        color: AppColors.primary,
                      ),
                      title: Text(m.personName ?? 'Khách #${m.position}'),
                      trailing: Chip(
                        label: Text(
                          m.seatNumber != null
                              ? 'Ghế #${m.seatNumber}'
                              : table.name,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final myTables = _scene.tables.where((t) => t.table.isMyTable).toList();
    final primary = myTables.isNotEmpty ? myTables.first : null;

    return Column(
      children: [
        if (primary != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: Material(
              color: AppColors.brideSoft,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                onTap: () => _showSeatSheet(primary),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Row(
                    children: [
                      const Icon(Icons.star_rounded, color: AppColors.primary),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Bàn ${primary.table.name}'
                          '${primary.table.mySeatNumbers.isNotEmpty ? ' · Ghế ${primary.table.mySeatNumbers.map((n) => '#$n').join(', ')}' : ''}'
                          '${primary.table.side == 'BRIDE' ? ' · Khu Nhà gái' : primary.table.side == 'GROOM' ? ' · Khu Nhà trai' : ''}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const Text(
                        'Xem ghế',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        Expanded(
          child: InteractiveViewer(
            transformationController: _transform,
            constrained: false,
            boundaryMargin: const EdgeInsets.all(160),
            minScale: 0.25,
            maxScale: 2.2,
            child: GestureDetector(
              onTapUp: (details) {
                final tap = details.localPosition;
                final worldX = tap.dx + _scene.minX;
                final worldY = tap.dy + _scene.minY;
                for (final item in _scene.tables) {
                  if (!item.table.isMyTable) continue;
                  final dx = worldX - item.cx;
                  final dy = worldY - item.cy;
                  final dist = math.sqrt(dx * dx + dy * dy);
                  if (dist <= item.size / 2) {
                    _showSeatSheet(item);
                    break;
                  }
                }
              },
              child: SizedBox(
                width: _scene.width,
                height: _scene.height,
                child: CustomPaint(
                  painter: _GuestFloorPainter(scene: _scene),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GuestFloorPainter extends CustomPainter {
  const _GuestFloorPainter({required this.scene});

  final GuestFloorScene scene;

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
        Offset(zone.x + 20, zone.y + 16),
        color: isBride ? const Color(0xFF9F1239) : const Color(0xFF075985),
        fontSize: 13,
        fontWeight: FontWeight.w700,
      );
    }

    // 2. Central aisle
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

    // 3. Stage
    final stageRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        scene.stage.x,
        scene.stage.y,
        scene.stage.width,
        scene.stage.height,
      ),
      const Radius.circular(20),
    );
    canvas.drawRRect(stageRect, Paint()..color = const Color(0xFF3B2820));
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

    // 4. Tables
    for (final item in scene.tables) {
      final t = item.table;
      final isMine = t.isMyTable;
      final isRect = t.shape == 'twoSided' || t.shape == 'fourSided';

      if (isMine) {
        canvas.drawCircle(
          Offset(item.cx, item.cy),
          item.size * 0.52,
          Paint()..color = AppColors.primary.withValues(alpha: 0.14),
        );
      }

      // Chair dots
      final dots = seatPositionsForShape(t.shape, t.capacity);
      for (final dot in dots) {
        final isMySeat = isMine && t.mySeatNumbers.contains(dot.seatNumber);
        final dx = item.cx + dot.x * (isRect ? 1.08 : 1.18);
        final dy = item.cy + dot.y * 1.18;
        canvas.drawCircle(
          Offset(dx, dy),
          isMySeat ? 10 : 6.5,
          Paint()
            ..color = isMySeat
                ? AppColors.primary
                : isMine
                    ? AppColors.primary.withValues(alpha: 0.25)
                    : const Color(0xFFE7E5E4),
        );
      }

      final fillColor = isMine
          ? AppColors.primary
          : t.isReserve
              ? AppColors.reserveSoft
              : t.side == 'BRIDE'
                  ? AppColors.brideSoft
                  : t.side == 'GROOM'
                      ? AppColors.groomSoft
                      : Colors.white;
      final strokeColor = isMine
          ? Colors.white
          : t.isReserve
              ? AppColors.reserveBorder
              : t.side == 'BRIDE'
                  ? AppColors.brideBorder
                  : t.side == 'GROOM'
                      ? AppColors.groomBorder
                      : const Color(0xFFD6D3D1);
      final textColor = isMine
          ? Colors.white
          : t.isReserve
              ? const Color(0xFF5B21B6)
              : t.side == 'BRIDE'
                  ? const Color(0xFF881337)
                  : t.side == 'GROOM'
                      ? const Color(0xFF0C4A6E)
                      : const Color(0xFF44403C);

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
            ..strokeWidth = isMine ? 3 : 2,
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
            ..strokeWidth = isMine ? 3 : 2,
        );
      }

      _drawCenteredText(
        canvas,
        t.name,
        Offset(
          item.cx,
          isMine && t.mySeatNumbers.isNotEmpty ? item.cy - 8 : item.cy,
        ),
        color: textColor,
        fontSize: 15,
        fontWeight: FontWeight.w700,
      );

      if (isMine && t.mySeatNumbers.isNotEmpty) {
        _drawCenteredText(
          canvas,
          t.mySeatNumbers.map((n) => '#$n').join(', '),
          Offset(item.cx, item.cy + 12),
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        );
      }

      if (isMine) {
        final badge = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(item.cx, item.cy - item.size / 2 - 12),
            width: 112,
            height: 24,
          ),
          const Radius.circular(12),
        );
        canvas.drawRRect(badge, Paint()..color = const Color(0xFF1C1917));
        _drawCenteredText(
          canvas,
          '★ Bàn của bạn',
          Offset(item.cx, item.cy - item.size / 2 - 12),
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        );
      }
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
  bool shouldRepaint(covariant _GuestFloorPainter oldDelegate) =>
      oldDelegate.scene != scene;
}

class _TableSeatDetailPainter extends CustomPainter {
  const _TableSeatDetailPainter({
    required this.table,
    required this.primaryColor,
  });

  final GuestMapTable table;
  final Color primaryColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final scale = size.width / 230;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);

    final isRect = table.shape == 'twoSided' || table.shape == 'fourSided';
    if (isRect) {
      final rect = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-76, -40, 152, 80),
        const Radius.circular(16),
      );
      canvas.drawRRect(rect, Paint()..color = Colors.white);
      canvas.drawRRect(
        rect,
        Paint()
          ..color = primaryColor.withValues(alpha: 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    } else {
      canvas.drawCircle(Offset.zero, 52, Paint()..color = Colors.white);
      canvas.drawCircle(
        Offset.zero,
        52,
        Paint()
          ..color = primaryColor.withValues(alpha: 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }

    final titlePainter = TextPainter(
      text: TextSpan(
        text: table.name,
        style: const TextStyle(
          color: Color(0xFF1C1917),
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    titlePainter.paint(
      canvas,
      Offset(-titlePainter.width / 2, -titlePainter.height / 2),
    );

    final dots = seatPositionsForShape(table.shape, table.capacity);
    for (final dot in dots) {
      final mine = table.mySeatNumbers.contains(dot.seatNumber);
      final pt = Offset(dot.x, dot.y);
      canvas.drawCircle(
        pt,
        mine ? 15 : 12,
        Paint()..color = mine ? primaryColor : const Color(0xFFF5F5F4),
      );
      canvas.drawCircle(
        pt,
        mine ? 15 : 12,
        Paint()
          ..color = mine ? Colors.white : const Color(0xFFD6D3D1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = mine ? 2.5 : 1.5,
      );
      final numPainter = TextPainter(
        text: TextSpan(
          text: '${dot.seatNumber}',
          style: TextStyle(
            color: mine ? Colors.white : const Color(0xFF57534E),
            fontSize: mine ? 11 : 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      numPainter.paint(
        canvas,
        Offset(pt.dx - numPainter.width / 2, pt.dy - numPainter.height / 2),
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TableSeatDetailPainter oldDelegate) =>
      oldDelegate.table != table;
}
