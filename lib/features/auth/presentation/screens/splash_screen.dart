import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/ui/app_ui_components.dart';
import '../../../../shared/ui/app_ui_tokens.dart';
import '../../../../shared/ui/inviteme_brand_logo.dart';
import '../providers/auth_providers.dart';

class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionState = ref.watch(authSessionProvider);
    final ui = context.ui;

    return Scaffold(
      backgroundColor: ui.bg,
      body: Center(
        child: sessionState.when(
          loading: () => _BrandLoading(ui: ui),
          data: (_) => _BrandLoading(ui: ui),
          error: (error, _) => Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline_rounded, size: 36, color: ui.redText),
                  const SizedBox(height: 12),
                  Text(
                    error.toString(),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: ui.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  UiPrimaryButton(
                    label: 'Thử lại',
                    onPressed: () => ref.invalidate(authSessionProvider),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandLoading extends StatelessWidget {
  const _BrandLoading({required this.ui});

  final AppUiTokens ui;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const InviteMeBrandLogo(size: BrandLogoSize.xl, markOnly: true),
        const SizedBox(height: 16),
        SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: ui.textMuted,
          ),
        ),
      ],
    );
  }
}
