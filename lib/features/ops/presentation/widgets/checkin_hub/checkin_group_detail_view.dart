import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../domain/ops_models.dart';
import 'checkin_hub_palette.dart';

/// Detail View for a single invitation group (2-Flow Check-in matching prototype).
class CheckInGroupDetailView extends StatelessWidget {
  const CheckInGroupDetailView({
    super.key,
    required this.plan,
    required this.guestId,
    required this.busy,
    required this.canCheckIn,
    required this.canEditSeating,
    required this.onCheckInGroup,
    required this.onCheckInPlace,
    required this.onUndoPlace,
    required this.onMovePlace,
    required this.onReleaseSeat,
    required this.onAssignAndCheckIn,
    required this.onAddCompanion,
  });

  final OpsSeatingPlan plan;
  final String guestId;
  final bool busy;
  final bool canCheckIn;
  final bool canEditSeating;
  final VoidCallback onCheckInGroup;
  final ValueChanged<OpsSeatingPlaceItem> onCheckInPlace;
  final ValueChanged<OpsSeatingPlaceItem> onUndoPlace;
  final ValueChanged<OpsSeatingPlaceItem> onMovePlace;
  final ValueChanged<OpsSeatingPlaceItem> onReleaseSeat;
  final ValueChanged<OpsSeatingPlaceItem> onAssignAndCheckIn;
  final VoidCallback onAddCompanion;

