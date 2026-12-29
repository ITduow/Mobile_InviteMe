import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/env_config.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_provider.dart';

class InviteMeApp extends ConsumerWidget {
  const InviteMeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final env = ref.watch(envConfigProvider);
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: env.flavor.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) {
        final content = child ?? const SizedBox.shrink();
        if (!kIsWeb) return content;

        // On wide desktop browsers, present the mobile app inside a crisp
        // 430px iPhone-proportioned shell instead of stretching to 1280px+.
        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth <= 500) return content;
            final isDark = Theme.of(context).brightness == Brightness.dark;
            const mobileWidth = 430.0;
            final mq = MediaQuery.of(context);
            return ColoredBox(
              color: isDark
                  ? const Color(0xFF07080B)
                  : const Color(0xFFECEEF2),
              child: Center(
                child: Container(
                  width: mobileWidth,
                  height: constraints.maxHeight,
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    border: Border.symmetric(
                      vertical: BorderSide(
                        color: isDark
                            ? const Color(0xFF23252C)
                            : const Color(0xFFDCDFE6),
                      ),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: isDark ? 0.45 : 0.08,
                        ),
                        blurRadius: 32,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: MediaQuery(
                    data: mq.copyWith(
                      size: Size(mobileWidth, constraints.maxHeight),
                    ),
                    child: content,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
