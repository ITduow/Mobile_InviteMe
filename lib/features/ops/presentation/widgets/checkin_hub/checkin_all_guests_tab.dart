import 'package:flutter/material.dart';

import '../../../../../core/utils/vietnamese_text.dart';
import '../../../domain/ops_models.dart';
import 'checkin_hub_palette.dart';

enum CheckInGuestFilter { all, arrived, pending, unseated, extra, hasNote }

/// Tab 3 — "Khách (M)": Search + 5 dynamic Filter Pills + 1-tap action list.
class CheckInAllGuestsTab extends StatelessWidget {
  const CheckInAllGuestsTab({
    super.key,
    required this.plan,
    required this.searchQuery,
    required this.activeFilter,
    required this.busy,
    required this.canCheckIn,
    required this.canEditSeating,
    required this.onSearchChanged,
    required this.onFilterChanged,
    required this.onQuickCheckIn,
    required this.onOpenAssign,
  });

  final OpsSeatingPlan plan;
  final String searchQuery;
  final CheckInGuestFilter activeFilter;
  final bool busy;
  final bool canCheckIn;
  final bool canEditSeating;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<CheckInGuestFilter> onFilterChanged;
  final ValueChanged<OpsSeatingPlaceItem> onQuickCheckIn;
  final ValueChanged<OpsSeatingPlaceItem> onOpenAssign;

  static List<OpsSeatingPlaceItem> filterPlaces(
    List<OpsSeatingPlaceItem> all, {
    required CheckInGuestFilter filter,
    required String query,
  }) {
    final q = query.trim();
    return all.where((g) {
      if (q.isNotEmpty &&
          !matchesVietnameseQuery(g.personName, q) &&
          !matchesVietnameseQuery(g.groupName, q)) {
        return false;
      }
      return switch (filter) {
        CheckInGuestFilter.all => true,
        CheckInGuestFilter.arrived => g.isCheckedIn,
        CheckInGuestFilter.pending => g.isSeated && !g.isCheckedIn,
        CheckInGuestFilter.unseated => !g.isSeated,
        CheckInGuestFilter.extra => g.isExtra,
        CheckInGuestFilter.hasNote => (g.note?.trim().isNotEmpty ?? false),
      };
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final arrivedCnt = plan.places.where((g) => g.isCheckedIn).length;
    final pendingCnt =
        plan.places.where((g) => g.isSeated && !g.isCheckedIn).length;
    final unseatedCnt = plan.places.where((g) => !g.isSeated).length;
    final extraCnt = plan.places.where((g) => g.isExtra).length;
    final noteCnt =
        plan.places.where((g) => g.note?.trim().isNotEmpty ?? false).length;

    final filtered = filterPlaces(
      plan.places,
      filter: activeFilter,
      query: searchQuery,
    );

    final pills = [
      (CheckInGuestFilter.all, 'Tất cả (${plan.places.length})'),
      (CheckInGuestFilter.arrived, 'Đã đến ($arrivedCnt)'),
      (CheckInGuestFilter.pending, 'Chưa đến ($pendingCnt)'),
      (CheckInGuestFilter.unseated, 'Chưa có bàn ($unseatedCnt)'),
      (CheckInGuestFilter.extra, 'Vãng lai / Đi kèm ($extraCnt)'),
      (CheckInGuestFilter.hasNote, 'Có lưu ý ($noteCnt)'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          onChanged: onSearchChanged,
          style: const TextStyle(fontSize: 14, color: CheckInHubPalette.gray900),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: CheckInHubPalette.gray50,
            hintText: 'Tìm trong danh sách khách...',
            hintStyle: const TextStyle(
              fontSize: 13,
              color: CheckInHubPalette.gray400,
            ),
            prefixIcon: const Icon(
              Icons.search_rounded,
              size: 18,
              color: CheckInHubPalette.gray400,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: CheckInHubPalette.gray200),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: CheckInHubPalette.gray900),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < pills.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                _FilterPill(
                  label: pills[i].$2,
                  selected: pills[i].$1 == activeFilter,
                  onTap: () => onFilterChanged(pills[i].$1),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: CheckInHubPalette.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: CheckInHubPalette.gray200),
          ),
          clipBehavior: Clip.antiAlias,
          child: filtered.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'Không có khách nào',
                      style: TextStyle(
                        fontSize: 12,
                        color: CheckInHubPalette.gray400,
                      ),
                    ),
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < filtered.length; i++) ...[
                      if (i > 0)
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: CheckInHubPalette.gray100,
                        ),
                      _GuestListRow(
                        item: filtered[i],
                        tableLabel:
                            plan.tableById(filtered[i].tableId)?.name ?? '',
                        busy: busy,
                        canCheckIn: canCheckIn,
                        canEditSeating: canEditSeating,
                        onQuickCheckIn: () => onQuickCheckIn(filtered[i]),
                        onOpenAssign: () => onOpenAssign(filtered[i]),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color:
              selected ? CheckInHubPalette.gray900 : CheckInHubPalette.gray100,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color:
                selected ? CheckInHubPalette.white : CheckInHubPalette.gray600,
            fontFeatures: CheckInHubPalette.tabularNums,
          ),
        ),
      ),
    );
  }
}

