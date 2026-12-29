import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/env_config.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/services/qr_scanner_service.dart';
import '../../../../shared/ui/app_ui_components.dart';
import '../../../../shared/ui/app_ui_tokens.dart';
import '../../../../shared/ui/inviteme_brand_logo.dart';
import '../../domain/entities/guest_models.dart';
import '../providers/guest_providers.dart';
import '../widgets/studio_invitation_viewer.dart';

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
      unawaited(HapticFeedback.selectionClick());
      setState(() {
        _inputController.text = text;
        _inputError = null;
      });
    }
  }

  Future<void> _scanInvitationQr() async {
    final result = await ref.read(qrScannerServiceProvider).scanQr();
    if (!mounted) return;
    switch (result.status) {
      case QrScanStatus.scanned:
        final value = result.rawValue ?? '';
        if (value.isEmpty) return;
        unawaited(HapticFeedback.selectionClick());
        setState(() {
          _inputController.text = value;
          _inputError = null;
        });
        _openInvitation();
      case QrScanStatus.cancelled:
        return;
      case QrScanStatus.unsupported:
        setState(() {
          _inputError =
              'Quét QR bằng camera hỗ trợ trên ứng dụng điện thoại. Hãy dán link thiệp vào ô trên.';
        });
      case QrScanStatus.failed:
        setState(() {
          _inputError = result.errorMessage ??
              'Không thể mở camera quét QR. Hãy dán đường link thiệp vào ô trên.';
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
    final webBaseUrl = ref.watch(studioWebBaseUrlProvider);
    final apiOrigin = ref.watch(studioApiOriginProvider);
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
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.chevron_left_rounded,
                        size: 24,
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
                  horizontal: 11,
                  vertical: 7,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                side: BorderSide(color: ui.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              icon: const Icon(Icons.login_rounded, size: 14),
              label: const Text('Chủ tiệc', style: TextStyle(fontSize: 12)),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              children: [
                UiSectionCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Mở thiệp cưới nhanh',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: ui.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Dán link Zalo/SMS, link báo hỷ hoặc mã trên thiệp giấy để xem lịch trình, RSVP và lấy vé QR.',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: ui.textMuted,
                        ),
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
                            child: Text(
                              'Dán',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: ui.roseAccent,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      UiPrimaryButton(
                        label: 'Mở thiệp mời',
                        icon: Icons.mail_outline_rounded,
                        tone: UiButtonTone.brand,
                        onPressed: _openInvitation,
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _scanInvitationQr,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: ui.textPrimary,
                          side: BorderSide(color: ui.border),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(
                          Icons.qr_code_scanner_rounded,
                          size: 18,
                        ),
                        label: const Text(
                          'Quét mã QR trên thiệp',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                UiSectionHeading('Thiệp đã lưu trên máy (${saved.length})'),
                const SizedBox(height: 12),
                if (saved.isEmpty)
                  const UiEmptyStateCard(
                    icon: Icons.favorite_border_rounded,
                    title: 'Ví thiệp đang trống',
                    subtitle:
                        'Khi bạn mở một thiệp mời, thiệp sẽ tự động lưu tại đây để ngày tiệc mở lại Vé QR & Sơ đồ bàn chỉ với 1 chạm.',
                  )
                else
                  Column(
                    children: [
                      for (var i = 0; i < saved.length; i++) ...[
                        if (i > 0) const SizedBox(height: 12),
                        UiSectionCard(
                          child: InkWell(
                            onTap: () => context.push(
                              RoutePaths.guestInvitePath(saved[i].token),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Container(
                                          width: 44,
                                          height: 44,
                                          decoration: BoxDecoration(
                                            color: ui.roseTintBg,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: saved[i].coverImageUrl !=
                                                      null &&
                                                  saved[i]
                                                      .coverImageUrl!
                                                      .trim()
                                                      .isNotEmpty
                                              ? StudioSmartImage(
                                                  rawUrl:
                                                      saved[i].coverImageUrl,
                                                  webBaseUrl: webBaseUrl,
                                                  apiOrigin: apiOrigin,
                                                  width: 44,
                                                  height: 44,
                                                  fit: BoxFit.cover,
                                                  placeholderColor:
                                                      ui.roseTintBg,
                                                  errorWidget: Icon(
                                                    Icons.favorite_rounded,
                                                    size: 18,
                                                    color: ui.roseAccent,
                                                  ),
                                                )
                                              : Icon(
                                                  Icons.favorite_rounded,
                                                  size: 18,
                                                  color: ui.roseAccent,
                                                ),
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
                                              style: editorialTextStyle(
                                                context,
                                                fontSize: 21,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              [
                                                if (saved[i]
                                                    .recipientName
                                                    .isNotEmpty)
                                                  saved[i].recipientName,
                                                if (saved[i].venueName !=
                                                        null &&
                                                    saved[i]
                                                        .venueName!
                                                        .isNotEmpty)
                                                  saved[i].venueName!,
                                              ].join(' · '),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: ui.textMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Xóa khỏi ví',
                                        visualDensity: VisualDensity.compact,
                                        icon: Icon(
                                          Icons.close_rounded,
                                          size: 17,
                                          color: ui.textMuted,
                                        ),
                                        onPressed: () => ref
                                            .read(
                                              guestWalletProvider.notifier,
                                            )
                                            .remove(saved[i].token),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _WalletQuickPill(
                                          icon: Icons.qr_code_2_rounded,
                                          label: 'Vé QR',
                                          onTap: () => context.push(
                                            '${RoutePaths.guestInvitePath(saved[i].token)}?tab=2',
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _WalletQuickPill(
                                          icon: Icons.table_restaurant_outlined,
                                          label: 'Sơ đồ bàn',
                                          onTap: () => context.push(
                                            '${RoutePaths.guestInvitePath(saved[i].token)}?tab=3',
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WalletQuickPill extends StatelessWidget {
  const _WalletQuickPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Material(
      color: ui.surfaceMuted,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(11),
        side: BorderSide(color: ui.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: ui.textPrimary),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: ui.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
