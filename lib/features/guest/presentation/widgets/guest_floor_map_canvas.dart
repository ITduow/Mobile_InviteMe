import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/ui/app_ui_tokens.dart';
import '../../domain/entities/guest_models.dart';

String _guestObjectLabel(String type) {
  return switch (type) {
    'entrance' => 'Cửa vào',
    'giftTable' => 'Bàn lễ tân / Quà',
    'danceFloor' => 'Sàn nhảy',
    'aisle' => 'Lối đi',
    'stage' => 'Sân khấu',
    _ => type,
  };
}

class GuestFloorMapCanvas extends StatefulWidget {
  const GuestFloorMapCanvas({
    super.key,
    required this.reception,
    this.onRefresh,
  });

  final GuestMapReception reception;
  final VoidCallback? onRefresh;

  @override
  State<GuestFloorMapCanvas> createState() => _GuestFloorMapCanvasState();
}

class _GuestFloorMapCanvasState extends State<GuestFloorMapCanvas> {
  final TransformationController _transform = TransformationController();
  late GuestFloorScene _scene;
  Size? _lastViewportSize;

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
      _lastViewportSize = null;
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
    final fitScale = math.min(scaleX, scaleY).clamp(0.24, 1.05);
    final dx = (viewport.width - _scene.width * fitScale) / 2;
    final dy = (viewport.height - _scene.height * fitScale) / 2;
    _transform.value = Matrix4.identity()
      ..translateByDouble(dx, dy, 0.0, 1.0)
      ..scaleByDouble(fitScale, fitScale, 1.0, 1.0);
  }

  void _focusTable(PositionedGuestTable item, Size viewport) {
    if (viewport.width <= 0 || viewport.height <= 0) return;
    final desiredScale = viewport.width < 520 ? 0.68 : 0.85;
    final localX = item.cx - _scene.minX;
    final localY = item.cy - _scene.minY;
    final dx = viewport.width / 2 - localX * desiredScale;
    final dy = viewport.height / 2 - localY * desiredScale;
    _transform.value = Matrix4.identity()
      ..translateByDouble(dx, dy, 0.0, 1.0)
      ..scaleByDouble(desiredScale, desiredScale, 1.0, 1.0);
  }

  void _zoomBy(double factor, Size viewport) {
    final current = _transform.value.clone();
    final curScale = current.getMaxScaleOnAxis();
    final nextScale = (curScale * factor).clamp(0.22, 2.4);
    final actualFactor = nextScale / curScale;
    final cx = viewport.width / 2;
    final cy = viewport.height / 2;
    final focal = Matrix4.identity()
      ..translateByDouble(cx, cy, 0.0, 1.0)
      ..scaleByDouble(actualFactor, actualFactor, 1.0, 1.0)
      ..translateByDouble(-cx, -cy, 0.0, 1.0);
    _transform.value = focal..multiply(current);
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Bàn của bạn: ${table.name}',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                      ),
                    ),
                  ],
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

  bool _hitTestTable(PositionedGuestTable item, double worldX, double worldY) {
    final isRect =
        item.table.shape == 'twoSided' || item.table.shape == 'fourSided';
    if (isRect) {
      final halfW = item.size * 0.44;
      final halfH = item.size * 0.34;
      return (worldX - item.cx).abs() <= halfW &&
          (worldY - item.cy).abs() <= halfH;
    }
    final dx = worldX - item.cx;
    final dy = worldY - item.cy;
    return math.sqrt(dx * dx + dy * dy) <= item.size * 0.46;
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final myTables = _scene.tables.where((t) => t.table.isMyTable).toList();
    final primary = myTables.isNotEmpty ? myTables.first : null;
    final activeSeats = widget.reception.seats
        .where((s) => s.status != 'UNUSED')
        .toList();
    final wayfinding = primary != null
        ? buildGuestTableWayfindingHint(primary, _scene)
        : null;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
          child: Row(
            children: [
              Expanded(
                child: primary != null
                    ? Material(
                        color: ui.roseTintBg,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: ui.roseTintBorder),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _showSeatSheet(primary),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 9,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.location_on_rounded,
                                  size: 17,
                                  color: ui.roseAccent,
                                ),
                                const SizedBox(width: 7),
                                Expanded(
                                  child: Text(
                                    '${wayfinding ?? 'Bàn ${primary.table.name}'}'
                                    '${primary.table.mySeatNumbers.isNotEmpty ? ' · Ghế ${primary.table.mySeatNumbers.map((n) => '#$n').join(', ')}' : ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: ui.textPrimary,
                                      fontFeatures: AppUiTokens.tabularNums,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Xem ghế',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: ui.roseAccent,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 16,
                                  color: ui.roseAccent,
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: ui.amberBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: ui.amberBorder),
                        ),
                        child: Text(
                          'Bạn chưa được xếp bàn cụ thể — có thể xem trước sơ đồ sảnh bên dưới.',
                          maxLines: 2,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: ui.amberText,
                          ),
                        ),
                      ),
              ),
              if (widget.onRefresh != null) ...[
                const SizedBox(width: 6),
                Tooltip(
                  message: 'Làm mới sơ đồ',
                  child: Material(
                    color: ui.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: ui.border),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: widget.onRefresh,
                      child: SizedBox(
                        width: 38,
                        height: 38,
                        child: Icon(
                          Icons.refresh_rounded,
                          size: 18,
                          color: ui.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Expanded(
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
                  if (!mounted) return;
                  if (primary != null) {
                    _focusTable(primary, viewport);
                  } else {
                    _fitToViewport(viewport);
                  }
                });
              }

              return Stack(
                children: [
                  InteractiveViewer(
                    transformationController: _transform,
                    constrained: false,
                    boundaryMargin: const EdgeInsets.all(260),
                    minScale: 0.22,
                    maxScale: 2.4,
                    child: GestureDetector(
                      onTapUp: (details) {
                        final tap = details.localPosition;
                        final worldX = tap.dx + _scene.minX;
                        final worldY = tap.dy + _scene.minY;
                        for (final item in _scene.tables) {
                          if (!item.table.isMyTable) continue;
                          if (_hitTestTable(item, worldX, worldY)) {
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
                  Positioned(
                    right: 12,
                    bottom: 12,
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
                          _MapZoomBtn(
                            icon: Icons.add_rounded,
                            tooltip: 'Phóng to',
                            onTap: () => _zoomBy(1.25, viewport),
                          ),
                          Divider(height: 1, color: ui.divider),
                          _MapZoomBtn(
                            icon: Icons.remove_rounded,
                            tooltip: 'Thu nhỏ',
                            onTap: () => _zoomBy(0.8, viewport),
                          ),
                          if (primary != null) ...[
                            Divider(height: 1, color: ui.divider),
                            _MapZoomBtn(
                              icon: Icons.my_location_rounded,
                              tooltip: 'Về bàn của tôi',
                              accent: true,
                              onTap: () => _focusTable(primary, viewport),
                            ),
                          ],
                          Divider(height: 1, color: ui.divider),
                          _MapZoomBtn(
                            icon: Icons.fit_screen_rounded,
                            tooltip: 'Xem toàn bộ sảnh',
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
        if (activeSeats.length > 1)
          Container(
            decoration: BoxDecoration(
              color: ui.surface,
              border: Border(top: BorderSide(color: ui.divider)),
            ),
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: SizedBox(
              height: 46,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: activeSeats.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final s = activeSeats[idx];
                  final target = s.tableId == null
                      ? null
                      : _scene.tables
                          .where((t) => t.table.id == s.tableId)
                          .firstOrNull;
                  return InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: target == null
                        ? null
                        : () {
                            if (_lastViewportSize != null) {
                              _focusTable(target, _lastViewportSize!);
                            }
                            _showSeatSheet(target);
                          },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: target != null ? ui.roseTintBg : ui.surfaceMuted,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: target != null ? ui.roseTintBorder : ui.border,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.personName ?? 'Khách #${s.position}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: ui.textPrimary,
                            ),
                          ),
                          Text(
                            s.tableName != null
                                ? '${s.tableName}${s.seatNumber != null ? ' · Ghế #${s.seatNumber}' : ''}'
                                : 'Chưa xếp bàn',
                            style: TextStyle(
                              fontSize: 10.5,
                              color:
                                  target != null ? ui.roseAccent : ui.textMuted,
                              fontFeatures: AppUiTokens.tabularNums,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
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
    // 0. Subtle architectural dot grid matching Web GuestSeatingMapViewer
    final dotPaint = Paint()..color = const Color(0xFFD6D3D1).withValues(alpha: 0.55);
    const step = 28.0;
    for (var y = 14.0; y < size.height; y += step) {
      for (var x = 14.0; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.0, dotPaint);
      }
    }

    canvas.save();
    canvas.translate(-scene.minX, -scene.minY);

    // 1. Bride / Groom zones (dashed border matching Web)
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
              .withValues(alpha: 0.55),
      );
      _drawDashedRRect(
        canvas,
        rect,
        Paint()
          ..color = isBride ? AppColors.brideBorder : AppColors.groomBorder
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
        dashLength: 8,
        gapLength: 6,
      );
      _drawText(
        canvas,
        isBride ? 'KHU NHÀ GÁI' : 'KHU NHÀ TRAI',
        Offset(zone.x + 20, zone.y + 16),
        color: isBride ? const Color(0xFF9F1239) : const Color(0xFF075985),
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
      );
    }

    // 2. Auto-derived central aisle (when host has not placed an explicit aisle object)
    final aisle = scene.aisle;
    if (aisle != null) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(aisle.x, aisle.y, aisle.width, aisle.height),
        const Radius.circular(20),
      );
      canvas.drawRRect(
        rect,
        Paint()..color = const Color(0xFFFAFAF9).withValues(alpha: 0.9),
      );
      _drawDashedRRect(
        canvas,
        rect,
        Paint()
          ..color = const Color(0xFFD6D3D1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
        dashLength: 6,
        gapLength: 6,
      );
      _drawCenteredText(
        canvas,
        'LỐI ĐI',
        Offset(aisle.x + aisle.width / 2, aisle.y + 24),
        color: const Color(0xFF78716C),
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
      );
    }

    // 3. Stage (exact host-positioned or embedded stage)
    final stageRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        scene.stage.x,
        scene.stage.y,
        scene.stage.width,
        scene.stage.height,
      ),
      const Radius.circular(20),
    );
    canvas.drawRRect(
      stageRect,
      Paint()..color = const Color(0xFF3B2820).withValues(alpha: 0.92),
    );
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

    // 4. Hall objects (Cửa vào, Bàn lễ tân / Quà, Sàn nhảy, Lối đi, Sân khấu phụ)
    for (final obj in scene.objects) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(obj.x, obj.y, obj.width, obj.height),
        const Radius.circular(14),
      );
      final isStageObj = obj.type == 'stage';
      final isAisleObj = obj.type == 'aisle';
      final fillColor = isStageObj
          ? const Color(0xFF3B2820).withValues(alpha: 0.92)
          : isAisleObj
              ? const Color(0xFFFAFAF9)
              : const Color(0xFFF5F5F4);
      canvas.drawRRect(rect, Paint()..color = fillColor);
      if (!isStageObj) {
        if (isAisleObj) {
          _drawDashedRRect(
            canvas,
            rect,
            Paint()
              ..color = const Color(0xFFD6D3D1)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5,
            dashLength: 6,
            gapLength: 6,
          );
        } else {
          canvas.drawRRect(
            rect,
            Paint()
              ..color = const Color(0xFFD6D3D1)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5,
          );
        }
      }
      _drawCenteredText(
        canvas,
        _guestObjectLabel(obj.type),
        Offset(obj.x + obj.width / 2, obj.y + obj.height / 2),
        color: isStageObj ? Colors.white : const Color(0xFF57534E),
        fontSize: isStageObj ? 14 : 12,
        fontWeight: FontWeight.w600,
      );
    }

    // 5. Tables (1:1 proportions with Web SeatingCanvas 234x234)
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

      // Chair dots around perimeter
      final dots = seatPositionsForShape(t.shape, t.capacity);
      for (final dot in dots) {
        final isMySeat = isMine && t.mySeatNumbers.contains(dot.seatNumber);
        final dx = item.cx + dot.x * (isRect ? 1.08 : 1.18);
        final dy = item.cy + dot.y * 1.18;
        canvas.drawCircle(
          Offset(dx, dy),
          isMySeat ? 11 : 7,
          Paint()
            ..color = isMySeat
                ? AppColors.primary
                : isMine
                    ? AppColors.primary.withValues(alpha: 0.25)
                    : const Color(0xFFE7E5E4),
        );
        canvas.drawCircle(
          Offset(dx, dy),
          isMySeat ? 11 : 7,
          Paint()
            ..color = isMySeat
                ? Colors.white
                : isMine
                    ? AppColors.primary.withValues(alpha: 0.4)
                    : const Color(0xFFD6D3D1)
            ..style = PaintingStyle.stroke
            ..strokeWidth = isMySeat ? 2 : 1.2,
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

      final strokePaint = Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = isMine ? 3.5 : 2;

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
        if (!isMine && t.isReserve) {
          _drawDashedRRect(
            canvas,
            rect,
            strokePaint,
            dashLength: 6,
            gapLength: 4,
          );
        } else {
          canvas.drawRRect(rect, strokePaint);
        }
      } else {
        final r = item.size * 0.29;
        canvas.drawCircle(
          Offset(item.cx, item.cy),
          r,
          Paint()..color = fillColor,
        );
        if (!isMine && t.isReserve) {
          _drawDashedCircle(
            canvas,
            Offset(item.cx, item.cy),
            r,
            strokePaint,
            dashLength: 6,
            gapLength: 4,
          );
        } else {
          canvas.drawCircle(Offset(item.cx, item.cy), r, strokePaint);
        }
      }

      _drawCenteredText(
        canvas,
        t.name,
        Offset(
          item.cx,
          isMine && t.mySeatNumbers.isNotEmpty ? item.cy - 8 : item.cy,
        ),
        color: textColor,
        fontSize: isMine ? 16 : 15,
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
        final badgeCenterY = item.cy - item.size / 2 - 10;
        final badge = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(item.cx, badgeCenterY),
            width: 112,
            height: 25,
          ),
          const Radius.circular(13),
        );
        canvas.drawRRect(badge, Paint()..color = const Color(0xFF1C1917));
        canvas.drawCircle(
          Offset(item.cx - 40, badgeCenterY),
          3.5,
          Paint()..color = const Color(0xFFFBBF24),
        );
        _drawCenteredText(
          canvas,
          'Bàn của bạn',
          Offset(item.cx + 5, badgeCenterY),
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        );
      }
    }

    canvas.restore();
  }

  void _drawDashedRRect(
    Canvas canvas,
    RRect rrect,
    Paint paint, {
    required double dashLength,
    required double gapLength,
  }) {
    final path = Path()..addRRect(rrect);
    _drawDashedPath(canvas, path, paint, dashLength: dashLength, gapLength: gapLength);
  }

  void _drawDashedCircle(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint, {
    required double dashLength,
    required double gapLength,
  }) {
    final path = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    _drawDashedPath(canvas, path, paint, dashLength: dashLength, gapLength: gapLength);
  }

  void _drawDashedPath(
    Canvas canvas,
    Path path,
    Paint paint, {
    required double dashLength,
    required double gapLength,
  }) {
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + dashLength, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashLength + gapLength;
      }
    }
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

class _MapZoomBtn extends StatelessWidget {
  const _MapZoomBtn({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.accent = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool accent;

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
          child: Icon(
            icon,
            size: 18,
            color: accent ? ui.roseAccent : ui.textPrimary,
          ),
        ),
      ),
    );
  }
}
