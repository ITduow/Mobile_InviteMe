import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/offline/offline_queue_service.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme_mode_provider.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../shared/ui/app_ui_components.dart';
import '../../../../shared/ui/app_ui_tokens.dart';
import '../../../../shared/ui/inviteme_brand_logo.dart';
import '../../../../shared/widgets/async_value_widget.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../guest/domain/entities/guest_models.dart';
import '../../../ops/domain/ops_models.dart';
import '../../../ops/presentation/providers/ops_providers.dart';
import '../../domain/wedding_models.dart';
import '../providers/wedding_providers.dart';

class WeddingListScreen extends ConsumerWidget {
  const WeddingListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider).valueOrNull;
    final weddingsAsync = ref.watch(weddingsListProvider);
    final queue = ref.watch(offlineQueueProvider);
    final ui = context.ui;

    final initials = (session != null && session.user.fullName.isNotEmpty)
        ? session.user.fullName[0].toUpperCase()
        : (session != null && session.user.email.isNotEmpty)
            ? session.user.email[0].toUpperCase()
            : 'U';

    return Scaffold(
      backgroundColor: ui.bg,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UiStickyHeader(
            kicker: 'Không gian điều hành',
            title: 'Đám cưới của bạn',
            leading: const InviteMeBrandLogo(
              size: BrandLogoSize.sm,
              markOnly: true,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _HeaderIconBtn(
                  tooltip: 'Ví thiệp khách mời',
                  icon: Icons.qr_code_2_rounded,
                  onTap: () => context.push(RoutePaths.guestWallet),
                ),
                const SizedBox(width: 6),
                _HeaderIconBtn(
                  tooltip: 'Nhận lời mời Co-host',
                  icon: Icons.mark_email_read_outlined,
                  onTap: () => _showAcceptCoHostSheet(context, ref),
                ),
                const SizedBox(width: 6),
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => _showSettingsSheet(context, ref),
                  child: Tooltip(
                    message: 'Cài đặt & Hồ sơ',
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: ui.ctaBg,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initials,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: ui.ctaFg,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            bottom: session != null
                ? Row(
                    children: [
                      Expanded(
                        child: Text(
                          session.user.fullName.isNotEmpty
                              ? '${session.user.fullName} · ${session.user.email}'
                              : session.user.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: ui.textMuted),
                        ),
                      ),
                      if (queue.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        UiStatusPill(
                          text: '${queue.length} offline',
                          background: ui.amberBg,
                          foreground: ui.amberText,
                          borderColor: ui.amberBorder,
                          roundedFull: true,
                        ),
                      ],
                    ],
                  )
                : null,
          ),
          Expanded(
            child: AsyncValueWidget<List<WeddingSummary>>(
              value: weddingsAsync,
              onRetry: () => ref.invalidate(weddingsListProvider),
              data: (weddings) {
                if (weddings.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 320),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: ui.surfaceSubtle,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                Icons.celebration_outlined,
                                color: ui.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Chưa có đám cưới nào',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: ui.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Tạo đám cưới trên Web InviteMe hoặc nhận lời mời Đồng tổ chức từ Cô dâu / Chú rể.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: ui.textMuted,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                OutlinedButton(
                                  onPressed: () =>
                                      ref.invalidate(weddingsListProvider),
                                  child: const Text('Tải lại'),
                                ),
                                const SizedBox(width: 8),
                                UiPrimaryButton(
                                  label: 'Nhận lời mời',
                                  compact: true,
                                  onPressed: () =>
                                      _showAcceptCoHostSheet(context, ref),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(weddingsListProvider);
                    await ref.read(weddingsListProvider.future);
                  },
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      UiSectionHeading(
                        'Danh sách tiệc (${weddings.length})',
                      ),
                      const SizedBox(height: 10),
                      UiSectionCard(
                        child: Column(
                          children: [
                            for (var i = 0; i < weddings.length; i++) ...[
                              if (i > 0)
                                Divider(height: 1, color: ui.divider),
                              _WeddingRow(
                                wedding: weddings[i],
                                onTap: () => context.push(
                                  RoutePaths.weddingOpsPath(weddings[i].id),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      UiDashedActionButton(
                        icon: Icons.mark_email_read_outlined,
                        label: '+ Nhập mã lời mời Đồng tổ chức',
                        onPressed: () => _showAcceptCoHostSheet(context, ref),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAcceptCoHostSheet(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final ctrl = TextEditingController();
    OpsCoHostInvitation? preview;
    String? errorText;
    var busy = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheet) {
          final ui = context.ui;
          return UiBottomSheetShell(
            title: 'Nhận lời mời Đồng tổ chức',
            subtitle: 'Dán link hoặc mã lời mời Co-host từ email của Chủ tiệc.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: ctrl,
                  decoration: const InputDecoration(
                    labelText: 'Link hoặc mã lời mời',
                    hintText: 'https://inviteme.vn/co-host/...',
                  ),
                ),
                if (errorText != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    errorText!,
                    style: TextStyle(fontSize: 12, color: ui.redText),
                  ),
                ],
                if (preview != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: ui.surfaceMuted,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: ui.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          preview!.weddingTitle,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: ui.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Quyền được cấp: ${preview!.permissions.join(", ")}',
                          style: TextStyle(fontSize: 12, color: ui.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                if (preview == null)
                  UiPrimaryButton(
                    label: 'Kiểm tra lời mời',
                    loading: busy,
                    onPressed: () async {
                      final token =
                          GuestInvitationTokenParser.extractToken(ctrl.text);
                      if (token == null || token.isEmpty) {
                        setSheet(
                          () => errorText = 'Hãy dán mã hoặc link hợp lệ.',
                        );
                        return;
                      }
                      setSheet(() {
                        busy = true;
                        errorText = null;
                      });
                      try {
                        final info = await ref
                            .read(opsRepositoryProvider)
                            .previewCoHostInvitation(token);
                        setSheet(() {
                          preview = info;
                          busy = false;
                        });
                      } on AppFailure catch (f) {
                        setSheet(() {
                          errorText = f.message;
                          busy = false;
                        });
                      }
                    },
                  )
                else
                  UiPrimaryButton(
                    label: 'Chấp nhận tham gia',
                    loading: busy,
                    onPressed: () async {
                      final token =
                          GuestInvitationTokenParser.extractToken(ctrl.text)!;
                      setSheet(() {
                        busy = true;
                        errorText = null;
                      });
                      try {
                        await ref
                            .read(opsRepositoryProvider)
                            .acceptCoHostInvitation(token);
                        ref.invalidate(weddingsListProvider);
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        if (context.mounted) {
                          context.showSnackBar(
                            'Đã tham gia đồng tổ chức đám cưới!',
                          );
                        }
                      } on AppFailure catch (f) {
                        setSheet(() {
                          errorText = f.message;
                          busy = false;
                        });
                      }
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
    ctrl.dispose();
  }

  Future<void> _showSettingsSheet(BuildContext context, WidgetRef ref) async {
    final session = ref.read(authSessionProvider).valueOrNull;
    final nameController = TextEditingController(
      text: session?.user.fullName ?? '',
    );
    var savingName = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Consumer(
        builder: (context, sheetRef, _) {
          final mode = sheetRef.watch(themeModeProvider);
          final queue = sheetRef.watch(offlineQueueProvider);
          final ui = context.ui;

          return StatefulBuilder(
            builder: (context, setSheet) => UiBottomSheetShell(
              title: 'Cài đặt & Hồ sơ cá nhân',
              subtitle: session?.user.email,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (session != null) ...[
                    Text(
                      'Tên hiển thị',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: ui.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: nameController,
                            decoration: const InputDecoration(
                              hintText: 'Nhập tên hiển thị',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        UiPrimaryButton(
                          label: 'Lưu',
                          compact: true,
                          loading: savingName,
                          onPressed: () async {
                            final next = nameController.text.trim();
                            if (next.isEmpty) return;
                            setSheet(() => savingName = true);
                            try {
                              await sheetRef
                                  .read(authSessionProvider.notifier)
                                  .updateDisplayName(next);
                              if (context.mounted) {
                                context.showSnackBar(
                                  'Đã cập nhật tên hiển thị!',
                                );
                              }
                            } on AppFailure catch (f) {
                              if (context.mounted) {
                                context.showSnackBar(
                                  f.message,
                                  isError: true,
                                );
                              }
                            } finally {
                              if (context.mounted) {
                                setSheet(() => savingName = false);
                              }
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                  ],
                  Text(
                    'Giao diện (Sáng / Tối)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: ui.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  UiSegmentedControl<ThemeMode>(
                    selected: mode,
                    items: const [
                      (value: ThemeMode.system, label: 'Hệ thống'),
                      (value: ThemeMode.light, label: 'Sáng'),
                      (value: ThemeMode.dark, label: 'Tối'),
                    ],
                    onChanged: (next) =>
                        sheetRef.read(themeModeProvider.notifier).setMode(next),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: ui.surfaceMuted,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: ui.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            queue.isEmpty
                                ? 'Hàng đợi thao tác offline đang trống.'
                                : 'Đang lưu ${queue.length} thao tác chờ đồng bộ.',
                            style: TextStyle(fontSize: 12, color: ui.textMuted),
                          ),
                        ),
                        if (queue.isNotEmpty)
                          TextButton(
                            onPressed: () async {
                              await sheetRef
                                  .read(offlineQueueProvider.notifier)
                                  .clear();
                              if (context.mounted) {
                                context.showSnackBar(
                                  'Đã xóa toàn bộ hàng đợi offline.',
                                );
                              }
                            },
                            child: const Text('Xóa'),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(sheetCtx).pop();
                      ref.read(authSessionProvider.notifier).logout();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: ui.redText,
                      side: BorderSide(color: ui.redBorder),
                      backgroundColor: ui.redBg,
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.logout_rounded, size: 17),
                    label: const Text('Đăng xuất'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    nameController.dispose();
  }
}

class _HeaderIconBtn extends StatelessWidget {
  const _HeaderIconBtn({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: ui.surfaceMuted,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: ui.border),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 18, color: ui.textPrimary),
        ),
      ),
    );
  }
}

class _WeddingRow extends StatelessWidget {
  const _WeddingRow({
    required this.wedding,
    required this.onTap,
  });

  final WeddingSummary wedding;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final metaParts = [
      if (wedding.venueName != null && wedding.venueName!.isNotEmpty)
        wedding.venueName!,
      if (wedding.mainEventAt != null && wedding.mainEventAt!.isNotEmpty)
        wedding.mainEventAt!.split('T').first,
    ];

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          wedding.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: ui.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      UiStatusPill(
                        text: wedding.isOwner ? 'Chủ tiệc' : 'Đồng tổ chức',
                        background:
                            wedding.isOwner ? ui.ctaBg : ui.blueBg,
                        foreground:
                            wedding.isOwner ? ui.ctaFg : ui.blueText,
                        roundedFull: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    metaParts.isEmpty
                        ? 'Chạm để mở bảng vận hành tiệc'
                        : metaParts.join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: ui.textMuted,
                      fontFeatures: AppUiTokens.tabularNums,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, size: 18, color: ui.textMuted),
          ],
        ),
      ),
    );
  }
}
