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
import '../../../guest/domain/entities/guest_models.dart';
import '../widgets/login_form.dart';

enum _EntryRoleTab { host, guest }

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  _EntryRoleTab _role = _EntryRoleTab.host;
  final _inviteLinkController = TextEditingController();
  String? _linkError;

  @override
  void dispose() {
    _inviteLinkController.dispose();
    super.dispose();
  }

  Future<void> _pasteInviteLink() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text != null && text.isNotEmpty) {
      unawaited(HapticFeedback.selectionClick());
      setState(() {
        _inviteLinkController.text = text;
        _linkError = null;
      });
    }
  }

  Future<void> _scanGuestQr() async {
    final result = await ref.read(qrScannerServiceProvider).scanQr();
    if (!mounted) return;
    switch (result.status) {
      case QrScanStatus.scanned:
        final value = result.rawValue ?? '';
        if (value.isEmpty) return;
        unawaited(HapticFeedback.selectionClick());
        setState(() {
          _inviteLinkController.text = value;
          _linkError = null;
        });
        _openGuestLink();
      case QrScanStatus.cancelled:
        return;
      case QrScanStatus.unsupported:
        setState(() {
          _linkError =
              'Quét QR bằng camera hỗ trợ trên ứng dụng điện thoại. Hãy dán link thiệp vào ô trên.';
        });
      case QrScanStatus.failed:
        setState(() {
          _linkError = result.errorMessage ??
              'Không thể mở camera quét QR. Hãy dán đường link thiệp vào ô trên.';
        });
    }
  }

  void _openGuestLink() {
    final raw = _inviteLinkController.text;
    final slug = GuestAnnouncementSlugParser.extractSlug(raw);
    if (slug != null && slug.isNotEmpty) {
      setState(() => _linkError = null);
      context.push(RoutePaths.guestAnnouncementPath(slug));
      return;
    }
    final token = GuestInvitationTokenParser.extractToken(raw);
    if (token == null || token.isEmpty) {
      setState(() {
        _linkError = 'Hãy dán đường link thiệp mời hoặc mã thiệp hợp lệ.';
      });
      return;
    }
    setState(() => _linkError = null);
    context.push(RoutePaths.guestInvitePath(token));
  }

  @override
  Widget build(BuildContext context) {
    final env = ref.watch(envConfigProvider);
    final ui = context.ui;

    return Scaffold(
      backgroundColor: ui.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: InviteMeBrandLogo(
                      size: BrandLogoSize.xl,
                      markOnly: true,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    env.flavor.appTitle,
                    textAlign: TextAlign.center,
                    style: editorialTextStyle(
                      context,
                      fontSize: 32,
                      fontWeight: FontWeight.w600,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Thiệp cưới điện tử & điều hành ngày trọng đại',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13.5, color: ui.textMuted),
                  ),
                  const SizedBox(height: 26),

                  // Clean Pure-White Role Switcher
                  UiSegmentedControl<_EntryRoleTab>(
                    selected: _role,
                    items: const [
                      (value: _EntryRoleTab.host, label: 'Chủ tiệc / Co-host'),
                      (value: _EntryRoleTab.guest, label: 'Khách mời'),
                    ],
                    onChanged: (v) => setState(() => _role = v),
                  ),
                  const SizedBox(height: 16),

                  if (_role == _EntryRoleTab.host) ...[
                    const UiSectionCard(
                      padding: EdgeInsets.all(20),
                      child: LoginForm(),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: TextButton.icon(
                        onPressed: () => context.push(RoutePaths.guestWallet),
                        style: TextButton.styleFrom(
                          foregroundColor: ui.roseAccent,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                        icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                        label: const Text(
                          'Bạn là khách mời? Mở Ví thiệp & Vé QR',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ] else ...[
                    UiSectionCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Mở thiệp cưới của bạn',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: ui.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Không cần tài khoản — dán link thiệp từ Zalo/SMS để xem lịch trình, xác nhận RSVP và lấy vé QR.',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.4,
                              color: ui.textMuted,
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _inviteLinkController,
                            textInputAction: TextInputAction.go,
                            onSubmitted: (_) => _openGuestLink(),
                            decoration: InputDecoration(
                              labelText: 'Link thiệp mời hoặc mã thiệp',
                              hintText: 'https://inviteme.vn/invite/...',
                              errorText: _linkError,
                              prefixIcon:
                                  const Icon(Icons.link_rounded, size: 18),
                              suffixIcon: TextButton(
                                onPressed: _pasteInviteLink,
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
                            label: 'Mở thiệp ngay',
                            icon: Icons.mail_outline_rounded,
                            tone: UiButtonTone.brand,
                            onPressed: _openGuestLink,
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: _scanGuestQr,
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
                    const SizedBox(height: 12),
                    UiSectionCard(
                      backgroundColor: ui.surfaceMuted,
                      elevated: false,
                      child: InkWell(
                        onTap: () => context.push(RoutePaths.guestWallet),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.wallet_outlined,
                                size: 19,
                                color: ui.textPrimary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Xem ví thiệp đã lưu trên máy',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: ui.textPrimary,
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