  @override
  Widget build(BuildContext context) {
    final grpPlaces = plan.places.where((p) => p.guestId == guestId).toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    if (grpPlaces.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: Text(
            'Không tìm thấy thông tin nhóm khách.',
            style: TextStyle(fontSize: 13, color: CheckInHubPalette.gray500),
          ),
        ),
      );
    }

    final groupName = grpPlaces.first.groupName;
    final groupMeta = plan.guests.where((g) => g.id == guestId).firstOrNull;
    final phone = groupMeta?.phone?.trim();
    final groupNote = groupMeta?.note?.trim();
    final placeNotes = grpPlaces
        .map((p) => p.note?.trim() ?? '')
        .where((n) => n.isNotEmpty)
        .toSet()
        .toList();
    final combinedNotes = <String>[
      if (groupNote != null && groupNote.isNotEmpty) groupNote,
      for (final n in placeNotes)
        if (n != groupNote) n,
    ];
    final arrivedCount = grpPlaces.where((p) => p.isCheckedIn).length;
    final seated = grpPlaces.where((p) => p.isSeated).toList();
    final unseated = grpPlaces.where((p) => !p.isSeated).toList();
    final pendingSeatedCount = seated.where((p) => !p.isCheckedIn).length;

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
                    groupName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.3,
                      color: CheckInHubPalette.gray900,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Check-in tại sự kiện · $arrivedCount/${grpPlaces.length} đã đến',
                    style: const TextStyle(
                      fontSize: 12,
                      color: CheckInHubPalette.gray500,
                      fontFeatures: CheckInHubPalette.tabularNums,
                    ),
                  ),
                  if (phone != null && phone.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () {
                        final cleaned = phone.replaceAll(RegExp(r'\s+'), '');
                        launchUrl(Uri(scheme: 'tel', path: cleaned));
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: CheckInHubPalette.blue50,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.call_outlined,
                              size: 13,
                              color: CheckInHubPalette.blue700,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Gọi $phone',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: CheckInHubPalette.blue700,
                                fontFeatures: CheckInHubPalette.tabularNums,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (canCheckIn) ...[
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: busy || pendingSeatedCount == 0
                    ? null
                    : onCheckInGroup,
                style: ElevatedButton.styleFrom(
                  backgroundColor: CheckInHubPalette.gray900,
                  foregroundColor: CheckInHubPalette.white,
                  disabledBackgroundColor: CheckInHubPalette.gray200,
                  disabledForegroundColor: CheckInHubPalette.gray500,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Điểm danh bàn có sẵn',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ],
        ),
        if (combinedNotes.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: CheckInHubPalette.amber50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: CheckInHubPalette.amber200),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.restaurant_menu_rounded,
                  size: 15,
                  color: CheckInHubPalette.amber800,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Lưu ý / Chế độ ăn: ${combinedNotes.join(' · ')}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: CheckInHubPalette.amber800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        Text(
          'ĐÃ XẾP BÀN (${seated.length})',
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.6,
            color: CheckInHubPalette.gray400,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: CheckInHubPalette.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: CheckInHubPalette.gray200),
          ),
          clipBehavior: Clip.antiAlias,
          child: seated.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: Text(
                      'Chưa có khách nào có bàn',
                      style: TextStyle(
                        fontSize: 12,
                        color: CheckInHubPalette.gray400,
                      ),
                    ),
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < seated.length; i++) ...[
                      if (i > 0)
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: CheckInHubPalette.gray100,
                        ),
                      _SeatedMemberCard(
                        item: seated[i],
                        tableLabel:
                            plan.tableById(seated[i].tableId)?.name ?? '',
                        busy: busy,
                        canCheckIn: canCheckIn,
                        canEditSeating: canEditSeating,
                        onCheckIn: () => onCheckInPlace(seated[i]),
                        onUndo: () => onUndoPlace(seated[i]),
                        onMove: () => onMovePlace(seated[i]),
                        onRelease: () => onReleaseSeat(seated[i]),
                      ),
                    ],
                  ],
                ),
        ),
        if (unseated.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            'CHƯA CÓ BÀN · TỪ CHỐI / PHÂN VÂN (${unseated.length})',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
              color: CheckInHubPalette.gray400,
            ),
          ),
          const SizedBox(height: 8),
          DashedBorderBox(
            borderRadius: 16,
            color: CheckInHubPalette.gray300,
            backgroundColor: CheckInHubPalette.gray50,
            child: Column(
              children: [
                for (var i = 0; i < unseated.length; i++) ...[
                  if (i > 0)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: CheckInHubPalette.gray100,
                    ),
                  _UnseatedMemberCard(
                    item: unseated[i],
                    busy: busy,
                    canAssign: canEditSeating || canCheckIn,
                    onAssign: () => onAssignAndCheckIn(unseated[i]),
                  ),
                ],
              ],
            ),
          ),
        ],
        if (canCheckIn && guestId != 'walkin_group') ...[
          const SizedBox(height: 18),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: busy ? null : onAddCompanion,
            child: const DashedBorderBox(
              borderRadius: 12,
              color: CheckInHubPalette.gray300,
              backgroundColor: CheckInHubPalette.white,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 11, horizontal: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.person_add_alt_1_outlined,
                      size: 15,
                      color: CheckInHubPalette.gray600,
                    ),
                    SizedBox(width: 6),
                    Text(
                      '+ Thêm người đi kèm (+1)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: CheckInHubPalette.gray600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SeatedMemberCard extends StatelessWidget {
  const _SeatedMemberCard({
    required this.item,
    required this.tableLabel,
    required this.busy,
    required this.canCheckIn,
    required this.canEditSeating,
    required this.onCheckIn,
    required this.onUndo,
    required this.onMove,
    required this.onRelease,
  });

  final OpsSeatingPlaceItem item;
  final String tableLabel;
  final bool busy;
  final bool canCheckIn;
  final bool canEditSeating;
  final VoidCallback onCheckIn;
  final VoidCallback onUndo;
  final VoidCallback onMove;
  final VoidCallback onRelease;

  @override
  Widget build(BuildContext context) {
    final isArrived = item.isCheckedIn;
    final canMutatePlace = !item.placeId.startsWith('arrival_');

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          item.personName,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: CheckInHubPalette.gray900,
                          ),
                        ),
                        _PillTag(
                          text: isArrived ? 'Đã đến' : 'Chưa đến',
                          bg: isArrived
                              ? CheckInHubPalette.emerald50
                              : CheckInHubPalette.gray100,
                          fg: isArrived
                              ? CheckInHubPalette.emerald700
                              : CheckInHubPalette.gray600,
                        ),
                        if (item.isCompanion)
                          const _PillTag(
                            text: '+1',
                            bg: CheckInHubPalette.purple50,
                            fg: CheckInHubPalette.purple700,
                          )
                        else if (item.isWalkIn)
                          const _PillTag(
                            text: 'Vãng lai',
                            bg: CheckInHubPalette.blue50,
                            fg: CheckInHubPalette.blue700,
                          ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '$tableLabel · ${item.seatCode}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: CheckInHubPalette.gray600,
                            fontFeatures: CheckInHubPalette.tabularNums,
                          ),
                        ),
                        if (item.note != null && item.note!.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: CheckInHubPalette.gray50,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: CheckInHubPalette.gray200,
                              ),
                            ),
                            child: Text(
                              item.note!,
                              style: const TextStyle(
                                fontSize: 10,
                                color: CheckInHubPalette.gray600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (canCheckIn && canMutatePlace) ...[
                const SizedBox(width: 10),
                if (isArrived)
                  OutlinedButton(
                    onPressed: busy ? null : onUndo,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: CheckInHubPalette.emerald50,
                      foregroundColor: CheckInHubPalette.emerald700,
                      side: const BorderSide(
                        color: CheckInHubPalette.emerald200,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Hoàn tác',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  )
                else
                  ElevatedButton(
                    onPressed: busy ? null : onCheckIn,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: CheckInHubPalette.gray900,
                      foregroundColor: CheckInHubPalette.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Điểm danh',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
              ],
            ],
          ),
          if (canMutatePlace && (canEditSeating || (!isArrived && canCheckIn)))
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (canEditSeating)
                    GestureDetector(
                      onTap: busy ? null : onMove,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        child: Text(
                          'Đổi chỗ',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: CheckInHubPalette.gray500,
                          ),
                        ),
                      ),
                    ),
                  if (!isArrived && canCheckIn) ...[
                    const SizedBox(width: 14),
                    GestureDetector(
                      onTap: busy ? null : onRelease,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        child: Text(
                          'Báo vắng & nhả ghế',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: CheckInHubPalette.gray400,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _UnseatedMemberCard extends StatelessWidget {
  const _UnseatedMemberCard({
    required this.item,
    required this.busy,
    required this.canAssign,
    required this.onAssign,
  });

  final OpsSeatingPlaceItem item;
  final bool busy;
  final bool canAssign;
  final VoidCallback onAssign;

  @override
  Widget build(BuildContext context) {
    final rsvpLabel = item.isDeclined
        ? 'Từ chối RSVP'
        : item.rsvpStatus == 'MAYBE'
            ? 'Phân vân RSVP'
            : 'Chưa xếp chỗ';

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.personName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: CheckInHubPalette.gray700,
                  ),
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Chưa có bàn',
                      style: TextStyle(
                        fontSize: 12,
                        color: CheckInHubPalette.gray400,
                      ),
                    ),
                    _PillTag(
                      text: rsvpLabel,
                      bg: CheckInHubPalette.gray200.withValues(alpha: 0.7),
                      fg: CheckInHubPalette.gray600,
                    ),
                    if (item.note != null && item.note!.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: CheckInHubPalette.white,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: CheckInHubPalette.gray200),
                        ),
                        child: Text(
                          item.note!,
                          style: const TextStyle(
                            fontSize: 10,
                            color: CheckInHubPalette.gray600,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (canAssign) ...[
            const SizedBox(width: 10),
            OutlinedButton(
              onPressed: busy ? null : onAssign,
              style: OutlinedButton.styleFrom(
                backgroundColor: CheckInHubPalette.white,
                foregroundColor: CheckInHubPalette.gray900,
                side: const BorderSide(color: CheckInHubPalette.gray300),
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
              child: const Text(
                'Xếp bàn & Check-in',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PillTag extends StatelessWidget {
  const _PillTag({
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
        borderRadius: BorderRadius.circular(5),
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
