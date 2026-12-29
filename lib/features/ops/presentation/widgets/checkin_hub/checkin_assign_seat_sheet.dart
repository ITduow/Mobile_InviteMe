import 'package:flutter/material.dart';

import '../../../domain/ops_models.dart';
import 'checkin_hub_palette.dart';

enum SeatSheetMode { inspect, assign, move }

enum SeatSwapAction { swap, bump }

sealed class SeatSheetOutcome {
  const SeatSheetOutcome();
}

final class SeatAssignOutcome extends SeatSheetOutcome {
  const SeatAssignOutcome({
    required this.table,
    required this.seatNumber,
    required this.isMove,
  });

  final OpsSeatingTable table;
  final int seatNumber;
  final bool isMove;
}

final class SeatSwapOrBumpOutcome extends SeatSheetOutcome {
  const SeatSwapOrBumpOutcome({
    required this.table,
    required this.targetGuest,
    required this.action,
  });

  final OpsSeatingTable table;
  final OpsSeatedGuest targetGuest;
  final SeatSwapAction action;
}

final class SeatOpenReserveOutcome extends SeatSheetOutcome {
  const SeatOpenReserveOutcome(this.table);

  final OpsSeatingTable table;
}

final class SeatRequestMoveGuestOutcome extends SeatSheetOutcome {
  const SeatRequestMoveGuestOutcome(this.placeId);

  final String placeId;
}

final class SeatEditTableOutcome extends SeatSheetOutcome {
  const SeatEditTableOutcome(this.table);

  final OpsSeatingTable table;
}

final class SeatMergeTableOutcome extends SeatSheetOutcome {
  const SeatMergeTableOutcome(this.table);

  final OpsSeatingTable table;
}

final class SeatDeleteTableOutcome extends SeatSheetOutcome {
  const SeatDeleteTableOutcome(this.table);

  final OpsSeatingTable table;
}

/// 2-Step Bottom Sheet matching the HTML prototype 1:1:
/// - Step 1: Pick Table (Priority family suggestion + Main tables + Reserve tables)
/// - Step 2: Preview table occupants, pick exact empty seat G#, or tap an occupant to Swap / Bump.
Future<SeatSheetOutcome?> showCheckInAssignSeatSheet({
  required BuildContext context,
  required OpsSeatingPlan plan,
  required SeatSheetMode mode,
  OpsSeatingPlaceItem? subject,
  OpsSeatingTable? initialTable,
  required bool canEditSeating,
  required bool canOpenReserve,
}) {
  return showModalBottomSheet<SeatSheetOutcome>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _AssignSeatSheetContent(
      plan: plan,
      mode: mode,
      subject: subject,
      initialTable: initialTable,
      canEditSeating: canEditSeating,
      canOpenReserve: canOpenReserve,
    ),
  );
}

class _AssignSeatSheetContent extends StatefulWidget {
  const _AssignSeatSheetContent({
    required this.plan,
    required this.mode,
    required this.subject,
    required this.initialTable,
    required this.canEditSeating,
    required this.canOpenReserve,
  });

  final OpsSeatingPlan plan;
  final SeatSheetMode mode;
  final OpsSeatingPlaceItem? subject;
  final OpsSeatingTable? initialTable;
  final bool canEditSeating;
  final bool canOpenReserve;

  @override
  State<_AssignSeatSheetContent> createState() =>
      _AssignSeatSheetContentState();
}

class _AssignSeatSheetContentState extends State<_AssignSeatSheetContent> {
  OpsSeatingTable? _selectedTable;
  int? _selectedSeatNumber;
  OpsSeatedGuest? _selectedSwapGuest;
  SeatSwapAction _swapAction = SeatSwapAction.swap;

  @override
  void initState() {
    super.initState();
    if (widget.initialTable != null) {
      _selectTable(widget.initialTable!);
    }
  }