class _GuestListRow extends StatelessWidget {
  const _GuestListRow({
    required this.item,
    required this.tableLabel,
    required this.busy,
    required this.canCheckIn,
    required this.canEditSeating,
    required this.onQuickCheckIn,
    required this.onOpenAssign,
  });

  final OpsSeatingPlaceItem item;
  final String tableLabel;
  final bool busy;
  final bool canCheckIn;
  final bool canEditSeating;
  final VoidCallback onQuickCheckIn;
  final VoidCallback onOpenAssign;

  @override
  Widget build(BuildContext context) {
    final seatText = item.isSeated
        ? '$tableLabel · ${item.seatCode}'
        : 'Chưa có bàn';

    Widget? tag;
    if (item.isWalkIn) {
      tag = const _MiniBadge(
        text: 'Vãng lai',
        bg: CheckInHubPalette.blue50,
        fg: CheckInHubPalette.blue700,
      );
    } else if (item.isCompanion) {
      tag = const _MiniBadge(
        text: 'Đi kèm +1',
        bg: CheckInHubPalette.purple50,
        fg: CheckInHubPalette.purple700,
      );
    } else if (!item.isSeated) {
      tag = _MiniBadge(
        text: item.isDeclined
            ? 'Từ chối RSVP'
            : item.rsvpStatus == 'MAYBE'
                ? 'Phân vân RSVP'
                : 'Chưa xếp',
        bg: CheckInHubPalette.amber50,
        fg: CheckInHubPalette.amber700,
      );
    }

    Widget action;
    if (item.isSeated) {
      if (item.isCheckedIn) {
        action = Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: CheckInHubPalette.emerald50,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'Đã đến',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: CheckInHubPalette.emerald700,
            ),
          ),
        );
      } else if (canCheckIn && !item.placeId.startsWith('arrival_')) {
        action = ElevatedButton(
          onPressed: busy ? null : onQuickCheckIn,
          style: ElevatedButton.styleFrom(
            backgroundColor: CheckInHubPalette.gray900,
            foregroundColor: CheckInHubPalette.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text(
            'Điểm danh',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
          ),
        );
      } else {
        action = const SizedBox.shrink();
      }
    } else if (canEditSeating || canCheckIn) {
      action = OutlinedButton(
        onPressed: busy ? null : onOpenAssign,
        style: OutlinedButton.styleFrom(
          foregroundColor: CheckInHubPalette.gray900,
          side: const BorderSide(color: CheckInHubPalette.gray300),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: const Text(
          'Xếp bàn',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
        ),
      );
    } else {
      action = const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.personName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: CheckInHubPalette.gray900,
                  ),
                ),
                const SizedBox(height: 3),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '$seatText · ${item.groupName}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: CheckInHubPalette.gray500,
                        fontFeatures: CheckInHubPalette.tabularNums,
                      ),
                    ),
                    ?tag,
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          action,
        ],
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({
    required this.text,
    required this.bg,
    required this.fg,
  });

  final String text;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w500,
          color: fg,
        ),
      ),
    );
  }
}
