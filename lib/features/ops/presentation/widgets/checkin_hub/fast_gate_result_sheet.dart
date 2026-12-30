import 'package:flutter/material.dart';

import '../../../../../shared/ui/app_ui_components.dart';
import '../../../../../shared/ui/app_ui_tokens.dart';
import '../../../domain/ops_models.dart';
import 'checkin_hub_palette.dart';

enum FastGateAction {
  checkInAllAndContinue,
  scanNext,
  openDetail,
  stop,
}

/// High-contrast wedding entrance result card for Continuous / Fast Gate QR scanning.
Future<FastGateAction?> showFastGateResultSheet({
  required BuildContext context,
  required OpsSeatLookupResult? lookup,
  String? errorMessage,
  bool isOfflineMatch = false,
  required bool continuousMode,
}) {
  return showModalBottomSheet<FastGateAction>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _FastGateResultSheetBody(
      lookup: lookup,
      errorMessage: errorMessage,
      isOfflineMatch: isOfflineMatch,
      continuousMode: continuousMode,
    ),
  );
}

class _FastGateResultSheetBody extends StatelessWidget {
  const _FastGateResultSheetBody({
    required this.lookup,
    required this.errorMessage,
    required this.isOfflineMatch,
    required this.continuousMode,
  });

  final OpsSeatLookupResult? lookup;
  final String? errorMessage;
  final bool isOfflineMatch;
  final bool continuousMode;

  @override
  Widget build(BuildContext context) {
    final result = lookup;
    final pendingPlaces = result == null
        ? const <OpsLookupPlace>[]
        : result.places.where((p) => p.eligible && !p.checkedIn).toList();
    final checkedInCount = result == null
        ? 0
        : result.places.where((p) => p.checkedIn).length;
    final allAlreadyCheckedIn =
        result != null && result.places.isNotEmpty && pendingPlaces.isEmpty;

    final tableNames = result == null
        ? const <String>[]
        : result.places
            .map((p) => p.tableName?.trim() ?? '')
            .where((t) => t.isNotEmpty)
            .toSet()
            .toList();

    final Color bannerBg;
    final Color bannerBorder;
    final Color bannerFg;
    final IconData bannerIcon;
    final String bannerTitle;

    if (result == null) {
      bannerBg = CheckInHubPalette.red50;
      bannerBorder = CheckInHubPalette.red200;
      bannerFg = CheckInHubPalette.red700;
      bannerIcon = Icons.error_outline_rounded;
      bannerTitle = 'Không nhận diện được vé mời';
    } else if (allAlreadyCheckedIn) {
      bannerBg = CheckInHubPalette.amber50;
      bannerBorder = CheckInHubPalette.amber200;
      bannerFg = CheckInHubPalette.amber800;
      bannerIcon = Icons.warning_amber_rounded;
      bannerTitle = 'Nhóm này đã check-in đủ trước đó';
    } else {
      bannerBg = CheckInHubPalette.emerald50;
      bannerBorder = CheckInHubPalette.emerald200;
      bannerFg = CheckInHubPalette.emerald700;
      bannerIcon = Icons.verified_rounded;
      bannerTitle = isOfflineMatch
          ? 'Sẵn sàng đón khách (dữ liệu offline)'
          : 'Sẵn sàng đón khách';
    }

    return Container(
      decoration: const BoxDecoration(
        color: CheckInHubPalette.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: CheckInHubPalette.gray200,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: bannerBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: bannerBorder),
                ),
                child: Row(
                  children: [
                    Icon(bannerIcon, size: 20, color: bannerFg),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        bannerTitle,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: bannerFg,
                        ),
                      ),
                    ),
                    if (continuousMode)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: CheckInHubPalette.white,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: bannerBorder),
                        ),
                        child: Text(
                          'QUÉT LIÊN TỤC',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                            color: bannerFg,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (result == null) ...[
                Text(
                  errorMessage ??
                      'Mã QR không thuộc buổi tiệc hiện tại hoặc đã bị thu hồi.',
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: CheckInHubPalette.gray700,
                  ),
                ),
              ] else ...[
                Text(
                  result.recipientName,
                  style: editorialTextStyle(
                    context,
                    fontSize: 26,
                    fontWeight: FontWeight.w600,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: CheckInHubPalette.gray900,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.table_restaurant_rounded,
                            size: 15,
                            color: CheckInHubPalette.white,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            tableNames.isEmpty
                                ? 'Chưa xếp bàn'
                                : tableNames.join(' · '),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: CheckInHubPalette.white,
                              fontFeatures: AppUiTokens.tabularNums,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: CheckInHubPalette.gray100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$checkedInCount/${result.places.length} đã đến',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: CheckInHubPalette.gray800,
                          fontFeatures: AppUiTokens.tabularNums,
                        ),
                      ),
                    ),
                    if (result.places.any((p) => p.movedFromPlannedTable))
                      Container(
                        key: const Key('fast-gate-table-moved-pill'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFBFDBFE)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.compare_arrows_rounded,
                              size: 14,
                              color: Color(0xFF1D4ED8),
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                'Đổi từ ${result.places.where((p) => p.movedFromPlannedTable).map((p) => '${p.plannedTable} → ${p.tableName}').toSet().join(', ')}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1D4ED8),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                if (result.places.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final p in result.places)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: p.checkedIn
                                ? CheckInHubPalette.emerald50
                                : CheckInHubPalette.gray50,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: p.checkedIn
                                  ? CheckInHubPalette.emerald200
                                  : CheckInHubPalette.gray200,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                p.checkedIn
                                    ? Icons.check_circle_rounded
                                    : Icons.person_outline_rounded,
                                size: 13,
                                color: p.checkedIn
                                    ? CheckInHubPalette.emerald700
                                    : CheckInHubPalette.gray600,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  '${p.personName?.isNotEmpty == true ? p.personName : 'Khách #${p.position}'}'
                                  '${p.seatNumber != null ? ' · G${p.seatNumber}' : ''}',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: p.checkedIn
                                        ? CheckInHubPalette.emerald900
                                        : CheckInHubPalette.gray800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ],
              const SizedBox(height: 18),
              if (result != null && pendingPlaces.isNotEmpty)
                ElevatedButton.icon(
                  onPressed: () => Navigator.of(context)
                      .pop(FastGateAction.checkInAllAndContinue),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: CheckInHubPalette.emerald600,
                    foregroundColor: CheckInHubPalette.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 19),
                  label: Text(
                    continuousMode
                        ? 'Check-in ${pendingPlaces.length} khách & Quét tiếp'
                        : 'Check-in ngay (${pendingPlaces.length} khách)',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).pop(
                    continuousMode
                        ? FastGateAction.scanNext
                        : FastGateAction.stop,
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: CheckInHubPalette.gray900,
                    foregroundColor: CheckInHubPalette.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: Icon(
                    continuousMode
                        ? Icons.qr_code_scanner_rounded
                        : Icons.close_rounded,
                    size: 18,
                  ),
                  label: Text(
                    continuousMode ? 'Quét khách kế tiếp' : 'Đóng',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (result != null) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context)
                            .pop(FastGateAction.openDetail),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: CheckInHubPalette.gray800,
                          side:
                              const BorderSide(color: CheckInHubPalette.gray200),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Mở chi tiết / đổi bàn',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    if (continuousMode) const SizedBox(width: 8),
                  ],
                  if (continuousMode)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () =>
                            Navigator.of(context).pop(FastGateAction.stop),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: CheckInHubPalette.gray600,
                          side:
                              const BorderSide(color: CheckInHubPalette.gray200),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Dừng quét cổng',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
