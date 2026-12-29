import 'package:flutter/material.dart';

import '../../../../../core/utils/vietnamese_text.dart';
import '../../../domain/ops_models.dart';
import 'checkin_hub_palette.dart';

/// Tab 1 — "Đón khách": Invitation groups list + search + Walk-in CTA.
class CheckInGroupsTab extends StatelessWidget {
  const CheckInGroupsTab({
    super.key,
    required this.plan,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.onOpenGroup,
    required this.onOpenWalkIn,
    required this.onRefresh,
    required this.canAddWalkIn,
  });

  final OpsSeatingPlan plan;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onOpenGroup;
  final VoidCallback onOpenWalkIn;
  final VoidCallback onRefresh;
  final bool canAddWalkIn;

  @override
  Widget build(BuildContext context) {
    final groups = plan.groupSummaries().where((grp) {
      if (searchQuery.trim().isEmpty) return true;
      if (matchesVietnameseQuery(grp.groupName, searchQuery)) return true;
      return grp.memberNames.any((n) => matchesVietnameseQuery(n, searchQuery));
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Check-in khách mời',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: CheckInHubPalette.gray900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${plan.arrivedCount}/${plan.places.length} khách đã đến',
                  style: const TextStyle(
                    fontSize: 11,
                    color: CheckInHubPalette.gray500,
                    fontFeatures: CheckInHubPalette.tabularNums,
                  ),
                ),
              ],
            ),
            TextButton(
              onPressed: onRefresh,
              style: TextButton.styleFrom(
                foregroundColor: CheckInHubPalette.gray500,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Làm mới',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          onChanged: onSearchChanged,
          style: const TextStyle(fontSize: 14, color: CheckInHubPalette.gray900),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: CheckInHubPalette.gray50,
            hintText: 'Tìm tên nhóm hoặc khách mời...',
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
        if (canAddWalkIn) ...[
          const SizedBox(height: 12),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onOpenWalkIn,
            child: const DashedBorderBox(
              borderRadius: 12,
              color: CheckInHubPalette.gray300,
              backgroundColor: CheckInHubPalette.gray50,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 11, horizontal: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.person_add_alt_1_outlined,
                      size: 15,
                      color: CheckInHubPalette.gray700,
                    ),
                    SizedBox(width: 6),
                    Text(
                      '+ Thêm khách vãng lai',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: CheckInHubPalette.gray700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: CheckInHubPalette.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: CheckInHubPalette.gray200),
          ),
          clipBehavior: Clip.antiAlias,
          child: groups.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'Không tìm thấy nhóm hoặc khách phù hợp',
                      style: TextStyle(
                        fontSize: 12,
                        color: CheckInHubPalette.gray400,
                      ),
                    ),
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < groups.length; i++) ...[
                      if (i > 0)
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: CheckInHubPalette.gray100,
                        ),
                      _GroupRow(
                        group: groups[i],
                        onTap: () => onOpenGroup(groups[i].guestId),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _GroupRow extends StatelessWidget {
  const _GroupRow({
    required this.group,
    required this.onTap,
  });

  final OpsGuestGroupSummary group;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final done = group.totalCount > 0 && group.arrivedCount == group.totalCount;
    final badgeBg = done
        ? CheckInHubPalette.emerald50
        : group.arrivedCount > 0
            ? CheckInHubPalette.gray100
            : CheckInHubPalette.gray50;
    final badgeFg = done
        ? CheckInHubPalette.emerald700
        : group.arrivedCount > 0
            ? CheckInHubPalette.gray900
            : CheckInHubPalette.gray500;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    group.groupName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: CheckInHubPalette.gray900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${group.arrivedCount}/${group.totalCount} khách đã đến',
                    style: const TextStyle(
                      fontSize: 11,
                      color: CheckInHubPalette.gray500,
                      fontFeatures: CheckInHubPalette.tabularNums,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '${group.arrivedCount}/${group.totalCount}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: badgeFg,
                  fontFeatures: CheckInHubPalette.tabularNums,
                ),
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: CheckInHubPalette.gray400,
            ),
          ],
        ),
      ),
    );
  }
}
