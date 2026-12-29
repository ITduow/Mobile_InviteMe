import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../shared/ui/app_ui_components.dart';
import '../../../../shared/ui/app_ui_tokens.dart';
import '../../../weddings/domain/wedding_models.dart';
import '../../../weddings/presentation/providers/wedding_providers.dart';
import '../../domain/ops_models.dart';
import '../providers/ops_providers.dart';

enum OpsOwnerToolsMode { all, overviewOnly, rsvpOnly, coHostsOnly }

class OpsOwnerToolsSection extends ConsumerStatefulWidget {
  const OpsOwnerToolsSection({
    super.key,
    required this.weddingId,
    required this.reception,
    required this.access,
    this.mode = OpsOwnerToolsMode.all,
  });

  final String weddingId;
  final ReceptionSummary? reception;
  final WeddingAccess access;
  final OpsOwnerToolsMode mode;

  @override
  ConsumerState<OpsOwnerToolsSection> createState() =>
      _OpsOwnerToolsSectionState();
}

class _OpsOwnerToolsSectionState extends ConsumerState<OpsOwnerToolsSection> {
  bool _busy = false;

  Future<void> _resolveRsvp(OpsRsvpChangeRequest req, bool approve) async {
    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).resolveRsvpRequest(
            weddingId: widget.weddingId,
            receptionId: widget.reception?.id,
            requestId: req.id,
            approve: approve,
          );
      ref.invalidate(
        opsRsvpRequestsProvider(
          (weddingId: widget.weddingId, receptionId: widget.reception?.id),
        ),
      );
      if (mounted) {
        context.showSnackBar(
          approve
              ? 'Đã duyệt yêu cầu của ${req.recipientName}.'
              : 'Đã từ chối yêu cầu của ${req.recipientName}.',
        );
      }
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _promptFinalizeReception() async {
    final rec = widget.reception;
    if (rec == null) return;
    setState(() => _busy = true);
    try {
      final preview =
          await ref.read(opsRepositoryProvider).getFinalizationPreview(
                weddingId: widget.weddingId,
                receptionId: rec.id,
              );
      if (!mounted) return;
      final ok = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) {
          final ui = ctx.ui;
          return UiBottomSheetShell(
            title: 'Chốt sổ tiệc · ${preview.name}',
            subtitle:
                'Sau khi chốt sổ, dữ liệu buổi tiệc chuyển sang chế độ đối soát chỉ xem.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                UiStatGrid(
                  stats: [
                    (
                      value: '${preview.pendingRsvpChangeRequests}',
                      label: 'RSVP chờ duyệt',
                      valueColor: ui.amberSolid,
                    ),
                    (
                      value: '${preview.pendingArrivalRecords}',
                      label: 'Vãng lai chờ bàn',
                      valueColor: ui.amberSolid,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                UiPrimaryButton(
                  label: 'Xác nhận kết thúc & chốt sổ',
                  onPressed: () => Navigator.of(ctx).pop(true),
                ),
              ],
            ),
          );
        },
      );
      if (ok != true) return;
      await ref.read(opsRepositoryProvider).finalizeReception(
            weddingId: widget.weddingId,
            receptionId: rec.id,
            expectedVersion: preview.version,
          );
      ref.invalidate(receptionsListProvider(widget.weddingId));
      ref.invalidate(
        opsPostReceptionSummaryProvider(
          (weddingId: widget.weddingId, receptionId: rec.id),
        ),
      );
      if (mounted) {
        context.showSnackBar('Đã kết thúc buổi tiệc ${rec.name}.');
      }
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _promptInviteCoHost() async {
    final emailCtrl = TextEditingController();
    final selectedPerms = <String>{
      WeddingPermissions.checkinManage,
      WeddingPermissions.seatingView,
    };
    const assignable = [
      (WeddingPermissions.checkinManage, 'Check-in & Vãng lai'),
      (WeddingPermissions.seatingView, 'Xem sơ đồ chỗ ngồi'),
      (WeddingPermissions.seatingEdit, 'Chỉnh sửa sơ đồ'),
      (WeddingPermissions.giftRecord, 'Ghi phong bì (ẩn tổng)'),
      (WeddingPermissions.rsvpView, 'Xem RSVP'),
      (WeddingPermissions.guestView, 'Xem khách mời'),
    ];

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheet) {
          final ui = context.ui;
          return UiBottomSheetShell(
            title: 'Mời Đồng tổ chức (Co-host)',
            subtitle: 'Chọn quyền phụ trách cụ thể cho từng thành viên hỗ trợ.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email đồng tổ chức',
                    hintText: 'cohost@example.com',
                  ),
                ),
                const SizedBox(height: 12),
                UiSectionCard(
                  child: Column(
                    children: [
                      for (var i = 0; i < assignable.length; i++) ...[
                        if (i > 0) Divider(height: 1, color: ui.divider),
                        CheckboxListTile(
                          dense: true,
                          activeColor: ui.ctaBg,
                          checkColor: ui.ctaFg,
                          value: selectedPerms.contains(assignable[i].$1),
                          title: Text(
                            assignable[i].$2,
                            style: TextStyle(
                              fontSize: 13,
                              color: ui.textPrimary,
                            ),
                          ),
                          onChanged: (v) {
                            setSheet(() {
                              if (v == true) {
                                selectedPerms.add(assignable[i].$1);
                              } else {
                                selectedPerms.remove(assignable[i].$1);
                              }
                            });
                          },
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                UiPrimaryButton(
                  label: 'Gửi lời mời',
                  onPressed: () => Navigator.of(ctx).pop(true),
                ),
              ],
            ),
          );
        },
      ),
    );
    final email = emailCtrl.text.trim();
    emailCtrl.dispose();
    if (ok != true || email.isEmpty || selectedPerms.isEmpty) return;

    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).inviteCoHost(
            weddingId: widget.weddingId,
            email: email,
            permissions: selectedPerms.toList(),
          );
      ref.invalidate(opsCoHostsProvider(widget.weddingId));
      if (mounted) {
        context.showSnackBar('Đã gửi lời mời đồng tổ chức tới $email.');
      }
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _revokeCoHost(OpsCoHostMember member) async {
    setState(() => _busy = true);
    try {
      await ref.read(opsRepositoryProvider).revokeCoHost(
            weddingId: widget.weddingId,
            coHostUserId: member.userId,
          );
      ref.invalidate(opsCoHostsProvider(widget.weddingId));
      if (mounted) {
        context.showSnackBar('Đã thu hồi quyền của ${member.fullName}.');
      }
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final showRsvp = widget.mode == OpsOwnerToolsMode.all ||
        widget.mode == OpsOwnerToolsMode.rsvpOnly;
    final showOverview = widget.mode == OpsOwnerToolsMode.all ||
        widget.mode == OpsOwnerToolsMode.overviewOnly;
    final showCoHosts = widget.mode == OpsOwnerToolsMode.all ||
        widget.mode == OpsOwnerToolsMode.coHostsOnly;

    final canApproveRsvp = showRsvp &&
        (widget.access.isOwner ||
            widget.access.isWeddingWide(WeddingPermissions.guestEdit));
    final requestsAsync = canApproveRsvp
        ? ref.watch(
            opsRsvpRequestsProvider(
              (weddingId: widget.weddingId, receptionId: widget.reception?.id),
            ),
          )
        : null;
    final summaryAsync = showOverview &&
            widget.access.isOwner &&
            widget.reception != null
        ? ref.watch(
            opsPostReceptionSummaryProvider(
              (weddingId: widget.weddingId, receptionId: widget.reception!.id),
            ),
          )
        : null;
    final coHostsAsync = showCoHosts && widget.access.isOwner
        ? ref.watch(opsCoHostsProvider(widget.weddingId))
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (requestsAsync != null)
          requestsAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (reqs) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  UiSectionHeading(
                    'Yêu cầu RSVP thêm người chờ duyệt (${reqs.length})',
                  ),
                  const SizedBox(height: 8),
                  UiSectionCard(
                    child: reqs.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(16),
                            child: Center(
                              child: Text(
                                'Không có yêu cầu nào đang chờ duyệt.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: ui.textMuted,
                                ),
                              ),
                            ),
                          )
                        : Column(
                            children: [
                              for (var i = 0; i < reqs.length; i++) ...[
                                if (i > 0)
                                  Divider(height: 1, color: ui.divider),
                                Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              reqs[i].recipientName,
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: ui.textPrimary,
                                              ),
                                            ),
                                          ),
                                          UiStatusPill(
                                            text: '${reqs[i].partySize} người',
                                            background: ui.amberBg,
                                            foreground: ui.amberText,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        reqs[i].extraNames.isNotEmpty
                                            ? 'Thành viên thêm: ${reqs[i].extraNames.join(", ")}'
                                            : reqs[i].reason,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: ui.textMuted,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: OutlinedButton(
                                              onPressed: _busy
                                                  ? null
                                                  : () => _resolveRsvp(
                                                        reqs[i],
                                                        false,
                                                      ),
                                              child: const Text('Từ chối'),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: UiPrimaryButton(
                                              label: 'Duyệt',
                                              compact: true,
                                              onPressed: _busy
                                                  ? null
                                                  : () => _resolveRsvp(
                                                        reqs[i],
                                                        true,
                                                      ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
        if (summaryAsync != null)
          summaryAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (s) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const UiSectionHeading('Đối soát bàn tiệc & Chốt sổ'),
                  const SizedBox(height: 8),
                  UiStatGrid(
                    stats: [
                      (
                        value: '${s.actualEnteredTotal}',
                        label: 'Thực đến',
                        valueColor: ui.emeraldSolid,
                      ),
                      (
                        value: '${s.rsvpConfirmedPlaces}',
                        label: 'Xác nhận RSVP',
                        valueColor: ui.blueText,
                      ),
                      (
                        value: '${s.openReserveTables}/${s.reserveTables}',
                        label: 'DP đã mở',
                        valueColor: ui.amberSolid,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  UiSectionCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _SummaryLine(
                          label: 'Tổng suất mời',
                          value: '${s.invitedPlaces} khách',
                        ),
                        const SizedBox(height: 6),
                        _SummaryLine(
                          label: 'Bàn chính cấu hình',
                          value: '${s.configuredTables} bàn',
                        ),
                        const SizedBox(height: 6),
                        _SummaryLine(
                          label: 'Dự phòng đặt trước đã mở',
                          value: '${s.openReserveTables}/${s.reserveTables} bàn',
                        ),
                        if (s.extraEmergencyReserveTables > 0) ...[
                          const SizedBox(height: 6),
                          _SummaryLine(
                            label: 'Bàn phát sinh khẩn cấp',
                            value: '${s.extraEmergencyReserveTables} bàn',
                            highlight: ui.amberText,
                          ),
                          for (final reason in s.emergencyReasons)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                '• $reason',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: ui.amberText,
                                ),
                              ),
                            ),
                        ],
                        if (widget.reception != null &&
                            !widget.reception!.isFinalized) ...[
                          const SizedBox(height: 14),
                          UiPrimaryButton(
                            label: 'Xem trước & Chốt sổ tiệc',
                            icon: Icons.flag_outlined,
                            onPressed:
                                _busy ? null : _promptFinalizeReception,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (coHostsAsync != null)
          coHostsAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (members) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  UiSectionHeading('Đội ngũ Đồng tổ chức (${members.length})'),
                  const SizedBox(height: 8),
                  UiSectionCard(
                    child: members.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(16),
                            child: Center(
                              child: Text(
                                'Chưa có đồng tổ chức nào.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: ui.textMuted,
                                ),
                              ),
                            ),
                          )
                        : Column(
                            children: [
                              for (var i = 0; i < members.length; i++) ...[
                                if (i > 0)
                                  Divider(height: 1, color: ui.divider),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 11,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              members[i].fullName.isNotEmpty
                                                  ? members[i].fullName
                                                  : members[i].email,
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w500,
                                                color: ui.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              members[i].permissions.join(' · '),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: ui.textMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Thu hồi quyền',
                                        onPressed: _busy
                                            ? null
                                            : () => _revokeCoHost(members[i]),
                                        icon: Icon(
                                          Icons.person_remove_outlined,
                                          size: 18,
                                          color: ui.redText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                  ),
                  const SizedBox(height: 10),
                  UiDashedActionButton(
                    icon: Icons.person_add_alt_1_outlined,
                    label: '+ Mời Đồng tổ chức',
                    onPressed: _busy ? null : _promptInviteCoHost,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    required this.label,
    required this.value,
    this.highlight,
  });

  final String label;
  final String value;
  final Color? highlight;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 12.5, color: ui.textSecondary),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: highlight ?? ui.textPrimary,
            fontFeatures: AppUiTokens.tabularNums,
          ),
        ),
      ],
    );
  }
}
