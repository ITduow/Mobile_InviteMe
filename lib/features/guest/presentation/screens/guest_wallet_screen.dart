import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../domain/entities/guest_models.dart';
import '../providers/guest_providers.dart';

class GuestWalletScreen extends ConsumerStatefulWidget {
  const GuestWalletScreen({super.key});

  @override
  ConsumerState<GuestWalletScreen> createState() => _GuestWalletScreenState();
}

class _GuestWalletScreenState extends ConsumerState<GuestWalletScreen> {
  final _inputController = TextEditingController();
  String? _inputError;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  void _openInvitation() {
    final announcementSlug =
        GuestAnnouncementSlugParser.extractSlug(_inputController.text);
    if (announcementSlug != null && announcementSlug.isNotEmpty) {
      setState(() => _inputError = null);
      context.push(RoutePaths.guestAnnouncementPath(announcementSlug));
      return;
    }

    final token = GuestInvitationTokenParser.extractToken(_inputController.text);
    if (token == null || token.isEmpty) {
      setState(() {
        _inputError =
            'Hãy dán đường link thiệp mời, thiệp báo hỷ hoặc mã thiệp hợp lệ.';
      });
      return;
    }
    setState(() => _inputError = null);
    context.push(RoutePaths.guestInvitePath(token));
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(guestWalletProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ví thiệp của khách mời'),
        actions: [
          TextButton.icon(
            onPressed: () => context.go(RoutePaths.login),
            icon: const Icon(Icons.login_rounded, size: 18),
            label: const Text('Chủ tiệc'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Card(
            color: AppColors.brideSoft,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.card_giftcard_rounded,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Mở thiệp cưới không cần tài khoản',
                          style: context.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Dán link thiệp nhận qua Zalo/SMS hoặc mã trên thiệp giấy để xem lịch trình, xác nhận RSVP, lấy mã QR check-in và tìm bàn ngồi.',
                    style: context.textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _inputController,
                    textInputAction: TextInputAction.go,
                    onSubmitted: (_) => _openInvitation(),
                    decoration: InputDecoration(
                      labelText: 'Link thiệp mời, báo hỷ hoặc mã thiệp',
                      hintText: 'https://inviteme.vn/invite/... hoặc /bao-hy/...',
                      errorText: _inputError,
                      prefixIcon: const Icon(Icons.link_rounded),
                      fillColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.icon(
                    onPressed: _openInvitation,
                    icon: const Icon(Icons.mail_outline_rounded),
                    label: const Text('Mở thiệp mời'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Thiệp đã lưu trên máy (${saved.length})',
            style: context.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (saved.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: [
                    Icon(
                      Icons.bookmark_border_rounded,
                      size: 40,
                      color: context.colorScheme.outline,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Chưa có thiệp nào được lưu. Khi bạn mở một thiệp mời, thiệp sẽ tự động lưu tại đây để ngày tiệc mở lại nhanh 1 chạm.',
                      textAlign: TextAlign.center,
                      style: context.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            )
          else
            ...saved.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.brideSoft,
                      foregroundColor: AppColors.primary,
                      child: Icon(Icons.favorite_rounded, size: 20),
                    ),
                    title: Text(
                      item.title,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      [
                        item.recipientName,
                        if (item.venueName != null && item.venueName!.isNotEmpty)
                          item.venueName!,
                      ].join(' · '),
                    ),
                    trailing: IconButton(
                      tooltip: 'Xóa khỏi ví',
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () => ref
                          .read(guestWalletProvider.notifier)
                          .remove(item.token),
                    ),
                    onTap: () =>
                        context.push(RoutePaths.guestInvitePath(item.token)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
