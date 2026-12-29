import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/domain/entities/auth_session.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/guest/presentation/screens/guest_announcement_screen.dart';
import '../../features/guest/presentation/screens/guest_invitation_shell_screen.dart';
import '../../features/guest/presentation/screens/guest_wallet_screen.dart';
import '../../features/ops/presentation/screens/wedding_ops_shell_screen.dart';
import '../../features/weddings/presentation/screens/wedding_list_screen.dart';
import 'deep_link_parser.dart';
import 'route_names.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authListenable = ValueNotifier<AsyncValue<AuthSession?>>(
    ref.read(authSessionProvider),
  );

  ref.listen<AsyncValue<AuthSession?>>(
    authSessionProvider,
    (_, next) => authListenable.value = next,
  );

  ref.onDispose(authListenable.dispose);

  final router = GoRouter(
    initialLocation: RoutePaths.splash,
    debugLogDiagnostics: kDebugMode,
    refreshListenable: authListenable,
    redirect: (context, state) {
      final deepLinkTarget = resolveDeepLinkPath(state.uri);
      if (deepLinkTarget != null) {
        return deepLinkTarget;
      }

      final authState = authListenable.value;
      final location = state.matchedLocation;

      // Guest wallet & invitation routes are always public (no login required).
      final isPublicGuestRoute = location == RoutePaths.guestWallet ||
          location.startsWith('${RoutePaths.guestWallet}/');
      if (isPublicGuestRoute) {
        return null;
      }

      if (authState.isLoading || authState.hasError) {
        return location == RoutePaths.splash ? null : RoutePaths.splash;
      }

      final isAuthenticated = authState.valueOrNull != null;
      final isAuthRoute =
          location == RoutePaths.login || location == RoutePaths.splash;

      if (!isAuthenticated) {
        return location == RoutePaths.login ? null : RoutePaths.login;
      }

      if (isAuthenticated && isAuthRoute) {
        return RoutePaths.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: RoutePaths.splash,
        name: RouteNames.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: RoutePaths.login,
        name: RouteNames.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: RoutePaths.guestWallet,
        name: RouteNames.guestWallet,
        builder: (context, state) => const GuestWalletScreen(),
      ),
      GoRoute(
        path: RoutePaths.guestInvite,
        name: RouteNames.guestInvite,
        builder: (context, state) => GuestInvitationShellScreen(
          token: state.pathParameters['token'] ?? '',
          initialTab:
              int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: RoutePaths.guestAnnouncement,
        name: RouteNames.guestAnnouncement,
        builder: (context, state) => GuestAnnouncementScreen(
          slug: state.pathParameters['slug'] ?? '',
        ),
      ),
      GoRoute(
        path: RoutePaths.home,
        name: RouteNames.home,
        builder: (context, state) => const WeddingListScreen(),
      ),
      GoRoute(
        path: RoutePaths.weddingOps,
        name: RouteNames.weddingOps,
        builder: (context, state) => WeddingOpsShellScreen(
          weddingId: state.pathParameters['weddingId'] ?? '',
          initialSubTab: state.uri.queryParameters['subTab'],
        ),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('Không tìm thấy trang: ${state.uri}'),
      ),
    ),
  );

  ref.onDispose(router.dispose);
  return router;
});
