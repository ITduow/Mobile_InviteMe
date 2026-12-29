import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../shared/ui/app_ui_components.dart';
import '../../../../shared/ui/app_ui_tokens.dart';
import '../../../../shared/ui/inviteme_brand_logo.dart';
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

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text != null && text.isNotEmpty) {
      setState(() {
        _inputController.text = text;
        _inputError = null;
      });
    }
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
    final ui = context.ui;
    final canPop = Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: ui.bg,
      body: Column(
        children: [
          UiStickyHeader(
            kicker: 'Khách mời · Không cần tài khoản',
            title: 'Ví thiệp của khách mời',
            leading: canPop
                ? InkWell(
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
                  )
                : const InviteMeBrandLogo(
                    size: BrandLogoSize.sm,
                    markOnly: true,
                  ),
            trailing: OutlinedButton.icon(
              onPressed: () => context.go(RoutePaths.login),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Icon(Icons.login_rounded, size: 15),
              label: const Text('Chủ tiệc', style: TextStyle(fontSize: 12)),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                UiSectionCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Mở thiệp cưới nhanh',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: ui.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Dán link thiệp nhận qua Zalo/SMS, link báo hỷ hoặc mã trên thiệp giấy để xem lịch trình, xác nhận RSVP và lấy vé QR.',
                        style: TextStyle(fontSize: 12, color: ui.textMuted),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _inputController,
                        textInputAction: TextInputAction.go,
                        onSubmitted: (_) => _openInvitation(),
                        decoration: InputDecoration(
                          labelText: 'Link thiệp mời, báo hỷ hoặc mã thiệp',
                          hintText:
                              'https://inviteme.vn/invite/... hoặc /bao-hy/...',
                          errorText: _inputError,
                          prefixIcon: const Icon(Icons.link_rounded, size: 18),
                          suffixIcon: TextButton(
                            onPressed: _pasteFromClipboard,
                            child: const Text(
                              'Dán',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      UiPrimaryButton(
                        label: 'Mở thiệp mời',
                        icon: Icons.mail_outline_rounded,
                        onPressed: _openInvitation,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                UiSectionHeading('Thiệp đã lưu trên máy (${saved.length})'),
                const SizedBox(height: 8),
                if (saved.isEmpty)
                  UiSectionCard(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      children: [
                        Icon(
                          Icons.bookmark_border_rounded,
                          size: 32,
                          color: ui.textMuted,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Chưa có thiệp nào được lưu. Khi bạn mở một thiệp mời, thiệp sẽ tự động lưu tại đây để ngày tiệc mở lại nhanh 1 chạm.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12.5, color: ui.textMuted),
                        ),
                      ],
                    ),
                  )
                else
                  UiSectionCard(
                    child: Column(
                      children: [
                        for (var i = 0; i < saved.length; i++) ...[
                          if (i > 0) Divider(height: 1, color: ui.divider),
                          InkWell(
                            onTap: () => context.push(
                              RoutePaths.guestInvitePath(saved[i].token),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 13,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: ui.roseTintBg,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: ui.roseTintBorder,
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.favorite_rounded,
                                      size: 17,
                                      color: ui.roseAccent,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          saved[i].title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: ui.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          [
                                            if (saved[i]
                                                .recipientName
                                                .isNotEmpty)
                                              saved[i].recipientName,
                                            if (saved[i].venueName != null &&
                                                saved[i].venueName!.isNotEmpty)
                                              saved[i].venueName!,
                                          ].join(' · '),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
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
                                  IconButton(
                                    tooltip: 'Xóa khỏi ví',
                                    icon: Icon(
                                      Icons.close_rounded,
                                      size: 17,
                                      color: ui.textMuted,
                                    ),
                                    onPressed: () => ref
                                        .read(guestWalletProvider.notifier)
                                        .remove(saved[i].token),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
