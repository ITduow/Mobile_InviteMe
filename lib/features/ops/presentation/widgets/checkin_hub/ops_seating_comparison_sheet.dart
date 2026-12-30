import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/error/app_failure.dart';
import '../../../../../core/utils/extensions/context_extensions.dart';
import '../../../../../shared/ui/app_ui_components.dart';
import '../../../../../shared/ui/app_ui_tokens.dart';
import '../../../../../shared/widgets/async_value_widget.dart';
import '../../../domain/ops_models.dart';
import '../../providers/ops_providers.dart';
import 'ops_seating_comparison_map.dart';

/// Mobile bottom sheet showing Sơ đồ dự kiến (Gợi ý) ↔ Sơ đồ chính thức (Thực tế)
/// comparison KPIs, per-table status, and guest seat changes.
class OpsSeatingComparisonSheet extends ConsumerStatefulWidget {
  const OpsSeatingComparisonSheet({
    super.key,
    required this.weddingId,
    this.receptionId,
    required this.canCaptureBaseline,
  });

  final String weddingId;
  final String? receptionId;
  final bool canCaptureBaseline;

  @override
  ConsumerState<OpsSeatingComparisonSheet> createState() =>
      _OpsSeatingComparisonSheetState();
}

class _OpsSeatingComparisonSheetState
    extends ConsumerState<OpsSeatingComparisonSheet> {
  String _filter = 'CHANGES';
  bool _capturing = false;
  bool? _showMapOverride;

  Future<void> _captureBaseline({bool confirmOverwrite = false}) async {
    if (_capturing) return;
    setState(() => _capturing = true);
    try {
      await ref.read(opsRepositoryProvider).captureSeatingBaseline(
            weddingId: widget.weddingId,
            receptionId: widget.receptionId,
            confirmOverwrite: confirmOverwrite,
          );
      final key = (weddingId: widget.weddingId, receptionId: widget.receptionId);
      ref.invalidate(opsSeatingPlanProvider(key));
      ref.invalidate(opsSeatingBaselineProvider(key));
      ref.invalidate(opsSeatingComparisonProvider(key));
      if (mounted) {
        context.showSnackBar(
          'Đã chốt mốc Sơ đồ dự kiến (Gợi ý) để đối chiếu với thực tế.',
        );
      }
    } on AppFailure catch (f) {
      if (mounted) {
        if (f.code == 'SEATING_BASELINE_ALREADY_CAPTURED' && !confirmOverwrite) {
          final ok = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Chụp lại mốc Sơ đồ dự kiến?'),
              content: const Text(
                'Tiệc đã có khách check-in. Nếu xác nhận, sơ đồ hiện tại sẽ trở thành mốc dự kiến mới.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text('Hủy'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: const Text('Ghi đè mốc'),
                ),
              ],
            ),
          );
          if (ok == true && mounted) {
            setState(() => _capturing = false);
            await _captureBaseline(confirmOverwrite: true);
            return;
          }
        } else {
          context.showSnackBar(f.message, isError: true);
        }
      }
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  List<OpsSeatingGuestComparison> _applyFilter(
    List<OpsSeatingGuestComparison> guests,
  ) {
    return guests.where((g) {
      return switch (_filter) {
        'CHANGES' => g.changeKind != 'UNCHANGED',
        'ALL' => true,
        _ => g.changeKind == _filter,
      };
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final key = (weddingId: widget.weddingId, receptionId: widget.receptionId);
    final asyncComp = ref.watch(opsSeatingComparisonProvider(key));
    final officialPlan = ref.watch(opsSeatingPlanProvider(key)).value;
    final baselineSnap = ref.watch(opsSeatingBaselineProvider(key)).value;
    final ui = context.ui;

    return UiBottomSheetShell(
      title: 'Đối chiếu Dự kiến ↔ Chính thức',
      subtitle: 'So sánh sơ đồ gợi ý ban đầu với chỗ ngồi thực tế trong tiệc.',
      child: AsyncValueWidget<OpsSeatingComparison>(
        value: asyncComp,
        onRetry: () => ref.invalidate(opsSeatingComparisonProvider(key)),
        data: (comp) {
          final s = comp.summary;
          if (!s.hasBaseline) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: ui.surfaceMuted,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: ui.border),
                  ),
                  child: Text(
                    'Chưa có bản chụp Sơ đồ dự kiến ban đầu. Hệ thống sẽ tự động chụp khi bấm "Bắt đầu đón khách", hoặc bạn có thể chốt mốc ngay bây giờ.',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: ui.textSecondary,
                    ),
                  ),
                ),
                if (widget.canCaptureBaseline) ...[
                  const SizedBox(height: 14),
                  UiPrimaryButton(
                    key: const Key('mobile-capture-baseline-btn'),
                    label: 'Chốt mốc Sơ đồ dự kiến ngay',
                    icon: Icons.camera_alt_outlined,
                    tone: UiButtonTone.brand,
                    loading: _capturing,
                    onPressed: () => _captureBaseline(),
                  ),
                ],
              ],
            );
          }

          final filtered = _applyFilter(comp.guests);
          final hasMapData =
              comp.tables.isNotEmpty || (officialPlan?.tables.isNotEmpty ?? false);
          final showMap = _showMapOverride ?? hasMapData;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 2x2 KPI grid
              Row(
                children: [
                  Expanded(
                    child: _ComparisonKpiTile(
                      label: 'Đúng dự kiến',
                      value: s.adherenceRate != null
                          ? '${s.adherenceRate!.toStringAsFixed(1)}%'
                          : '—',
                      sub: '${s.stayedAtPlannedTableCount}/${s.plannedSeatedCount} khách',
                      accent: ui.emeraldText,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ComparisonKpiTile(
                      label: 'Đã đổi bàn',
                      value: '${s.movedTableCount}',
                      sub: 'Chuyển / gộp bàn',
                      accent: ui.blueText,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _ComparisonKpiTile(
                      label: 'Phát sinh mới',
                      value: '+${s.newlySeatedCount}',
                      sub: 'Tổng: ${s.officialSeatedCount} chỗ',
                      accent: ui.amberText,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ComparisonKpiTile(
                      label: 'Bàn thực tế',
                      value: '${s.officialActiveTables}/${s.plannedActiveTables}',
                      sub: 'Mở +${s.openedReserveTables} · Gộp -${s.mergedEmptyTables}',
                      accent: ui.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // View mode switcher: Sơ đồ | Danh sách
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      key: const Key('mobile-comp-tab-map'),
                      label: const Center(
                        child: Text(
                          'Sơ đồ đối chiếu',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                      selected: showMap,
                      onSelected: (_) => setState(() => _showMapOverride = true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      key: const Key('mobile-comp-tab-list'),
                      label: Center(
                        child: Text(
                          'Danh sách (${comp.guests.length})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      selected: !showMap,
                      onSelected: (_) => setState(() => _showMapOverride = false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (showMap)
                OpsSeatingComparisonMap(
                  comparison: comp,
                  officialPlan: officialPlan,
                  baselineSnapshot: baselineSnap,
                )
              else ...[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final entry in const [
                        ('CHANGES', 'Có thay đổi'),
                        ('MOVED_TABLE', 'Đổi bàn'),
                        ('ADDED_NEW', 'Phát sinh'),
                        ('REMOVED_OR_RELEASED', 'Rời ghế'),
                        ('ALL', 'Tất cả'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            key: Key('mobile-comp-filter-${entry.$1}'),
                            label: Text(
                              entry.$2,
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            selected: _filter == entry.$1,
                            onSelected: (_) => setState(() => _filter = entry.$1),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (filtered.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Text(
                      'Không có biến động nào trong mục này.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: ui.textMuted),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) =>
                          Divider(height: 1, color: ui.divider),
                      itemBuilder: (context, idx) {
                        final g = filtered[idx];
                        final badge = _changeLabel(g);
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      g.displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: ui.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _seatTransitionText(g),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: ui.textMuted,
                                        fontFeatures: AppUiTokens.tabularNums,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              UiStatusPill(
                                text: badge.$1,
                                background: badge.$2,
                                foreground: badge.$3,
                                roundedFull: true,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
              if (widget.canCaptureBaseline) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _capturing ? null : () => _captureBaseline(),
                  icon: const Icon(Icons.camera_alt_outlined, size: 15),
                  label: Text(
                    _capturing ? 'Đang cập nhật mốc...' : 'Chụp lại mốc dự kiến',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  String _seatTransitionText(OpsSeatingGuestComparison g) {
    final from = g.plannedTableName != null
        ? '${g.plannedTableName}${g.plannedSeatNumber != null ? ' · G${g.plannedSeatNumber}' : ''}'
        : 'Chưa xếp';
    final to = g.officialTableName != null
        ? '${g.officialTableName}${g.officialSeatNumber != null ? ' · G${g.officialSeatNumber}' : ''}'
        : 'Đã rời ghế';
    if (g.changeKind == 'MOVED_TABLE') return 'Dự kiến $from → Chính thức $to';
    if (g.changeKind == 'ADDED_NEW') return 'Chính thức: $to';
    if (g.changeKind == 'REMOVED_OR_RELEASED') return 'Dự kiến: $from · Đã trả ghế';
    return 'Giữ nguyên $to';
  }

  (String, Color, Color) _changeLabel(OpsSeatingGuestComparison g) {
    final ui = context.ui;
    return switch (g.changeKind) {
      'MOVED_TABLE' => ('Đổi bàn', ui.blueBg, ui.blueText),
      'ADDED_NEW' => (
          g.isWalkIn ? 'Vãng lai' : 'Mới xếp',
          ui.amberBg,
          ui.amberText,
        ),
      'REMOVED_OR_RELEASED' => ('Rời ghế', ui.redBg, ui.redText),
      _ => ('Đúng bàn', ui.emeraldBg, ui.emeraldText),
    };
  }
}

class _ComparisonKpiTile extends StatelessWidget {
  const _ComparisonKpiTile({
    required this.label,
    required this.value,
    required this.sub,
    required this.accent,
  });

  final String label;
  final String value;
  final String sub;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: ui.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ui.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11, color: ui.textMuted),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: accent,
              fontFeatures: AppUiTokens.tabularNums,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10.5, color: ui.textSecondary),
          ),
        ],
      ),
    );
  }
}
