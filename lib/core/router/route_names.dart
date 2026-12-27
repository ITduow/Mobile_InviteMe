abstract final class RoutePaths {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String home = '/home';
  static const String guestWallet = '/guest';
  static const String guestInvite = '/guest/invite/:token';
  static const String weddingOps = '/weddings/:weddingId';

  static String guestInvitePath(String token) =>
      '/guest/invite/${Uri.encodeComponent(token)}';

  static String weddingOpsPath(String weddingId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}';
}

abstract final class RouteNames {
  static const String splash = 'splash';
  static const String login = 'login';
  static const String home = 'home';
  static const String guestWallet = 'guestWallet';
  static const String guestInvite = 'guestInvite';
  static const String weddingOps = 'weddingOps';
}
