import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../weddings/domain/wedding_models.dart';
import '../../../weddings/presentation/providers/wedding_providers.dart';
import '../../domain/ops_models.dart';
import '../providers/ops_providers.dart';

class OpsOwnerToolsSection extends ConsumerStatefulWidget {
  const OpsOwnerToolsSection({
    super.key,
    required this.weddingId,
    required this.reception,
    required this.access,
  });

  final String weddingId;
  final ReceptionSummary? reception;
  final WeddingAccess access;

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
      final preview = await ref.read(opsRepositoryProvider).getFinalizationPreview(
            weddingId: widget.weddingId,
            receptionId: rec.id,
          );
      if (!mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Kết thúc tiệc · ${preview.name}'),
          content: Text(
            'Sau khi kết thúc, dữ liệu buổi tiệc sẽ chuyển sang chế độ chỉ xem & đối soát.\n'
            '• Yêu cầu RSVP đang chờ: ${preview.pendingRsvpChangeRequests}\n'
            '• Khách vãng lai chờ xếp chỗ: ${preview.pendingArrivalRecords}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Xác nhận kết thúc'),
            ),
          ],
        ),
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

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: const Text('Mời Đồng tổ chức (Co-host)'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email đồng tổ chức',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ...assignable.map(
                  (entry) => CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: selectedPerms.contains(entry.$1),
                    title: Text(entry.$2),
                    onChanged: (v) {
                      setDialog(() {
                        if (v == true) {
                          selectedPerms.add(entry.$1);
                        } else {
                          selectedPerms.remove(entry.$1);
                        }
                      });
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Gửi lời mời'),
            ),
          ],
        ),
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
    final canApproveRsvp = widget.access.isOwner ||
        widget.access.isWeddingWide(WeddingPermissions.guestEdit);
    final requestsAsync = canApproveRsvp
        ? ref.watch(
            opsRsvpRequestsProvider(
              (weddingId: widget.weddingId, receptionId: widget.reception?.id),
            ),
          )
        : null;
    final summaryAsync = widget.access.isOwner && widget.reception != null
        ? ref.watch(
            opsPostReceptionSummaryProvider(
              (weddingId: widget.weddingId, receptionId: widget.reception!.id),
            ),
          )
        : null;
    final coHostsAsync = widget.access.isOwner
        ? ref.watch(opsCoHostsProvider(widget.weddingId))
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (requestsAsync != null)
          requestsAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (reqs) => Card(
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Yêu cầu RSVP / Thêm người chờ duyệt (${reqs.length})',
                      style: context.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    if (reqs.isEmpty)
                      Text(
                        'Không có yêu cầu nào đang chờ duyệt.',
                        style: context.textTheme.bodySmall,
                      )
                    else
                      ...reqs.map(
                        (r) => Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.xs),
                          child: Container(
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            decoration: BoxDecoration(
                              color: AppColors.brideSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${r.recipientName} · ${r.partySize} người (${r.reason})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (r.extraNames.isNotEmpty)
                                  Text(
                                    'Thành viên: ${r.extraNames.join(", ")}',
                                    style: context.textTheme.bodySmall,
                                  ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    FilledButton.tonal(
                                      onPressed: _busy
                                          ? null
                                          : () => _resolveRsvp(r, true),
                                      child: const Text('Duyệt'),
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    OutlinedButton(
                                      onPressed: _busy
                                          ? null
                                          : () => _resolveRsvp(r, false),
                                      child: const Text('Từ chối'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        if (summaryAsync != null)
          summaryAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (s) => Card(
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              color: AppColors.reserveSoft,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Đối soát bàn nhà hàng · ${s.receptionName}',
                      style: context.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Khách: Đã vào ${s.actualEnteredTotal} / Xác nhận ${s.rsvpConfirmedPlaces} / Mời ${s.invitedPlaces}',
                      style: context.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Bàn chính: ${s.configuredTables - s.reserveTables} · '
                      'Dự phòng đã mở: ${s.openCommittedReserveTables}/${s.committedReserveTables} · '
                      'Phát sinh ngoài dự phòng: ${s.extraEmergencyReserveTables}',
                      style: context.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (s.emergencyReasons.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      ...s.emergencyReasons.map(
                        (reason) => Text(
                          '• $reason',
                          style: context.textTheme.bodySmall?.copyWith(
                            color: AppColors.warning,
                          ),
                        ),
                      ),
                    ],
                    if (widget.reception != null &&
                        !widget.reception!.isFinalized) ...[
                      const SizedBox(height: AppSpacing.sm),
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _promptFinalizeReception,
                        icon: const Icon(Icons.flag_rounded),
                        label: const Text('Kết thúc tiệc & chốt đối soát'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        if (coHostsAsync != null)
          coHostsAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (members) => Card(
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Đồng tổ chức (${members.length})',
                            style: context.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: _busy ? null : _promptInviteCoHost,
                          icon: const Icon(Icons.person_add_alt_1_rounded,
                              size: 16),
                          label: const Text('Mời'),
                        ),
                      ],
                    ),
                    if (members.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'Chưa có đồng tổ chức nào.',
                          style: context.textTheme.bodySmall,
                        ),
                      )
                    else
                      ...members.map(
                        (m) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            m.fullName,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${m.email} · ${m.permissions.length} quyền',
                          ),
                          trailing: IconButton(
                            tooltip: 'Thu hồi quyền',
                            icon: const Icon(Icons.person_remove_outlined),
                            onPressed: _busy ? null : () => _revokeCoHost(m),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
