import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/env_config.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../shared/ui/app_ui_components.dart';
import '../../../../shared/ui/app_ui_tokens.dart';
import '../../../../shared/ui/wedding_cover_frame.dart';
import '../../../../shared/widgets/async_value_widget.dart';
import '../../domain/entities/guest_models.dart';
import '../providers/guest_providers.dart';

class GuestAnnouncementScreen extends ConsumerStatefulWidget {
  const GuestAnnouncementScreen({
    super.key,
    required this.slug,
  });

  final String slug;

  @override
  ConsumerState<GuestAnnouncementScreen> createState() =>
      _GuestAnnouncementScreenState();
}

class _GuestAnnouncementScreenState
    extends ConsumerState<GuestAnnouncementScreen> {
  Future<void> _openWishSheet() async {
    final nameCtrl = TextEditingController();
    final msgCtrl = TextEditingController();
    var sending = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheet) => UiBottomSheetShell(
          title: 'Gửi lời chúc mừng',
          subtitle: 'Lời chúc của bạn sẽ hiển thị trên trang báo hỷ.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Tên của bạn',
                  hintText: 'VD: Nguyễn Minh An',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: msgCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Lời chúc phúc',
                  hintText: 'Chúc hai bạn trăm năm hạnh phúc...',
                ),
              ),
              const SizedBox(height: 16),
              UiPrimaryButton(
                label: 'Gửi lời chúc',
                icon: Icons.favorite_outline_rounded,
                loading: sending,
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  final msg = msgCtrl.text.trim();
                  if (name.isEmpty || msg.isEmpty) {
                    context.showSnackBar(
                      'Hãy nhập tên và lời chúc.',
                      isError: true,
                    );
                    return;
                  }
                  setSheet(() => sending = true);
                  try {
                    await ref
                        .read(guestRepositoryProvider)
                        .addAnnouncementWish(
                          slug: widget.slug,
                          name: name,
                          message: msg,
                        );
                    ref.invalidate(announcementWishesProvider(widget.slug));
                    if (ctx.mounted) Navigator.of(ctx).pop();
                    if (mounted) {
                      this.context.showSnackBar(
                            'Đã gửi lời chúc mừng tới cô dâu chú rể!',
                          );
                    }
                  } on AppFailure catch (f) {
                    if (context.mounted) {
                      context.showSnackBar(f.message, isError: true);
                    }
                    setSheet(() => sending = false);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
    nameCtrl.dispose();
    msgCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final detailAsync = ref.watch(publicAnnouncementProvider(widget.slug));
    final wishesAsync = ref.watch(announcementWishesProvider(widget.slug));
    final webBaseUrl = ref.watch(studioWebBaseUrlProvider);
    final apiOrigin = ref.watch(studioApiOriginProvider);

    return Scaffold(
      backgroundColor: ui.bg,
      body: Column(
        children: [
          UiStickyHeader(
            kicker: 'Báo hỷ công khai',
            title: detailAsync.valueOrNull?.weddingTitle ?? 'Thiệp Báo Hỷ',
            leading: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => Navigator.of(context).maybePop(),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.chevron_left_rounded,
                  size: 22,
                  color: ui.textSecondary,
                ),
              ),
            ),
          ),
          Expanded(
            child: AsyncValueWidget<PublicAnnouncementDetail>(
              value: detailAsync,
              onRetry: () =>
                  ref.invalidate(publicAnnouncementProvider(widget.slug)),
              data: (detail) => RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(publicAnnouncementProvider(widget.slug));
                  ref.invalidate(announcementWishesProvider(widget.slug));
                },
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    UiSectionCard(
                      backgroundColor: ui.roseTintBg,
                      borderColor: ui.roseTintBorder,
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          if (detail.coverImageUrl != null &&
                              detail.coverImageUrl!.isNotEmpty) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: WeddingCoverFrameWidget(
                                weddingTitle: detail.coupleNames,
                                coverImageUrl: detail.coverImageUrl,
                                webBaseUrl: webBaseUrl,
                                apiOrigin: apiOrigin,
                                config: const WeddingCoverFrameConfig(
                                  aspect: CoverAspectPreset.classic3x2,
                                  frameStyle: CoverFrameStyle.doubleGold,
                                  focal: CoverFocalAlignment.top,
                                ),
                                onTapImage: () => showWeddingCoverLightbox(
                                  context,
                                  rawUrl: detail.coverImageUrl!,
                                  webBaseUrl: webBaseUrl,
                                  apiOrigin: apiOrigin,
                                  title: detail.coupleNames,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          Text(
                            detail.headline.toUpperCase(),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.2,
                              color: ui.roseAccent,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            detail.coupleNames,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                              color: ui.textPrimary,
                            ),
                          ),
                          if (detail.ceremonyDateText != null &&
                              detail.ceremonyDateText!.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            UiStatusPill(
                              text: detail.ceremonyDateText!,
                              background: ui.surface,
                              foreground: ui.textPrimary,
                              borderColor: ui.roseTintBorder,
                              roundedFull: true,
                            ),
                          ],
                          if (detail.showFamilyInfo &&
                              ((detail.groomFamilyLabel?.isNotEmpty ?? false) ||
                                  (detail.brideFamilyLabel?.isNotEmpty ??
                                      false))) ...[
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                if (detail.groomFamilyLabel?.isNotEmpty ??
                                    false)
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: ui.surface,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: ui.roseTintBorder,
                                        ),
                                      ),
                                      child: Text(
                                        detail.groomFamilyLabel!,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: ui.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                                if ((detail.groomFamilyLabel?.isNotEmpty ??
                                        false) &&
                                    (detail.brideFamilyLabel?.isNotEmpty ??
                                        false))
                                  const SizedBox(width: 8),
                                if (detail.brideFamilyLabel?.isNotEmpty ??
                                    false)
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: ui.surface,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: ui.roseTintBorder,
                                        ),
                                      ),
                                      child: Text(
                                        detail.brideFamilyLabel!,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: ui.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                          if (detail.message.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Text(
                              detail.message,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.5,
                                color: ui.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (detail.allowWishes) ...[
                      const SizedBox(height: 20),
                      const UiSectionHeading('Sổ lời chúc mừng'),
                      const SizedBox(height: 8),
                      UiDashedActionButton(
                        icon: Icons.favorite_outline_rounded,
                        label: '+ Gửi lời chúc mừng tới cô dâu chú rể',
                        onPressed: _openWishSheet,
                      ),
                      const SizedBox(height: 12),
                      AsyncValueWidget<List<GuestStoryWish>>(
                        value: wishesAsync,
                        onRetry: () => ref.invalidate(
                          announcementWishesProvider(widget.slug),
                        ),
                        data: (wishes) => UiSectionCard(
                          child: wishes.isEmpty
                              ? Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Center(
                                    child: Text(
                                      'Hãy là người đầu tiên gửi lời chúc!',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: ui.textMuted,
                                      ),
                                    ),
                                  ),
                                )
                              : Column(
                                  children: [
                                    for (var i = 0; i < wishes.length; i++) ...[
                                      if (i > 0)
                                        Divider(height: 1, color: ui.divider),
                                      Padding(
                                        padding: const EdgeInsets.all(14),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            Text(
                                              wishes[i].name,
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w600,
                                                color: ui.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              wishes[i].message,
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                color: ui.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
