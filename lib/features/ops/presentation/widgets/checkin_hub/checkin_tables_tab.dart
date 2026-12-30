import 'package:flutter/material.dart';

import '../../../domain/ops_models.dart';
import 'checkin_hub_palette.dart';
import 'host_floor_map_canvas.dart';

/// Tab 2 — "Bàn (N)": 2-column Grid with stacked 2-color progress bar +
/// interactive Host Floor Map + Create/Edit/Merge/Delete/Publish controls.
class CheckInTablesTab extends StatelessWidget {
  const CheckInTablesTab({
    super.key,
    required this.plan,
    required this.isMapMode,
    required this.onToggleMode,
    required this.onInspectTable,
    this.canEditSeating = false,
    this.isSeatingPublished,
    this.busy = false,
    this.onCreateTable,
    this.onOpenStudio,
    this.onAutoArrange,
    this.onTogglePublish,
    this.onOpenComparison,
  });

  final OpsSeatingPlan plan;
  final bool isMapMode;
  final VoidCallback onToggleMode;
  final ValueChanged<OpsSeatingTable> onInspectTable;
  final bool canEditSeating;
  final bool? isSeatingPublished;
  final bool busy;
  final VoidCallback? onCreateTable;
  final VoidCallback? onOpenStudio;
  final VoidCallback? onAutoArrange;
  final VoidCallback? onTogglePublish;
  final VoidCallback? onOpenComparison;

