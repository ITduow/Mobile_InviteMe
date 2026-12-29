import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/config/env_config.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/error/error_boundary.dart';
import '../../../../core/offline/offline_queue_service.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/services/image_picker_service.dart';
import '../../../../core/services/qr_scanner_service.dart';
import '../../../../core/theme/theme_mode_provider.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../shared/ui/app_ui_components.dart';
import '../../../../shared/ui/app_ui_tokens.dart';
import '../../../../shared/ui/inviteme_brand_logo.dart';
import '../../../../shared/ui/wedding_cover_frame.dart';
import '../../../../shared/widgets/async_value_widget.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../guest/domain/entities/guest_models.dart';
import '../../../guest/presentation/widgets/studio_invitation_viewer.dart';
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

    final greetingName = (session != null && session.user.fullName.isNotEmpty)
        ? session.user.fullName
        : 'Bạn';

    return Scaffold(
      backgroundColor: ui.bg,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UiStickyHeader(
            kicker: 'Xin chào, $greetingName',
            title: 'Không gian điều hành',
            leading: const InviteMeBrandLogo(
              size: BrandLogoSize.sm,
              markOnly: true,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (queue.isNotEmpty) ...[
                  UiStatusPill(
                    text: '${queue.length} offline',
                    background: ui.amberBg,
                    foreground: ui.amberText,
                    borderColor: ui.amberBorder,
                    roundedFull: true,
                  ),
                  const SizedBox(width: 6),
                ],
                _HeaderIconBtn(
                  tooltip: 'Ví thiệp khách mời',
                  icon: Icons.qr_code_2_rounded,
                  onTap: () => context.push(RoutePaths.guestWallet),
                ),
                const SizedBox(width: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => _showSettingsSheet(context, ref),
                  child: Tooltip(
                    message: 'Cài đặt & Hồ sơ',
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: ui.ctaBg,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initials,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: ui.ctaFg,
                        ),
                      ),
                    ),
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
                      padding: const EdgeInsets.all(20),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 340),
                        child: UiEmptyStateCard(
                          icon: Icons.celebration_outlined,
                          title: 'Chưa có đám cưới nào',
                          subtitle:
                              'Tạo đám cưới trên Web InviteMe hoặc nhập mã lời mời Đồng tổ chức từ Cô dâu / Chú rể.',
                          action: Row(
                            mainAxisSize: MainAxisSize.min,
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
                                tone: UiButtonTone.brand,
                                onPressed: () =>
                                    _showAcceptCoHostSheet(context, ref),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }

                final ownedWeddings =
                    weddings.where((w) => w.isOwner).toList();
                final coHostWeddings =
                    weddings.where((w) => !w.isOwner).toList();
                final primaryOwned =
                    ownedWeddings.isNotEmpty ? ownedWeddings.first : null;
                final extraOwned = ownedWeddings.length > 1
                    ? ownedWeddings.sublist(1)
                    : const <WeddingSummary>[];

                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(weddingsListProvider);
                    if (primaryOwned != null) {
                      ref.invalidate(receptionsListProvider(primaryOwned.id));
                    }
                    await ref.read(weddingsListProvider.future);
                  },
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                    children: [
                      if (primaryOwned != null) ...[
                        const UiSectionHeading('Đám cưới của bạn'),
                        const SizedBox(height: 12),
                        _OwnerWeddingHeroCard(
                          wedding: primaryOwned,
                          onOpenWedding: () => context.push(
                            RoutePaths.weddingOpsPath(primaryOwned.id),
                          ),
                          onOpenQuickSeating: () => context.push(
                            '${RoutePaths.weddingOpsPath(primaryOwned.id)}?subTab=tables',
                          ),
                          onOpenReception: (receptionId) {
                            ref
                                .read(
                                  selectedReceptionIdProvider(primaryOwned.id)
                                      .notifier,
                                )
                                .state = receptionId;
                            context.push(
                              RoutePaths.weddingOpsPath(primaryOwned.id),
                            );
                          },
                        ),
                        if (extraOwned.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          for (var i = 0; i < extraOwned.length; i++) ...[
                            if (i > 0) const SizedBox(height: 8),
                            _CompactWeddingCard(
                              wedding: extraOwned[i],
                              onTap: () => context.push(
                                RoutePaths.weddingOpsPath(extraOwned[i].id),
                              ),
                            ),
                          ],
                        ],
                        const SizedBox(height: 26),
                      ],
                      UiSectionHeading(
                        coHostWeddings.isEmpty
                            ? 'Đồng tổ chức (Co-host)'
                            : 'Đồng tổ chức (${coHostWeddings.length})',
                        trailing: coHostWeddings.isNotEmpty
                            ? TextButton.icon(
                                onPressed: () =>
                                    _showAcceptCoHostSheet(context, ref),
                                style: TextButton.styleFrom(
                                  foregroundColor: ui.roseAccent,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                icon: const Icon(Icons.add_rounded, size: 15),
                                label: const Text(
                                  'Nhập mã mời',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(height: 10),
                      if (coHostWeddings.isEmpty)
                        UiSectionCard(
                          child: InkWell(
                            onTap: () => _showAcceptCoHostSheet(context, ref),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: ui.blueBg,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      Icons.mark_email_read_outlined,
                                      size: 20,
                                      color: ui.blueText,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Nhận lời mời Đồng tổ chức',
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                            color: ui.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Hỗ trợ check-in, xếp bàn hoặc ghi quà cho đám cưới người thân',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: ui.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 18,
                                    color: ui.textMuted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      else
                        Column(
                          children: [
                            for (var i = 0; i < coHostWeddings.length; i++) ...[
                              if (i > 0) const SizedBox(height: 10),
                              _CompactWeddingCard(
                                wedding: coHostWeddings[i],
                                onTap: () => context.push(
                                  RoutePaths.weddingOpsPath(
                                    coHostWeddings[i].id,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      const SizedBox(height: 20),
                      UiSectionCard(
                        backgroundColor: ui.surfaceMuted,
                        elevated: false,
                        child: InkWell(
                          onTap: () => context.push(RoutePaths.guestWallet),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.qr_code_2_rounded,
                                  size: 19,
                                  color: ui.roseAccent,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Mở Ví thiệp khách mời & Vé QR đã lưu',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: ui.textSecondary,
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                  color: ui.textMuted,
                                ),
                              ],
                            ),
                          ),
                        ),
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
                  decoration: InputDecoration(
                    labelText: 'Link hoặc mã lời mời',
                    hintText: 'https://inviteme.vn/co-host/...',
                    suffixIcon: IconButton(
                      tooltip: 'Quét QR mã lời mời',
                      icon: Icon(
                        Icons.qr_code_scanner_rounded,
                        size: 20,
                        color: ui.roseAccent,
                      ),
                      onPressed: () async {
                        final scan =
                            await ref.read(qrScannerServiceProvider).scanQr();
                        if (!context.mounted) return;
                        if (scan.status == QrScanStatus.scanned &&
                            scan.rawValue != null &&
                            scan.rawValue!.isNotEmpty) {
                          setSheet(() {
                            ctrl.text = scan.rawValue!;
                            errorText = null;
                          });
                        } else if (scan.status == QrScanStatus.unsupported) {
                          setSheet(() {
                            errorText =
                                'Quét camera hỗ trợ trên điện thoại. Hãy dán mã lời mời vào ô trên.';
                          });
                        } else if (scan.status == QrScanStatus.failed) {
                          setSheet(() {
                            errorText = scan.errorMessage;
                          });
                        }
                      },
                    ),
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
                  const SizedBox(height: 10),
                  Builder(
                    builder: (ctx) {
                      final logs = DiagnosticLogBuffer.instance.entries;
                      return Container(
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
                                logs.isEmpty
                                    ? 'Nhật ký chẩn đoán: không có lỗi ghi nhận.'
                                    : 'Nhật ký chẩn đoán: ${logs.length} mục (đã ẩn dữ liệu cá nhân).',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: ui.textMuted,
                                ),
                              ),
                            ),
                            if (logs.isNotEmpty)
                              TextButton(
                                onPressed: () async {
                                  final dump = logs
                                      .map(
                                        (e) =>
                                            '[${e.timestamp.toIso8601String()}] ${e.source}: ${e.message}',
                                      )
                                      .join('\n');
                                  await Clipboard.setData(
                                    ClipboardData(text: dump),
                                  );
                                  if (context.mounted) {
                                    context.showSnackBar(
                                      'Đã sao chép nhật ký chẩn đoán (ẩn PII).',
                                    );
                                  }
                                },
                                child: const Text('Sao chép'),
                              ),
                          ],
                        ),
                      );
                    },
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

String? _formatViDate(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final parsed = DateTime.tryParse(raw)?.toLocal();
  if (parsed == null) return raw.split('T').first;
  return DateFormat('dd/MM/yyyy').format(parsed);
}

String? _countdownBadge(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final parsed = DateTime.tryParse(raw)?.toLocal();
  if (parsed == null) return null;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(parsed.year, parsed.month, parsed.day);
  final days = target.difference(today).inDays;
  if (days == 0) return 'Hôm nay';
  if (days > 0) return 'Còn $days ngày';
  return DateFormat('dd/MM/yyyy').format(parsed);
}

class _OwnerWeddingHeroCard extends ConsumerWidget {
  const _OwnerWeddingHeroCard({
    required this.wedding,
    required this.onOpenWedding,
    required this.onOpenQuickSeating,
    required this.onOpenReception,
  });

  final WeddingSummary wedding;
  final VoidCallback onOpenWedding;
  final VoidCallback onOpenQuickSeating;
  final ValueChanged<String> onOpenReception;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final webBaseUrl = ref.watch(studioWebBaseUrlProvider);
    final apiOrigin = ref.watch(studioApiOriginProvider);
    final coverConfig = ref.watch(weddingCoverFrameConfigProvider(wedding.id));
    final receptionsAsync = ref.watch(receptionsListProvider(wedding.id));
    final receptions = receptionsAsync.valueOrNull ?? const <ReceptionSummary>[];
    final nextDate = receptions.isNotEmpty
        ? (receptions
                .map((r) => r.startsAt)
                .whereType<String>()
                .where((s) => s.isNotEmpty)
                .firstOrNull ??
            wedding.mainEventAt)
        : wedding.mainEventAt;
    final badge = _countdownBadge(nextDate);
    final hasCoverPhoto =
        wedding.coverImageUrl != null && wedding.coverImageUrl!.trim().isNotEmpty;
    final isOverlayDarkPhoto =
        hasCoverPhoto && coverConfig.frameStyle != CoverFrameStyle.arch;

    return Container(
      decoration: BoxDecoration(
        color: ui.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ui.border),
        boxShadow: [
          BoxShadow(
            color: ui.cardShadow,
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WeddingCoverFrameWidget(
            key: const Key('owner-wedding-cover-banner'),
            weddingTitle: wedding.title,
            coverImageUrl: wedding.coverImageUrl,
            webBaseUrl: webBaseUrl,
            apiOrigin: apiOrigin,
            config: coverConfig,
            captionSubtitle: _formatViDate(nextDate),
            onTapImage: hasCoverPhoto
                ? () => showWeddingCoverLightbox(
                      context,
                      rawUrl: wedding.coverImageUrl!,
                      webBaseUrl: webBaseUrl,
                      apiOrigin: apiOrigin,
                      title: wedding.title,
                    )
                : (wedding.isOwner
                    ? () => _showCoverImageSheet(context, ref, wedding)
                    : null),
            topOverlay: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      UiStatusPill(
                        text: 'Chủ tiệc',
                        background: isOverlayDarkPhoto
                            ? Colors.white.withValues(alpha: 0.92)
                            : ui.surface,
                        foreground: ui.roseAccent,
                        borderColor: ui.roseTintBorder,
                        roundedFull: true,
                      ),
                      if (badge != null)
                        UiStatusPill(
                          text: badge,
                          background: isOverlayDarkPhoto
                              ? Colors.black.withValues(alpha: 0.56)
                              : ui.surface.withValues(alpha: 0.9),
                          foreground:
                              isOverlayDarkPhoto ? Colors.white : ui.textPrimary,
                          borderColor: isOverlayDarkPhoto
                              ? Colors.white.withValues(alpha: 0.24)
                              : ui.border,
                          roundedFull: true,
                        ),
                    ],
                  ),
                ),
                if (wedding.isOwner) ...[
                  const SizedBox(width: 8),
                  Material(
                    color: isOverlayDarkPhoto
                        ? Colors.black.withValues(alpha: 0.56)
                        : ui.surface.withValues(alpha: 0.94),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                      side: BorderSide(
                        color: isOverlayDarkPhoto
                            ? Colors.white.withValues(alpha: 0.28)
                            : ui.roseTintBorder,
                      ),
                    ),
                    child: InkWell(
                      key: const Key('owner-wedding-manage-cover-btn'),
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => _showCoverImageSheet(context, ref, wedding),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              hasCoverPhoto
                                  ? Icons.crop_rounded
                                  : Icons.photo_camera_outlined,
                              size: 13.5,
                              color: isOverlayDarkPhoto
                                  ? Colors.white
                                  : ui.roseAccent,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              hasCoverPhoto ? 'Khung ảnh' : 'Thêm ảnh bìa',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: isOverlayDarkPhoto
                                    ? Colors.white
                                    : ui.roseAccent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          InkWell(
            onTap: onOpenWedding,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          wedding.title,
                          style: editorialTextStyle(
                            context,
                            fontSize: 28,
                            fontWeight: FontWeight.w600,
                            height: 1.15,
                          ),
                        ),
                        if (receptions.isNotEmpty ||
                            (wedding.venueName != null &&
                                wedding.venueName!.isNotEmpty)) ...[
                          const SizedBox(height: 5),
                          Text(
                            [
                              if (receptions.isNotEmpty)
                                '${receptions.length} buổi tiệc',
                              if (wedding.venueName != null &&
                                  wedding.venueName!.isNotEmpty)
                                wedding.venueName!,
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: ui.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: ui.textMuted,
                  ),
                ],
              ),
            ),
          ),
          Divider(height: 1, color: ui.divider),

          // Embedded receptions list (1 wedding -> multiple receptions!)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (receptionsAsync.isLoading)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        minHeight: 2.5,
                        backgroundColor: ui.surfaceSubtle,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(ui.roseAccent),
                      ),
                    ),
                  )
                else if (receptions.isNotEmpty) ...[
                  Text(
                    'CHỌN BUỔI TIỆC ĐỂ VÀO NHANH',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.85,
                      color: ui.textMuted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < receptions.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    _ReceptionQuickRow(
                      reception: receptions[i],
                      onTap: () => onOpenReception(receptions[i].id),
                    ),
                  ],
                  const SizedBox(height: 16),
                ],
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onOpenWedding,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: ui.textPrimary,
                          side: BorderSide(color: ui.border),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.qr_code_scanner_rounded, size: 16),
                        label: const Text(
                          'Đón khách',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onOpenQuickSeating,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: ui.textPrimary,
                          side: BorderSide(color: ui.border),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.table_restaurant_outlined, size: 16),
                        label: const Text(
                          'Sơ đồ bàn',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                UiPrimaryButton(
                  label: 'Mở bảng điều hành',
                  icon: Icons.arrow_forward_rounded,
                  tone: UiButtonTone.ink,
                  onPressed: onOpenWedding,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  Future<void> _showCoverImageSheet(
    BuildContext context,
    WidgetRef ref,
    WeddingSummary wedding,
  ) async {
    var busy = false;
    String? errorText;
    String? applyingPresetId;
    final hasPhoto =
        wedding.coverImageUrl != null && wedding.coverImageUrl!.trim().isNotEmpty;
    final webBaseUrl = ref.read(studioWebBaseUrlProvider);
    final apiOrigin = ref.read(studioApiOriginProvider);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Consumer(
        builder: (context, sheetRef, _) {
          final config =
              sheetRef.watch(weddingCoverFrameConfigProvider(wedding.id));
          return StatefulBuilder(
            builder: (context, setSheet) {
              final ui = context.ui;
              return UiBottomSheetShell(
                title: hasPhoto ? 'Khung & ảnh bìa đám cưới' : 'Thêm ảnh bìa đám cưới',
                subtitle:
                    'Chọn tỷ lệ ảnh chuẩn, kiểu khung viền sang trọng và ảnh cưới (JPG/PNG/WebP tối đa 5 MB).',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Live framed preview
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: ui.border),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: WeddingCoverFrameWidget(
                          key: const Key('cover-sheet-live-preview'),
                          weddingTitle: wedding.title,
                          coverImageUrl: wedding.coverImageUrl,
                          webBaseUrl: webBaseUrl,
                          apiOrigin: apiOrigin,
                          config: config,
                          captionSubtitle: _formatViDate(wedding.mainEventAt),
                          maxHeight: 220,
                          compactEmptyHeight: 132,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 1. Aspect ratio presets
                    Text(
                      'TỶ LỆ KHUNG HÌNH CHUẨN',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                        color: ui.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final preset in CoverAspectPreset.values) ...[
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: _CoverChoiceChip(
                                key: Key('aspect-chip-${preset.name}'),
                                label: '${preset.ratioLabel} · ${preset.label}',
                                selected: config.aspect == preset,
                                onTap: () => sheetRef
                                    .read(
                                      weddingCoverFrameConfigProvider(
                                        wedding.id,
                                      ).notifier,
                                    )
                                    .update(config.copyWith(aspect: preset)),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 2. Editorial frame styles
                    Text(
                      'KIỂU KHUNG ẢNH ĐẸP',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                        color: ui.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final style in CoverFrameStyle.values) ...[
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: _CoverChoiceChip(
                                key: Key('frame-chip-${style.name}'),
                                icon: style.icon,
                                label: style.label,
                                selected: config.frameStyle == style,
                                onTap: () => sheetRef
                                    .read(
                                      weddingCoverFrameConfigProvider(
                                        wedding.id,
                                      ).notifier,
                                    )
                                    .update(config.copyWith(frameStyle: style)),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 3. Focal alignment (avoid cropping faces)
                    Text(
                      'CĂN GÓC ẢNH (TRÁNH CẮT KHUÔN MẶT)',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                        color: ui.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    UiSegmentedControl<CoverFocalAlignment>(
                      selected: config.focal,
                      items: const [
                        (
                          value: CoverFocalAlignment.top,
                          label: 'Ưu tiên trên',
                        ),
                        (
                          value: CoverFocalAlignment.center,
                          label: 'Chính giữa',
                        ),
                        (
                          value: CoverFocalAlignment.bottom,
                          label: 'Ưu tiên dưới',
                        ),
                      ],
                      onChanged: (next) => sheetRef
                          .read(
                            weddingCoverFrameConfigProvider(wedding.id)
                                .notifier,
                          )
                          .update(config.copyWith(focal: next)),
                    ),
                    const SizedBox(height: 16),

                    // 4. Built-in curated cover photos (1-tap apply)
                    Text(
                      'HOẶC CHỌN NHANH ẢNH BÌA MẪU CHUẨN',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                        color: ui.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 104,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: kCuratedWeddingCoverPresets.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (context, index) {
                          final preset = kCuratedWeddingCoverPresets[index];
                          final isApplying = applyingPresetId == preset.id;
                          return InkWell(
                            key: Key('cover-preset-${preset.id}'),
                            borderRadius: BorderRadius.circular(12),
                            onTap: busy
                                ? null
                                : () async {
                                    setSheet(() {
                                      busy = true;
                                      applyingPresetId = preset.id;
                                      errorText = null;
                                    });
                                    try {
                                      final data = await rootBundle
                                          .load(preset.assetPath);
                                      final bytes = data.buffer.asUint8List();
                                      await sheetRef
                                          .read(weddingRepositoryProvider)
                                          .uploadCoverImage(
                                            weddingId: wedding.id,
                                            bytes: bytes,
                                            fileName: preset.fileName,
                                            expectedVersion: wedding.version,
                                          );
                                      await sheetRef
                                          .read(
                                            weddingCoverFrameConfigProvider(
                                              wedding.id,
                                            ).notifier,
                                          )
                                          .update(
                                            config.copyWith(
                                              aspect: preset.recommendedAspect,
                                              frameStyle:
                                                  preset.recommendedFrame,
                                              focal: CoverFocalAlignment.top,
                                            ),
                                          );
                                      sheetRef.invalidate(weddingsListProvider);
                                      if (sheetCtx.mounted) {
                                        Navigator.of(sheetCtx).pop();
                                      }
                                      if (context.mounted) {
                                        context.showSnackBar(
                                          'Đã áp dụng ảnh bìa "${preset.title}"!',
                                        );
                                      }
                                    } on AppFailure catch (f) {
                                      setSheet(() {
                                        busy = false;
                                        applyingPresetId = null;
                                        errorText = f.message;
                                      });
                                    } catch (_) {
                                      setSheet(() {
                                        busy = false;
                                        applyingPresetId = null;
                                        errorText =
                                            'Không thể tải ảnh mẫu lúc này. Vui lòng thử lại.';
                                      });
                                    }
                                  },
                            child: SizedBox(
                              width: 112,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(11),
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          Image.asset(
                                            preset.assetPath,
                                            fit: BoxFit.cover,
                                            alignment:
                                                const Alignment(0, -0.35),
                                          ),
                                          Positioned(
                                            right: 5,
                                            bottom: 5,
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 5,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.black
                                                    .withValues(alpha: 0.62),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                preset.recommendedAspect
                                                    .ratioLabel,
                                                style: const TextStyle(
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ),
                                          if (isApplying)
                                            Container(
                                              color: Colors.black
                                                  .withValues(alpha: 0.45),
                                              alignment: Alignment.center,
                                              child: const SizedBox(
                                                width: 18,
                                                height: 18,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    preset.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: ui.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 14),

                    if (errorText != null) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: ui.redBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: ui.redBorder),
                        ),
                        child: Text(
                          errorText!,
                          style: TextStyle(fontSize: 12, color: ui.redText),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    UiPrimaryButton(
                      label: hasPhoto
                          ? 'Chọn ảnh bìa mới từ thư viện'
                          : 'Chọn ảnh bìa từ thư viện',
                      icon: Icons.add_photo_alternate_outlined,
                      tone: UiButtonTone.brand,
                      loading: busy && applyingPresetId == null,
                      onPressed: () async {
                        setSheet(() {
                          busy = true;
                          errorText = null;
                        });
                        final pick = await sheetRef
                            .read(imagePickerServiceProvider)
                            .pickImage();
                        if (!context.mounted) return;
                        switch (pick.status) {
                          case ImagePickStatus.cancelled:
                            setSheet(() => busy = false);
                            return;
                          case ImagePickStatus.unsupported:
                            setSheet(() {
                              busy = false;
                              errorText =
                                  'Chọn ảnh trực tiếp từ máy hỗ trợ trên ứng dụng điện thoại Android.';
                            });
                            return;
                          case ImagePickStatus.failed:
                            setSheet(() {
                              busy = false;
                              errorText = pick.errorMessage ??
                                  'Không thể đọc ảnh đã chọn.';
                            });
                            return;
                          case ImagePickStatus.picked:
                            try {
                              await sheetRef
                                  .read(weddingRepositoryProvider)
                                  .uploadCoverImage(
                                    weddingId: wedding.id,
                                    bytes: pick.bytes!,
                                    fileName:
                                        pick.fileName ?? 'wedding_cover.jpg',
                                    expectedVersion: wedding.version,
                                  );
                              sheetRef.invalidate(weddingsListProvider);
                              if (sheetCtx.mounted) {
                                Navigator.of(sheetCtx).pop();
                              }
                              if (context.mounted) {
                                context.showSnackBar(
                                  'Đã cập nhật ảnh bìa đám cưới!',
                                );
                              }
                            } on AppFailure catch (f) {
                              setSheet(() {
                                busy = false;
                                errorText = f.message;
                              });
                            }
                        }
                      },
                    ),
                    if (hasPhoto) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: busy
                            ? null
                            : () async {
                                setSheet(() {
                                  busy = true;
                                  errorText = null;
                                });
                                try {
                                  await sheetRef
                                      .read(weddingRepositoryProvider)
                                      .removeCoverImage(
                                        weddingId: wedding.id,
                                        expectedVersion: wedding.version,
                                      );
                                  sheetRef.invalidate(weddingsListProvider);
                                  if (sheetCtx.mounted) {
                                    Navigator.of(sheetCtx).pop();
                                  }
                                  if (context.mounted) {
                                    context.showSnackBar(
                                      'Đã gỡ ảnh bìa đám cưới.',
                                    );
                                  }
                                } on AppFailure catch (f) {
                                  setSheet(() {
                                    busy = false;
                                    errorText = f.message;
                                  });
                                }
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
                        icon:
                            const Icon(Icons.delete_outline_rounded, size: 17),
                        label: const Text('Gỡ ảnh bìa hiện tại'),
                      ),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _CoverChoiceChip extends StatelessWidget {
  const _CoverChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Material(
      color: selected ? ui.roseTintBg : ui.surfaceMuted,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(
          color: selected ? ui.roseAccent : ui.border,
          width: selected ? 1.2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: selected ? ui.roseAccent : ui.textSecondary,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? ui.roseAccent : ui.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReceptionQuickRow extends StatelessWidget {
  const _ReceptionQuickRow({
    required this.reception,
    required this.onTap,
  });

  final ReceptionSummary reception;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final parsed = reception.startsAt != null
        ? DateTime.tryParse(reception.startsAt!)?.toLocal()
        : null;
    final dayMonth = parsed != null ? DateFormat('dd/MM').format(parsed) : '--';
    final timeStr = parsed != null ? DateFormat('HH:mm').format(parsed) : '';

    return Material(
      color: ui.surfaceMuted,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: BorderSide(color: ui.border.withValues(alpha: 0.7)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 48,
                padding: const EdgeInsets.symmetric(vertical: 5),
                decoration: BoxDecoration(
                  color: ui.surface,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: ui.border),
                ),
                child: Column(
                  children: [
                    Text(
                      dayMonth,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: ui.roseAccent,
                        fontFeatures: AppUiTokens.tabularNums,
                      ),
                    ),
                    if (timeStr.isNotEmpty)
                      Text(
                        timeStr,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: ui.textMuted,
                          fontFeatures: AppUiTokens.tabularNums,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reception.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: ui.textPrimary,
                      ),
                    ),
                    if (reception.venueName != null &&
                        reception.venueName!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        reception.venueName!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: ui.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: ui.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactWeddingCard extends ConsumerWidget {
  const _CompactWeddingCard({
    required this.wedding,
    required this.onTap,
  });

  final WeddingSummary wedding;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final webBaseUrl = ref.watch(studioWebBaseUrlProvider);
    final apiOrigin = ref.watch(studioApiOriginProvider);
    final dateText = _formatViDate(wedding.mainEventAt);
    final metaParts = [
      if (wedding.venueName != null && wedding.venueName!.isNotEmpty)
        wedding.venueName!,
      if (dateText != null && dateText.isNotEmpty) dateText,
    ];
    final hasCoverPhoto =
        wedding.coverImageUrl != null && wedding.coverImageUrl!.trim().isNotEmpty;

    final fallbackIcon = Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: wedding.isOwner ? ui.roseTintBg : ui.blueBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        wedding.isOwner
            ? Icons.favorite_rounded
            : Icons.handshake_outlined,
        size: 19,
        color: wedding.isOwner ? ui.roseAccent : ui.blueText,
      ),
    );

    return UiSectionCard(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: hasCoverPhoto
                    ? StudioSmartImage(
                        rawUrl: wedding.coverImageUrl,
                        webBaseUrl: webBaseUrl,
                        apiOrigin: apiOrigin,
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                        placeholderColor:
                            wedding.isOwner ? ui.roseTintBg : ui.blueBg,
                        errorWidget: fallbackIcon,
                      )
                    : fallbackIcon,
              ),
              const SizedBox(width: 12),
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
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: ui.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        UiStatusPill(
                          text: wedding.isOwner ? 'Chủ tiệc' : 'Đồng tổ chức',
                          background:
                              wedding.isOwner ? ui.roseTintBg : ui.blueBg,
                          foreground:
                              wedding.isOwner ? ui.roseAccent : ui.blueText,
                          roundedFull: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      metaParts.isEmpty
                          ? 'Chạm để mở bảng điều hành'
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
              Icon(Icons.chevron_right_rounded, size: 18, color: ui.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
