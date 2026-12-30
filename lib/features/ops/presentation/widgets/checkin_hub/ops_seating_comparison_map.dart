import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../shared/ui/app_ui_components.dart';
import '../../../../../shared/ui/app_ui_tokens.dart';
import '../../../domain/ops_models.dart';

enum MobileComparisonMapLens { diff, official, baseline }

final class _MobileMapNode {
  const _MobileMapNode({
    required this.tableId,
    required this.name,
    required this.capacity,
    required this.cx,
    required this.cy,
    required this.shape,
    required this.plannedCount,
    required this.officialCount,
    required this.checkedInCount,
    required this.movedInCount,
    required this.movedOutCount,
    required this.newlyAddedCount,
    required this.status,
    required this.isReserve,
  });

  final String tableId;
  final String name;
  final int capacity;
  final double cx;
  final double cy;
  final String shape;
  final int plannedCount;
  final int officialCount;
  final int checkedInCount;
  final int movedInCount;
  final int movedOutCount;
  final int newlyAddedCount;
  final String status;
  final bool isReserve;
}

final class _MobileFlowArc {
  const _MobileFlowArc({
    required this.fromTableId,
    required this.toTableId,
    required this.count,
  });

  final String fromTableId;
  final String toTableId;
  final int count;
}

/// Interactive 2D visual comparison floor map for Mobile check-in/host sheet.
/// Supports switching between Biến động (Overlay Diff + flow arrows),
/// Chính thức (Official), and Dự kiến (Baseline) with 1-tap table inspection.
class OpsSeatingComparisonMap extends StatefulWidget {
  const OpsSeatingComparisonMap({
    super.key,
    required this.comparison,
    this.officialPlan,
    this.baselineSnapshot,
  });

  final OpsSeatingComparison comparison;
  final OpsSeatingPlan? officialPlan;
  final OpsSeatingBaselineSnapshot? baselineSnapshot;

  @override
  State<OpsSeatingComparisonMap> createState() =>
      _OpsSeatingComparisonMapState();
}

class _OpsSeatingComparisonMapState extends State<OpsSeatingComparisonMap> {
  MobileComparisonMapLens _lens = MobileComparisonMapLens.diff;
  String? _selectedTableId;

  List<_MobileMapNode> _buildNodes() {
    const double tableSize = 234;
    const double spacing = 270;
    const double topOffset = 180;
    const double brideStartX = 32;
    const double aisleWidth = 110;

    final diffById = <String, OpsSeatingTableComparison>{
      for (final t in widget.comparison.tables) t.tableId: t,
    };

    final sourceTables = switch (_lens) {
      MobileComparisonMapLens.baseline =>
        widget.baselineSnapshot?.tables ??
            widget.officialPlan?.tables ??
            const <OpsSeatingTable>[],
      MobileComparisonMapLens.official =>
        widget.officialPlan?.tables ?? const <OpsSeatingTable>[],
      MobileComparisonMapLens.diff => _mergeDiffTables(),
    };

    if (sourceTables.isEmpty) {
      // Fallback layout from comparison.tables alone (e.g. when plan not loaded)
      const cols = 3;
      return List<_MobileMapNode>.generate(widget.comparison.tables.length, (i) {
        final t = widget.comparison.tables[i];
        final col = i % cols;
        final row = i ~/ cols;
        return _MobileMapNode(
          tableId: t.tableId,
          name: t.tableName,
          capacity: t.capacity,
          cx: brideStartX + col * spacing + tableSize / 2,
          cy: topOffset + row * spacing + tableSize / 2,
          shape: 'round',
          plannedCount: t.plannedCount,
          officialCount: t.officialCount,
          checkedInCount: t.checkedInCount,
          movedInCount: t.movedInCount,
          movedOutCount: t.movedOutCount,
          newlyAddedCount: t.newlyAddedCount,
          status: t.status,
          isReserve: t.isReserve,
        );
      });
    }

    final brideCols = math.max(
      1,
      widget.officialPlan?.brideTablesPerRow ??
          widget.baselineSnapshot?.brideTablesPerRow ??
          2,
    );
    final groomStart = brideCols * spacing + aisleWidth + 24;
    var looseIdx = 0;

    return sourceTables.map((table) {
      final diff = diffById[table.id];
      double x;
      double y;
      if (table.x != null && table.y != null) {
        x = table.x!;
        y = table.y!;
      } else if (table.row != null && table.column != null) {
        final r = math.max(1, table.row!) - 1;
        final c = math.max(1, table.column!) - 1;
        x = (table.side == 'GROOM' ? groomStart : brideStartX) + c * spacing;
        y = topOffset + r * spacing;
      } else {
        final r = looseIdx ~/ brideCols;
        final c = looseIdx % brideCols;
        looseIdx += 1;
        x = brideStartX + c * spacing;
        y = topOffset + r * spacing;
      }

      return _MobileMapNode(
        tableId: table.id,
        name: table.name,
        capacity: table.capacity,
        cx: x + tableSize / 2,
        cy: y + tableSize / 2,
        shape: table.shape,
        plannedCount: diff?.plannedCount ?? table.assignedCount,
        officialCount: diff?.officialCount ?? table.assignedCount,
        checkedInCount: diff?.checkedInCount ?? table.arrivedCount,
        movedInCount: diff?.movedInCount ?? 0,
        movedOutCount: diff?.movedOutCount ?? 0,
        newlyAddedCount: diff?.newlyAddedCount ?? 0,
        status: diff?.status ?? 'UNCHANGED',
        isReserve: diff?.isReserve ?? table.isReserve,
      );
    }).toList();
  }