  @override
  Widget build(BuildContext context) {
    final published = isSeatingPublished == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bàn tiệc (${plan.tables.length})',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: CheckInHubPalette.gray900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    canEditSeating
                        ? 'Chạm vào bàn để xem khách, sửa/gộp/xóa bàn hoặc đổi chỗ'
                        : 'Chạm vào bàn để xem danh sách khách đang ngồi',
                    style: const TextStyle(
                      fontSize: 11,
                      color: CheckInHubPalette.gray500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: onToggleMode,
              style: OutlinedButton.styleFrom(
                backgroundColor: CheckInHubPalette.white,
                foregroundColor: CheckInHubPalette.gray700,
                side: const BorderSide(color: CheckInHubPalette.gray200),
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
              icon: Icon(
                isMapMode ? Icons.grid_view_rounded : Icons.map_outlined,
                size: 14,
              ),
              label: Text(
                isMapMode ? 'Danh sách' : 'Sơ đồ',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        if (onOpenComparison != null ||
            (canEditSeating &&
                (onCreateTable != null ||
                    onOpenStudio != null ||
                    onAutoArrange != null ||
                    onTogglePublish != null))) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (onOpenComparison != null)
                OutlinedButton.icon(
                  key: const Key('tables-open-comparison-btn'),
                  onPressed: busy ? null : onOpenComparison,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: plan.hasBaseline
                        ? const Color(0xFFEFF6FF)
                        : CheckInHubPalette.white,
                    foregroundColor: plan.hasBaseline
                        ? const Color(0xFF1D4ED8)
                        : CheckInHubPalette.gray700,
                    side: BorderSide(
                      color: plan.hasBaseline
                          ? const Color(0xFFBFDBFE)
                          : CheckInHubPalette.gray200,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  icon: Icon(
                    plan.hasBaseline
                        ? Icons.compare_arrows_rounded
                        : Icons.camera_alt_outlined,
                    size: 14,
                  ),
                  label: Text(
                    plan.hasBaseline ? 'So sánh Dự kiến' : 'Chốt mốc dự kiến',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              if (onOpenStudio != null)
                FilledButton.icon(
                  onPressed: busy ? null : onOpenStudio,
                  style: FilledButton.styleFrom(
                    backgroundColor: CheckInHubPalette.gray900,
                    foregroundColor: CheckInHubPalette.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 8,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  icon: const Icon(Icons.open_in_full_rounded, size: 14),
                  label: const Text(
                    'Chỉnh sơ đồ',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                  ),
                ),
              if (onAutoArrange != null)
                OutlinedButton.icon(
                  onPressed: busy ? null : onAutoArrange,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFF5F7),
                    foregroundColor: const Color(0xFFC9335A),
                    side: const BorderSide(color: Color(0xFFFAD8E1)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  icon: const Icon(Icons.auto_awesome_outlined, size: 14),
                  label: const Text(
                    'Gợi ý xếp bàn',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              if (onCreateTable != null)
                OutlinedButton.icon(
                  onPressed: busy ? null : onCreateTable,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: CheckInHubPalette.white,
                    foregroundColor: CheckInHubPalette.gray800,
                    side: const BorderSide(color: CheckInHubPalette.gray200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 15),
                  label: const Text(
                    'Thêm bàn',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                  ),
                ),
              if (onTogglePublish != null)
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: busy ? null : onTogglePublish,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: published
                          ? CheckInHubPalette.emerald50
                          : CheckInHubPalette.gray100,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: published
                            ? CheckInHubPalette.emerald200
                            : CheckInHubPalette.gray200,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          published
                              ? Icons.public_rounded
                              : Icons.visibility_off_outlined,
                          size: 13,
                          color: published
                              ? CheckInHubPalette.emerald700
                              : CheckInHubPalette.gray600,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          published ? 'Đang công bố khách' : 'Chưa công bố',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: published
                                ? CheckInHubPalette.emerald700
                                : CheckInHubPalette.gray600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        if (plan.tables.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: CheckInHubPalette.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: CheckInHubPalette.gray200),
            ),
            child: Column(
              children: [
                const Text(
                  'Chưa có bàn tiệc nào được thiết lập.',
                  style: TextStyle(
                    fontSize: 12,
                    color: CheckInHubPalette.gray400,
                  ),
                ),
                if (canEditSeating && onCreateTable != null) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: busy ? null : onCreateTable,
                    icon: const Icon(Icons.add_rounded, size: 15),
                    label: const Text('Tạo bàn đầu tiên'),
                  ),
                ],
              ],
            ),
          )
        else if (!isMapMode)
          _TablesCardGrid(
            tables: plan.tables,
            onInspectTable: onInspectTable,
          )
        else
          HostFloorMapCanvas(
            plan: plan,
            onInspectTable: onInspectTable,
          ),
      ],
    );
  }
}

class _TablesCardGrid extends StatelessWidget {
  const _TablesCardGrid({
    required this.tables,
    required this.onInspectTable,
  });

  final List<OpsSeatingTable> tables;
  final ValueChanged<OpsSeatingTable> onInspectTable;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < tables.length; i += 2) {
      final left = tables[i];
      final right = i + 1 < tables.length ? tables[i + 1] : null;
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: i + 2 < tables.length ? 10 : 0),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _TableSummaryCard(
                    table: left,
                    onTap: () => onInspectTable(left),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: right != null
                      ? _TableSummaryCard(
                          table: right,
                          onTap: () => onInspectTable(right),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class _TableSummaryCard extends StatelessWidget {
  const _TableSummaryCard({
    required this.table,
    required this.onTap,
  });

  final OpsSeatingTable table;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final occ = table.assignedCount;
    final arrived = table.arrivedCount;
    final pending = (occ - arrived).clamp(0, table.capacity);
    final free = table.freeSeats;
    final isClosedReserve = table.isReserve && !table.isOpen;
    final arrivedFlex = arrived;
    final pendingFlex = pending;
    final emptyFlex = (table.capacity - arrived - pending).clamp(0, table.capacity);

    final content = Padding(
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  table.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: CheckInHubPalette.gray900,
                    height: 1.25,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                free > 0 ? 'Còn $free ghế' : 'Đã đầy',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: free > 0
                      ? CheckInHubPalette.emerald600
                      : CheckInHubPalette.gray400,
                  fontFeatures: CheckInHubPalette.tabularNums,
                ),
              ),
            ],
          ),
          const Spacer(),
          const SizedBox(height: 8),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${table.capacity} ghế',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: CheckInHubPalette.gray400,
                    fontFeatures: CheckInHubPalette.tabularNums,
                  ),
                ),
                TextSpan(
                  text: ' · ${table.displaySubtitle}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: CheckInHubPalette.gray500,
                  ),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 6,
              child: Row(
                children: [
                  if (arrivedFlex > 0)
                    Expanded(
                      flex: arrivedFlex,
                      child: const ColoredBox(
                        color: CheckInHubPalette.emerald500,
                      ),
                    ),
                  if (pendingFlex > 0)
                    Expanded(
                      flex: pendingFlex,
                      child: const ColoredBox(color: CheckInHubPalette.gray400),
                    ),
                  if (emptyFlex > 0 || (arrivedFlex == 0 && pendingFlex == 0))
                    Expanded(
                      flex: emptyFlex > 0 ? emptyFlex : 1,
                      child: const ColoredBox(color: CheckInHubPalette.gray100),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 30,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: CheckInHubPalette.emerald500,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$arrived người đã đến',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight:
                            arrived > 0 ? FontWeight.w500 : FontWeight.w400,
                        color: arrived > 0
                            ? CheckInHubPalette.emerald700
                            : CheckInHubPalette.gray500,
                        fontFeatures: CheckInHubPalette.tabularNums,
                      ),
                    ),
                  ],
                ),
                if (pending > 0) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: CheckInHubPalette.gray400,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '$pending người chưa đến',
                        style: const TextStyle(
                          fontSize: 10,
                          color: CheckInHubPalette.gray500,
                          fontFeatures: CheckInHubPalette.tabularNums,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    if (isClosedReserve) {
      return InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: DashedBorderBox(
          borderRadius: 16,
          color: CheckInHubPalette.gray300,
          backgroundColor: CheckInHubPalette.gray50,
          child: content,
        ),
      );
    }

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: table.isReserve
              ? CheckInHubPalette.emerald50.withValues(alpha: 0.45)
              : CheckInHubPalette.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: table.isReserve
                ? CheckInHubPalette.emerald200
                : CheckInHubPalette.gray200,
          ),
        ),
        child: content,
      ),
    );
  }
}
