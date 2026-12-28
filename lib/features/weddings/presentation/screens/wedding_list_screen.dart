import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/offline/offline_queue_service.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/theme_mode_provider.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Không gian điều hành tiệc'),
        actions: [
          IconButton(
            tooltip: 'Nhận lời mời Co-host',
            icon: const Icon(Icons.mark_email_read_outlined),
            onPressed: () => _showAcceptCoHostDialog(context, ref),
          ),
          IconButton(
            tooltip: 'Ví thiệp khách mời',
            icon: const Icon(Icons.qr_code_2_rounded),
            onPressed: () => context.push(RoutePaths.guestWallet),
          ),
          IconButton(
            tooltip: 'Cài đặt & Hồ sơ',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _showSettingsSheet(context, ref),
          ),
          IconButton(
            tooltip: 'Đăng xuất',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => ref.read(authSessionProvider.notifier).logout(),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (session != null)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              color: AppColors.brideSoft,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    child: Text(
                      (session.user.fullName.isNotEmpty
                              ? session.user.fullName[0]
                              : session.user.email[0])
                          .toUpperCase(),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          session.user.fullName.isNotEmpty
                              ? session.user.fullName
                              : session.user.email,
                          style: context.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Chủ tiệc & Đồng tổ chức dùng chung không gian vận hành trực tiếp.',
                          style: context.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: AsyncValueWidget<List<WeddingSummary>>(
              value: weddingsAsync,
              onRetry: () => ref.invalidate(weddingsListProvider),
              data: (weddings) {
                if (weddings.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.celebration_outlined,
                            size: 48,
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Chưa có đám cưới nào',
                            style: context.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Tạo đám cưới trên Web InviteMe hoặc nhận lời mời Đồng tổ chức từ Cô dâu / Chú rể.',
                            textAlign: TextAlign.center,
                            style: context.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          OutlinedButton.icon(
                            onPressed: () =>
                                ref.invalidate(weddingsListProvider),
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Tải lại'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(weddingsListProvider);
                    await ref.read(weddingsListProvider.future);
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: weddings.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final wedding = weddings[index];
                      return Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm,
                          ),
                          leading: CircleAvatar(
                            backgroundColor: wedding.isOwner
                                ? AppColors.brideSoft
                                : AppColors.groomSoft,
                            foregroundColor: wedding.isOwner
                                ? AppColors.primary
                                : AppColors.secondary,
                            child: Icon(
                              wedding.isOwner
                                  ? Icons.favorite_rounded
                                  : Icons.groups_rounded,
                            ),
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  wedding.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: wedding.isOwner
                                      ? AppColors.brideSoft
                                      : AppColors.groomSoft,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: wedding.isOwner
                                        ? AppColors.brideBorder
                                        : AppColors.groomBorder,
                                  ),
                                ),
                                child: Text(
                                  wedding.isOwner ? 'Chủ tiệc' : 'Đồng tổ chức',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: wedding.isOwner
                                        ? AppColors.primary
                                        : AppColors.secondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              [
                                if (wedding.venueName != null &&
                                    wedding.venueName!.isNotEmpty)
                                  wedding.venueName!,
                                if (wedding.mainEventAt != null &&
                                    wedding.mainEventAt!.isNotEmpty)
                                  wedding.mainEventAt!.split('T').first,
                              ].isEmpty
                                  ? 'Chạm để mở bảng vận hành tiệc'
                                  : [
                                      if (wedding.venueName != null &&
                                          wedding.venueName!.isNotEmpty)
                                        wedding.venueName!,
                                      if (wedding.mainEventAt != null &&
                                          wedding.mainEventAt!.isNotEmpty)
                                        wedding.mainEventAt!.split('T').first,
                                    ].join(' · '),
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => context.push(
                            RoutePaths.weddingOpsPath(wedding.id),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAcceptCoHostDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final ctrl = TextEditingController();
    OpsCoHostInvitation? preview;
    String? dialogError;
    var busy = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: const Text('Nhận lời mời Đồng tổ chức'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: ctrl,
                decoration: const InputDecoration(
                  labelText: 'Link hoặc mã lời mời Co-host',
                  hintText: 'Dán link từ email lời mời...',
                ),
              ),
              if (dialogError != null) ...[
                const SizedBox(height: 8),
                Text(
                  dialogError!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
              ],
              if (preview != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.groomSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        preview!.weddingTitle,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'Quyền: ${preview!.permissions.join(", ")}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Đóng'),
            ),
            if (preview == null)
              FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        final token =
                            GuestInvitationTokenParser.extractToken(ctrl.text);
                        if (token == null || token.isEmpty) {
                          setDialog(
                            () => dialogError = 'Hãy dán mã hoặc link hợp lệ.',
                          );
                          return;
                        }
                        setDialog(() {
                          busy = true;
                          dialogError = null;
                        });
                        try {
                          final info = await ref
                              .read(opsRepositoryProvider)
                              .previewCoHostInvitation(token);
                          setDialog(() {
                            preview = info;
                            busy = false;
                          });
                        } on AppFailure catch (f) {
                          setDialog(() {
                            dialogError = f.message;
                            busy = false;
                          });
                        }
                      },
                child: const Text('Kiểm tra'),
              )
            else
              FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        final token =
                            GuestInvitationTokenParser.extractToken(ctrl.text)!;
                        setDialog(() {
                          busy = true;
                          dialogError = null;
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
                          setDialog(() {
                            dialogError = f.message;
                            busy = false;
                          });
                        }
                      },
                child: const Text('Chấp nhận'),
              ),
          ],
        ),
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
      showDragHandle: true,
      builder: (sheetCtx) => Consumer(
        builder: (context, sheetRef, _) {
          final mode = sheetRef.watch(themeModeProvider);
          final queue = sheetRef.watch(offlineQueueProvider);
          return StatefulBuilder(
            builder: (context, setSheet) => Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Cài đặt & Hồ sơ cá nhân',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  if (session != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      session.user.email,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: nameController,
                            decoration: const InputDecoration(
                              isDense: true,
                              labelText: 'Tên hiển thị',
                              prefixIcon: Icon(Icons.badge_outlined),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        FilledButton(
                          onPressed: savingName
                              ? null
                              : () async {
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
                          child: Text(savingName ? '...' : 'Lưu'),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Giao diện (Sáng / Tối)',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        icon: Icon(Icons.brightness_auto_rounded, size: 16),
                        label: Text('Hệ thống'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        icon: Icon(Icons.light_mode_outlined, size: 16),
                        label: Text('Sáng'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        icon: Icon(Icons.dark_mode_outlined, size: 16),
                        label: Text('Tối'),
                      ),
                    ],
                    selected: {mode},
                    onSelectionChanged: (selected) {
                      sheetRef
                          .read(themeModeProvider.notifier)
                          .setMode(selected.first);
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          queue.isEmpty
                              ? 'Hàng đợi thao tác offline đang trống.'
                              : 'Đang lưu ${queue.length} thao tác chờ đồng bộ.',
                          style: Theme.of(context).textTheme.bodySmall,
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
                          child: const Text('Xóa hàng đợi'),
                        ),
                    ],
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
