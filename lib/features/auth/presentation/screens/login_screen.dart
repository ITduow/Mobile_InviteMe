import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/env_config.dart';
import '../../../../core/router/route_names.dart';
import '../../../../shared/ui/app_ui_components.dart';
import '../../../../shared/ui/app_ui_tokens.dart';
import '../../../../shared/ui/inviteme_brand_logo.dart';
import '../widgets/login_form.dart';

class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final env = ref.watch(envConfigProvider);
    final ui = context.ui;

    return Scaffold(
      backgroundColor: ui.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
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
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: ui.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Đăng nhập cho Cô dâu / Chú rể & Đồng tổ chức',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: ui.textMuted),
                  ),
                  const SizedBox(height: 24),
                  const UiSectionCard(
                    padding: EdgeInsets.all(18),
                    child: LoginForm(),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(child: Divider(color: ui.divider)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          'KHÁCH MỜI',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.0,
                            color: ui.textMuted,
                          ),
                        ),
                      ),
                      Expanded(child: Divider(color: ui.divider)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  UiDashedActionButton(
                    icon: Icons.qr_code_2_rounded,
                    label: 'Tôi là Khách mời · Mở thiệp & Vé QR',
                    onPressed: () => context.push(RoutePaths.guestWallet),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Không cần tài khoản — chỉ cần dán link hoặc mã thiệp.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: ui.textMuted),
                  ),
                  if (!env.flavor.isProd) ...[
                    const SizedBox(height: 20),
                    Text(
                      '${env.flavor.name.toUpperCase()} · ${env.apiBaseUrl}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        color: ui.textMuted,
                        fontFeatures: AppUiTokens.tabularNums,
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