  List<OpsSeatingTable> _mergeDiffTables() {
    final official = widget.officialPlan?.tables ?? const <OpsSeatingTable>[];
    final baseline =
        widget.baselineSnapshot?.tables ?? const <OpsSeatingTable>[];
    final officialIds = official.map((t) => t.id).toSet();
    return <OpsSeatingTable>[
      ...official,
      ...baseline.where((t) => !officialIds.contains(t.id)),
    ];
  }

  List<_MobileFlowArc> _buildFlowArcs() {
    final counts = <String, ({String from, String to, int count})>{};
    for (final g in widget.comparison.guests) {
      if (g.changeKind != 'MOVED_TABLE') continue;
      final from = g.plannedTableId;
      final to = g.officialTableId;
      if (from == null || to == null || from == to) continue;
      final key = '$from->$to';
      final prev = counts[key];
      counts[key] = (
        from: from,
        to: to,
        count: (prev?.count ?? 0) + 1,
      );
    }
    return counts.values
        .map(
          (e) => _MobileFlowArc(
            fromTableId: e.from,
            toTableId: e.to,
            count: e.count,
          ),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final nodes = _buildNodes();
    final arcs = _lens == MobileComparisonMapLens.diff
        ? _buildFlowArcs()
        : const <_MobileFlowArc>[];

    if (nodes.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Text(
          'Chưa có bàn nào để hiển thị trên sơ đồ.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12.5, color: ui.textMuted),
        ),
      );
    }

    var minX = nodes.first.cx - 120;
    var maxX = nodes.first.cx + 120;
    var minY = nodes.first.cy - 120;
    var maxY = nodes.first.cy + 120;
    for (final n in nodes) {
      minX = math.min(minX, n.cx - 135);
      maxX = math.max(maxX, n.cx + 135);
      minY = math.min(minY, n.cy - 135);
      maxY = math.max(maxY, n.cy + 135);
    }
    final stageTop = minY - 96;
    final sceneW = math.max(480.0, maxX - minX + 48);
    final sceneH = math.max(360.0, maxY - stageTop + 48);
    final offsetX = -minX + 24;
    final offsetY = -stageTop + 20;

    final selectedNode = _selectedTableId == null
        ? null
        : nodes.cast<_MobileMapNode?>().firstWhere(
              (n) => n?.tableId == _selectedTableId,
              orElse: () => null,
            );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Sub-lens selector: Biến động | Chính thức | Dự kiến
        Row(
          children: [
            for (final item in const [
              (MobileComparisonMapLens.diff, 'Biến động', 'map-lens-diff'),
              (
                MobileComparisonMapLens.official,
                'Chính thức',
                'map-lens-official',
              ),
              (
                MobileComparisonMapLens.baseline,
                'Dự kiến',
                'map-lens-baseline',
              ),
            ])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: ChoiceChip(
                    key: Key(item.$3),
                    label: Center(
                      child: Text(
                        item.$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5),
                      ),
                    ),
                    selected: _lens == item.$1,
                    onSelected: (_) => setState(() => _lens = item.$1),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        // Legend strip
        Wrap(
          spacing: 10,
          runSpacing: 4,
          children: [
            _LegendDot(color: ui.emeraldSolid, label: 'Giữ nguyên'),
            _LegendDot(color: ui.blueText, label: 'Đổi bàn'),
            _LegendDot(color: ui.amberSolid, label: 'Mới mở'),
            _LegendDot(color: ui.textMuted, label: 'Đã gộp', dashed: true),
          ],
        ),
        const SizedBox(height: 8),
        // Pinch-to-zoom 2D canvas
        Container(
          height: 245,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: ui.surfaceMuted,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: ui.border),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final fitScale = math.min(
                constraints.maxWidth / sceneW,
                constraints.maxHeight / sceneH,
              );
              final scaledW = sceneW * fitScale;
              final scaledH = sceneH * fitScale;

              return InteractiveViewer(
                minScale: 0.8,
                maxScale: 3.0,
                boundaryMargin: const EdgeInsets.all(24),
                child: Center(
                  child: SizedBox(
                    width: scaledW,
                    height: scaledH,
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: SizedBox(
                        width: sceneW,
                        height: sceneH,
                        child: Stack(
                          children: [
                            // Stage banner
                            Positioned(
                              left: sceneW / 2 - 110,
                              top: 16,
                              width: 220,
                              height: 54,
                              child: Container(
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: ui.textPrimary,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Text(
                                  'SÂN KHẤU',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.8,
                                  ),
                                ),
                              ),
                            ),
                            // Flow arrows painter
                            if (arcs.isNotEmpty)
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: CustomPaint(
                                    painter: _FlowArcPainter(
                                      nodes: nodes,
                                      arcs: arcs,
                                      selectedTableId: _selectedTableId,
                                      offsetX: offsetX,
                                      offsetY: offsetY,
                                    ),
                                  ),
                                ),
                              ),
                            // Interactive tables
                            for (final node in nodes)
                              Positioned(
                                left: node.cx + offsetX - 90,
                                top: node.cy + offsetY - 90,
                                width: 180,
                                height: 180,
                                child: _MobileMapTableChip(
                                  node: node,
                                  lens: _lens,
                                  selected: _selectedTableId == node.tableId,
                                  onTap: () => setState(() {
                                    _selectedTableId =
                                        _selectedTableId == node.tableId
                                            ? null
                                            : node.tableId;
                                  }),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        if (selectedNode == null)
          Text(
            'Chạm vào một bàn trên sơ đồ để xem khách chuyển đến / chuyển đi.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: ui.textMuted),
          )
        else
          _SelectedTableDiffCard(
            node: selectedNode,
            guests: widget.comparison.guests,
            onClear: () => setState(() => _selectedTableId = null),
          ),
      ],
    );
  }
}

class _MobileMapTableChip extends StatelessWidget {
  const _MobileMapTableChip({
    required this.node,
    required this.lens,
    required this.selected,
    required this.onTap,
  });

  final _MobileMapNode node;
  final MobileComparisonMapLens lens;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final (Color bg, Color border, Color fg) = switch (lens) {
      MobileComparisonMapLens.baseline => (
          node.isReserve ? ui.amberBg : Colors.white,
          node.isReserve ? ui.amberSolid : ui.borderStrong,
          ui.textPrimary,
        ),
      MobileComparisonMapLens.official => (
          Colors.white,
          node.officialCount > 0 ? ui.emeraldSolid : ui.borderStrong,
          ui.textPrimary,
        ),
      MobileComparisonMapLens.diff => switch (node.status) {
          'MODIFIED' => (ui.blueBg, ui.blueText, ui.blueText),
          'OPENED_RESERVE' => (ui.amberBg, ui.amberSolid, ui.amberText),
          'EXTRA_EMERGENCY' => (ui.purpleBg, ui.purpleText, ui.purpleText),
          'MERGED_EMPTY' => (ui.surfaceSubtle, ui.borderStrong, ui.textMuted),
          _ => (
              Colors.white,
              node.officialCount > 0 ? ui.emeraldSolid : ui.borderStrong,
              ui.textPrimary,
            ),
        },
    };

    final countText = switch (lens) {
      MobileComparisonMapLens.baseline => '${node.plannedCount}/${node.capacity}',
      MobileComparisonMapLens.official => '${node.officialCount}/${node.capacity}',
      MobileComparisonMapLens.diff => node.plannedCount != node.officialCount
          ? '${node.plannedCount}→${node.officialCount}/${node.capacity}'
          : '${node.officialCount}/${node.capacity}',
    };

    final inDelta = node.movedInCount + node.newlyAddedCount;
    final outDelta = node.movedOutCount;
    final isRect = node.shape == 'twoSided' || node.shape == 'fourSided';

    return GestureDetector(
      key: Key('mobile-comp-table-${node.tableId}'),
      onTap: onTap,
      child: Center(
        child: Container(
          width: isRect ? 168 : 138,
          height: isRect ? 112 : 138,
          decoration: BoxDecoration(
            color: bg,
            shape: isRect ? BoxShape.rectangle : BoxShape.circle,
            borderRadius: isRect ? BorderRadius.circular(22) : null,
            border: Border.all(
              color: selected ? ui.roseAccent : border,
              width: selected ? 6 : 4,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: ui.roseAccent.withValues(alpha: 0.22),
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ]
                : null,
          ),
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                node.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                countText,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: ui.textSecondary,
                  fontFeatures: AppUiTokens.tabularNums,
                ),
              ),
              if (lens == MobileComparisonMapLens.diff &&
                  (inDelta > 0 || outDelta > 0)) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${inDelta > 0 ? '+$inDelta' : ''}${inDelta > 0 && outDelta > 0 ? '/' : ''}${outDelta > 0 ? '-$outDelta' : ''}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: ui.blueText,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FlowArcPainter extends CustomPainter {
  const _FlowArcPainter({
    required this.nodes,
    required this.arcs,
    required this.selectedTableId,
    required this.offsetX,
    required this.offsetY,
  });

  final List<_MobileMapNode> nodes;
  final List<_MobileFlowArc> arcs;
  final String? selectedTableId;
  final double offsetX;
  final double offsetY;

  @override
  void paint(Canvas canvas, Size size) {
    final byId = <String, _MobileMapNode>{for (final n in nodes) n.tableId: n};
    final visible = selectedTableId == null
        ? arcs
        : arcs
            .where(
              (a) =>
                  a.fromTableId == selectedTableId ||
                  a.toTableId == selectedTableId,
            )
            .toList();

    final paint = Paint()
      ..color = const Color(0xFF0284C7)
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (final arc in visible) {
      final from = byId[arc.fromTableId];
      final to = byId[arc.toTableId];
      if (from == null || to == null) continue;
      final p1 = Offset(from.cx + offsetX, from.cy + offsetY);
      final p2 = Offset(to.cx + offsetX, to.cy + offsetY);
      final mid = Offset((p1.dx + p2.dx) / 2, (p1.dy + p2.dy) / 2 - 48);
      final path = Path()
        ..moveTo(p1.dx, p1.dy)
        ..quadraticBezierTo(mid.dx, mid.dy, p2.dx, p2.dy);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _FlowArcPainter oldDelegate) {
    return oldDelegate.selectedTableId != selectedTableId ||
        oldDelegate.arcs.length != arcs.length ||
        oldDelegate.nodes.length != nodes.length;
  }
}

class _SelectedTableDiffCard extends StatelessWidget {
  const _SelectedTableDiffCard({
    required this.node,
    required this.guests,
    required this.onClear,
  });

  final _MobileMapNode node;
  final List<OpsSeatingGuestComparison> guests;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final movedIn = guests
        .where(
          (g) => g.officialTableId == node.tableId && g.changeKind == 'MOVED_TABLE',
        )
        .toList();
    final added = guests
        .where(
          (g) => g.officialTableId == node.tableId && g.changeKind == 'ADDED_NEW',
        )
        .toList();
    final movedOut = guests
        .where(
          (g) =>
              g.plannedTableId == node.tableId &&
              (g.changeKind == 'MOVED_TABLE' ||
                  g.changeKind == 'REMOVED_OR_RELEASED'),
        )
        .toList();

    return Container(
      key: const Key('mobile-comp-selected-table-card'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ui.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ui.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${node.name} · Dự kiến ${node.plannedCount} → Chính thức ${node.officialCount}/${node.capacity}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: ui.textPrimary,
                  ),
                ),
              ),
              IconButton(
                onPressed: onClear,
                icon: const Icon(Icons.close_rounded, size: 16),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(width: 24, height: 24),
              ),
            ],
          ),
          if (movedIn.isEmpty && added.isEmpty && movedOut.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Bàn này giữ nguyên đúng kế hoạch dự kiến.',
                style: TextStyle(fontSize: 11.5, color: ui.emeraldText),
              ),
            )
          else ...[
            if (movedIn.isNotEmpty) ...[
              const SizedBox(height: 6),
              for (final g in movedIn)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Row(
                    children: [
                      UiStatusPill(
                        text: '← ${g.plannedTableName ?? "?"}',
                        background: ui.blueBg,
                        foreground: ui.blueText,
                        roundedFull: true,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          g.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: ui.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            if (added.isNotEmpty) ...[
              const SizedBox(height: 4),
              for (final g in added)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Row(
                    children: [
                      UiStatusPill(
                        text: g.isWalkIn ? '+Vãng lai' : '+Mới xếp',
                        background: ui.amberBg,
                        foreground: ui.amberText,
                        roundedFull: true,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          g.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: ui.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            if (movedOut.isNotEmpty) ...[
              const SizedBox(height: 4),
              for (final g in movedOut)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Row(
                    children: [
                      UiStatusPill(
                        text: g.officialTableName != null
                            ? '→ ${g.officialTableName}'
                            : 'Rời ghế',
                        background: ui.redBg,
                        foreground: ui.redText,
                        roundedFull: true,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          g.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: ui.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
    this.dashed = false,
  });

  final Color color;
  final String label;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: dashed ? Colors.transparent : color,
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 1.5),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: ui.textSecondary),
        ),
      ],
    );
  }
}