  void _selectTable(OpsSeatingTable table) {
    final empty = widget.plan.emptySeatNumbers(table);
    setState(() {
      _selectedTable = table;
      _selectedSwapGuest = null;
      _swapAction = SeatSwapAction.swap;
      _selectedSeatNumber = empty.isNotEmpty ? empty.first : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.86;
    final showPreview =
        widget.mode == SeatSheetMode.inspect || _selectedTable != null;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: CheckInHubPalette.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: showPreview
              ? _buildPreviewStep(context, _selectedTable!)
              : _buildPickTableStep(context),
        ),
      ),
    );
  }

  Widget _buildPickTableStep(BuildContext context) {
    final subject = widget.subject;
    final suggested = subject != null
        ? widget.plan.suggestedTablesForGroup(
            subject.guestId,
            excludeTableId: subject.tableId,
          )
        : const <OpsSeatingTable>[];
    final suggestedIds = suggested.map((t) => t.id).toSet();
    final mainTables = widget.plan.tables
        .where((t) => !t.isReserve && !suggestedIds.contains(t.id))
        .toList();
    final reserveTables = widget.plan.tables.where((t) => t.isReserve).toList();

    final isMove = widget.mode == SeatSheetMode.move;
    final title = isMove ? 'Chuyển bàn' : 'Xếp bàn & Check-in';
    final subtitle = subject == null
        ? 'Xem danh sách khách đang ngồi'
        : isMove
            ? 'Chọn bàn mới để chuyển ${subject.personName} (giữ nguyên trạng thái).'
            : 'Chọn bàn để xem khách đang ngồi trước khi xếp ${subject.personName}.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: CheckInHubPalette.gray900,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: CheckInHubPalette.gray500,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(
                Icons.close_rounded,
                size: 18,
                color: CheckInHubPalette.gray400,
              ),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        if (suggested.isNotEmpty && subject != null) ...[
          const SizedBox(height: 16),
          const Text(
            'GỢI Ý · CÙNG NHÓM GIA ĐÌNH',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.5,
              color: CheckInHubPalette.gray500,
            ),
          ),
          const SizedBox(height: 8),
          for (final t in suggested)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _selectTable(t),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: CheckInHubPalette.gray900,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.groups_outlined,
                        size: 16,
                        color: CheckInHubPalette.emerald400,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${t.name} · ${subject.groupName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: CheckInHubPalette.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${t.freeSeats} trống',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: CheckInHubPalette.gray300,
                          fontFeatures: CheckInHubPalette.tabularNums,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
        if (mainTables.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Text(
            'BÀN CHÍNH CÒN TRỐNG',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.5,
              color: CheckInHubPalette.gray500,
            ),
          ),
          const SizedBox(height: 8),
          _TwoColWrap(
            children: mainTables.map((t) {
              final canPick = t.freeSeats > 0 || isMove;
              return Opacity(
                opacity: canPick ? 1 : 0.4,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: canPick ? () => _selectTable(t) : null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: CheckInHubPalette.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: CheckInHubPalette.gray200),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            t.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: CheckInHubPalette.gray900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${t.freeSeats} trống',
                          style: const TextStyle(
                            fontSize: 11,
                            color: CheckInHubPalette.gray500,
                            fontFeatures: CheckInHubPalette.tabularNums,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
        if (reserveTables.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Text(
            'BÀN DỰ PHÒNG',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.5,
              color: CheckInHubPalette.gray500,
            ),
          ),
          const SizedBox(height: 8),
          _TwoColWrap(
            children: reserveTables.map((t) {
              final canPick = t.freeSeats > 0 || isMove;
              return Opacity(
                opacity: canPick ? 1 : 0.4,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: canPick ? () => _selectTable(t) : null,
                  child: DashedBorderBox(
                    borderRadius: 12,
                    color: CheckInHubPalette.gray300,
                    backgroundColor: CheckInHubPalette.gray50,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: CheckInHubPalette.gray900,
                                  ),
                                ),
                                Text(
                                  t.isOpen ? 'Đã mở' : 'Mở & xếp',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: CheckInHubPalette.gray500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${t.freeSeats} chỗ',
                            style: const TextStyle(
                              fontSize: 11,
                              color: CheckInHubPalette.gray500,
                              fontFeatures: CheckInHubPalette.tabularNums,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildPreviewStep(BuildContext context, OpsSeatingTable table) {
    final readOnly = widget.mode == SeatSheetMode.inspect;
    final canSwap = !readOnly && widget.mode == SeatSheetMode.move;
    final emptySeats = widget.plan.emptySeatNumbers(table);
    final guestA = widget.subject;
    final guestB = _selectedSwapGuest;

    final metaText = canSwap && guestA != null
        ? 'Đang đổi cho ${guestA.personName} (${widget.plan.tableById(guestA.tableId)?.name ?? ''} · ${guestA.seatCode}) · Còn ${emptySeats.length} ghế trống'
        : '${table.displaySubtitle} · Còn ${emptySeats.length} trống'
            '${table.isReserve ? (table.isOpen ? ' · Đã mở' : ' · Đang đóng') : ''}';

    final dietNotes = <String>[
      if (guestA?.note != null && guestA!.note!.isNotEmpty) guestA.note!,
      if (guestB?.note != null && guestB!.note!.isNotEmpty) guestB.note!,
    ];

    String confirmLabel;
    bool confirmEnabled;
    if (canSwap && guestA != null && guestB != null) {
      confirmEnabled = true;
      confirmLabel = _swapAction == SeatSwapAction.swap
          ? 'Xác nhận đổi chỗ'
          : 'Xác nhận lấy ghế G${guestB.seatNumber}';
    } else if (guestA != null && _selectedSeatNumber != null) {
      confirmEnabled = true;
      confirmLabel = widget.mode == SeatSheetMode.move
          ? 'Chuyển sang ${table.name} · G$_selectedSeatNumber'
          : 'Xếp vào ${table.name} · G$_selectedSeatNumber & Check-in';
    } else {
      confirmEnabled = false;
      confirmLabel = 'Bàn đã đầy';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (!readOnly)
              TextButton.icon(
                onPressed: () => setState(() {
                  _selectedTable = null;
                  _selectedSwapGuest = null;
                  _selectedSeatNumber = null;
                }),
                style: TextButton.styleFrom(
                  foregroundColor: CheckInHubPalette.gray600,
                  padding: const EdgeInsets.only(right: 8, top: 4, bottom: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Icons.chevron_left_rounded, size: 18),
                label: const Text(
                  'Chọn bàn khác',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                ),
              )
            else
              const SizedBox.shrink(),
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(
                Icons.close_rounded,
                size: 18,
                color: CheckInHubPalette.gray400,
              ),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    table.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: CheckInHubPalette.gray900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    metaText,
                    style: const TextStyle(
                      fontSize: 12,
                      color: CheckInHubPalette.gray500,
                      fontFeatures: CheckInHubPalette.tabularNums,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: CheckInHubPalette.gray100,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '${table.assignedCount}/${table.capacity} ghế',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: CheckInHubPalette.gray700,
                  fontFeatures: CheckInHubPalette.tabularNums,
                ),
              ),
            ),
          ],
        ),
        if (!readOnly && emptySeats.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Text(
            'CHỌN GHẾ TRỐNG',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.5,
              color: CheckInHubPalette.gray400,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: emptySeats.map((seatNum) {
              final selected = guestB == null && _selectedSeatNumber == seatNum;
              return InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => setState(() {
                  _selectedSwapGuest = null;
                  _selectedSeatNumber = seatNum;
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? CheckInHubPalette.gray900
                        : CheckInHubPalette.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: selected
                          ? CheckInHubPalette.gray900
                          : CheckInHubPalette.gray200,
                    ),
                  ),
                  child: Text(
                    'G$seatNum',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: selected
                          ? CheckInHubPalette.white
                          : CheckInHubPalette.gray700,
                      fontFeatures: CheckInHubPalette.tabularNums,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'KHÁCH ĐANG NGỒI BÀN NÀY',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.5,
                color: CheckInHubPalette.gray400,
              ),
            ),
            if (canSwap)
              const Text(
                'Chạm để đổi chỗ',
                style: TextStyle(
                  fontSize: 11,
                  color: CheckInHubPalette.gray400,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          constraints: const BoxConstraints(maxHeight: 215),
          decoration: BoxDecoration(
            color: CheckInHubPalette.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: CheckInHubPalette.gray200),
          ),
          clipBehavior: Clip.antiAlias,
          child: table.guests.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: Text(
                      'Chưa có khách ngồi bàn này.',
                      style: TextStyle(
                        fontSize: 12,
                        color: CheckInHubPalette.gray400,
                      ),
                    ),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: table.guests.length,
                  separatorBuilder: (_, _) => const Divider(
                    height: 1,
                    thickness: 1,
                    color: CheckInHubPalette.gray100,
                  ),
                  itemBuilder: (context, idx) {
                    final occ = table.guests[idx];
                    final isSelf =
                        occ.placeId != null && occ.placeId == guestA?.placeId;
                    final canPickForSwap =
                        canSwap && !isSelf && !occ.isWalkIn && occ.placeId != null;
                    final isPicked = canPickForSwap &&
                        _selectedSwapGuest?.placeId == occ.placeId;

                    return InkWell(
                      onTap: canPickForSwap
                          ? () => setState(() {
                                _selectedSwapGuest = occ;
                                _selectedSeatNumber = null;
                                _swapAction = SeatSwapAction.swap;
                              })
                          : null,
                      child: Container(
                        color: isPicked
                            ? CheckInHubPalette.gray50
                            : Colors.transparent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 28,
                              child: Text(
                                'G${occ.seatNumber}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: CheckInHubPalette.gray400,
                                  fontFeatures: CheckInHubPalette.tabularNums,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                occ.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: isPicked
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: isPicked
                                      ? CheckInHubPalette.gray900
                                      : CheckInHubPalette.gray800,
                                ),
                              ),
                            ),
                            if (isSelf) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: CheckInHubPalette.gray100,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'Đang đổi',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: CheckInHubPalette.gray600,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: occ.checkedIn
                                    ? CheckInHubPalette.emerald50
                                    : CheckInHubPalette.gray100,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                occ.checkedIn ? 'Đã đến' : 'Chưa đến',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                  color: occ.checkedIn
                                      ? CheckInHubPalette.emerald700
                                      : CheckInHubPalette.gray500,
                                ),
                              ),
                            ),
                            if (isPicked) ...[
                              const SizedBox(width: 6),
                              Container(
                                width: 16,
                                height: 16,
                                decoration: const BoxDecoration(
                                  color: CheckInHubPalette.gray900,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check_rounded,
                                  size: 11,
                                  color: CheckInHubPalette.white,
                                ),
                              ),
                            ],
                            if (readOnly &&
                                widget.canEditSeating &&
                                !occ.isWalkIn &&
                                occ.placeId != null) ...[
                              const SizedBox(width: 6),
                              InkWell(
                                borderRadius: BorderRadius.circular(6),
                                onTap: () => Navigator.of(context).pop(
                                  SeatRequestMoveGuestOutcome(occ.placeId!),
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: CheckInHubPalette.gray100,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'Đổi chỗ',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w500,
                                      color: CheckInHubPalette.gray800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (canSwap && guestA != null && guestB != null) ...[
          const SizedBox(height: 14),
          if (guestB.checkedIn)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: CheckInHubPalette.gray50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: CheckInHubPalette.gray200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Đổi chéo 2 ghế',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: CheckInHubPalette.gray900,
                    ),
                  ),
                  Text(
                    '${guestA.seatCode} ↔ G${guestB.seatNumber}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: CheckInHubPalette.gray500,
                      fontFeatures: CheckInHubPalette.tabularNums,
                    ),
                  ),
                ],
              ),
            )
          else ...[
            const Text(
              'CÁCH XỬ LÝ',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.5,
                color: CheckInHubPalette.gray400,
              ),
            ),
            const SizedBox(height: 8),
            _SwapRadioCard(
              selected: _swapAction == SeatSwapAction.swap,
              title: 'Đổi chéo chỗ',
              subtitle:
                  '${guestB.name} về ${widget.plan.tableById(guestA.tableId)?.name ?? ''} · ${guestA.seatCode}',
              onTap: () => setState(() => _swapAction = SeatSwapAction.swap),
            ),
            const SizedBox(height: 6),
            _SwapRadioCard(
              selected: _swapAction == SeatSwapAction.bump,
              title: 'Lấy ghế G${guestB.seatNumber} cho ${guestA.personName}',
              subtitle:
                  '${guestB.name} sẽ chờ xếp chỗ lại · ${guestA.seatCode} của ${guestA.personName} để trống',
              onTap: () => setState(() => _swapAction = SeatSwapAction.bump),
            ),
          ],
          if (dietNotes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.warning_amber_rounded,
                    size: 14,
                    color: CheckInHubPalette.amber700,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Ghi chú ăn uống: ${dietNotes.join(', ')} — nhớ báo phục vụ.',
                    style: const TextStyle(
                      fontSize: 11,
                      color: CheckInHubPalette.amber700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
        const SizedBox(height: 16),
        if (!readOnly)
          ElevatedButton(
            onPressed: !confirmEnabled
                ? null
                : () {
                    if (canSwap && guestA != null && guestB != null) {
                      Navigator.of(context).pop(
                        SeatSwapOrBumpOutcome(
                          table: table,
                          targetGuest: guestB,
                          action: guestB.checkedIn
                              ? SeatSwapAction.swap
                              : _swapAction,
                        ),
                      );
                    } else if (_selectedSeatNumber != null) {
                      Navigator.of(context).pop(
                        SeatAssignOutcome(
                          table: table,
                          seatNumber: _selectedSeatNumber!,
                          isMove: widget.mode == SeatSheetMode.move,
                        ),
                      );
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: CheckInHubPalette.gray900,
              foregroundColor: CheckInHubPalette.white,
              disabledBackgroundColor: CheckInHubPalette.gray300,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              confirmLabel,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          )
        else ...[
          if (table.isReserve && !table.isOpen && widget.canOpenReserve) ...[
            ElevatedButton(
              onPressed: () =>
                  Navigator.of(context).pop(SeatOpenReserveOutcome(table)),
              style: ElevatedButton.styleFrom(
                backgroundColor: CheckInHubPalette.emerald600,
                foregroundColor: CheckInHubPalette.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Mở bàn dự phòng',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
            ),
            if (widget.canEditSeating) const SizedBox(height: 10),
          ],
          if (widget.canEditSeating)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        Navigator.of(context).pop(SeatEditTableOutcome(table)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: CheckInHubPalette.gray800,
                      side: const BorderSide(color: CheckInHubPalette.gray200),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 15),
                    label: const Text(
                      'Sửa bàn',
                      style: TextStyle(fontSize: 12.5),
                    ),
                  ),
                ),
                if (table.assignedCount > 0 &&
                    widget.plan.tables.length > 1) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(context)
                          .pop(SeatMergeTableOutcome(table)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: CheckInHubPalette.gray800,
                        side: const BorderSide(
                          color: CheckInHubPalette.gray200,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.merge_type_rounded, size: 15),
                      label: const Text(
                        'Gộp bàn',
                        style: TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ),
                ],
                if (table.assignedCount == 0) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(context)
                          .pop(SeatDeleteTableOutcome(table)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: CheckInHubPalette.red700,
                        side: const BorderSide(color: CheckInHubPalette.red200),
                        backgroundColor: CheckInHubPalette.red50,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.delete_outline_rounded, size: 15),
                      label: const Text(
                        'Xóa bàn',
                        style: TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ),
                ],
              ],
            ),
        ],
      ],
    );
  }
}

class _SwapRadioCard extends StatelessWidget {
  const _SwapRadioCard({
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final bool selected;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color:
              selected ? CheckInHubPalette.gray50 : CheckInHubPalette.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? CheckInHubPalette.gray900
                : CheckInHubPalette.gray200,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 2),
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? CheckInHubPalette.gray900
                      : CheckInHubPalette.gray300,
                ),
              ),
              alignment: Alignment.center,
              child: selected
                  ? Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: CheckInHubPalette.gray900,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? CheckInHubPalette.gray900
                          : CheckInHubPalette.gray700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: CheckInHubPalette.gray500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TwoColWrap extends StatelessWidget {
  const _TwoColWrap({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += 2) {
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: i + 2 < children.length ? 8 : 0),
          child: Row(
            children: [
              Expanded(child: children[i]),
              const SizedBox(width: 8),
              Expanded(
                child: i + 1 < children.length
                    ? children[i + 1]
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}
