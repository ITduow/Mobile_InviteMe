import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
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
  final _nameCtrl = TextEditingController();
  final _msgCtrl = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendWish() async {
    final name = _nameCtrl.text.trim();
    final msg = _msgCtrl.text.trim();
    if (name.isEmpty || msg.isEmpty) {
      context.showSnackBar('Hãy nhập tên và lời chúc.', isError: true);
      return;
    }
    setState(() => _sending = true);
    try {
      await ref.read(guestRepositoryProvider).addAnnouncementWish(
            slug: widget.slug,
            name: name,
            message: msg,
          );
      _msgCtrl.clear();
      ref.invalidate(announcementWishesProvider(widget.slug));
      if (mounted) {
        context.showSnackBar('Đã gửi lời chúc mừng tới cô dâu chú rể!');
      }
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(publicAnnouncementProvider(widget.slug));
    final wishesAsync = ref.watch(announcementWishesProvider(widget.slug));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thiệp Báo Hỷ'),
      ),
      body: AsyncValueWidget<PublicAnnouncementDetail>(
        value: detailAsync,
        onRetry: () => ref.invalidate(publicAnnouncementProvider(widget.slug)),
        data: (detail) {
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(publicAnnouncementProvider(widget.slug));
              ref.invalidate(announcementWishesProvider(widget.slug));
            },
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                Card(
                  color: AppColors.brideSoft,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (detail.coverImageUrl != null &&
                            detail.coverImageUrl!.isNotEmpty) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.network(
                              detail.coverImageUrl!,
                              height: 200,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const SizedBox(),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        Text(
                          detail.headline.toUpperCase(),
                          textAlign: TextAlign.center,
                          style: context.textTheme.labelLarge?.copyWith(
                            color: AppColors.primary,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          detail.coupleNames,
                          textAlign: TextAlign.center,
                          style: context.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (detail.ceremonyDateText != null &&
                            detail.ceremonyDateText!.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Chip(label: Text(detail.ceremonyDateText!)),
                        ],
                        if (detail.showFamilyInfo &&
                            ((detail.groomFamilyLabel?.isNotEmpty ?? false) ||
                                (detail.brideFamilyLabel?.isNotEmpty ??
                                    false))) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            [
                              if (detail.groomFamilyLabel?.isNotEmpty ?? false)
                                detail.groomFamilyLabel!,
                              if (detail.brideFamilyLabel?.isNotEmpty ?? false)
                                detail.brideFamilyLabel!,
                            ].join(' · '),
                            textAlign: TextAlign.center,
                            style: context.textTheme.bodySmall,
                          ),
                        ],
                        if (detail.message.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            detail.message,
                            textAlign: TextAlign.center,
                            style: context.textTheme.bodyMedium,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (detail.allowWishes) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Gửi lời chúc mừng',
                    style: context.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _nameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Tên của bạn',
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          TextField(
                            controller: _msgCtrl,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Lời chúc phúc',
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          FilledButton.icon(
                            onPressed: _sending ? null : _sendWish,
                            icon: const Icon(Icons.favorite_rounded),
                            label: Text(
                              _sending ? 'Đang gửi...' : 'Gửi lời chúc',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AsyncValueWidget<List<GuestStoryWish>>(
                    value: wishesAsync,
                    onRetry: () =>
                        ref.invalidate(announcementWishesProvider(widget.slug)),
                    data: (wishes) => Column(
                      children: wishes
                          .map(
                            (w) => Card(
                              child: ListTile(
                                title: Text(
                                  w.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(w.message),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
