import 'route_names.dart';

/// Maps external deep links (e.g. from Zalo/SMS/Browser) into internal GoRouter paths.
///
/// Supported patterns:
/// - `https://inviteme.vn/invite/<token>` (and `/i/<token>`, optional `?tab=2`)
/// - `https://inviteme.vn/bao-hy/<slug>` (and `/announcements/<slug>`, `/a/<slug>`)
/// - `inviteme://invite/<token>` & `inviteme://bao-hy/<slug>`
/// - Path-only forms `/invite/<token>`, `/i/<token>`, `/bao-hy/<slug>`, `/announcements/<slug>`
String? resolveDeepLinkPath(Uri uri) {
  final scheme = uri.scheme.toLowerCase();
  final host = uri.host.toLowerCase();
  final segments =
      uri.pathSegments.where((s) => s.trim().isNotEmpty).toList();

  // Custom scheme: inviteme://invite/<token> or inviteme://bao-hy/<slug>
  if (scheme == 'inviteme') {
    if ((host == 'invite' || host == 'i') && segments.isNotEmpty) {
      return _withOptionalTab(
        RoutePaths.guestInvitePath(Uri.decodeComponent(segments.first)),
        uri,
      );
    }
    if ((host == 'bao-hy' || host == 'announcements' || host == 'a') &&
        segments.isNotEmpty) {
      return RoutePaths.guestAnnouncementPath(
        Uri.decodeComponent(segments.first),
      );
    }
    if (host == 'guest' && segments.isEmpty) {
      return RoutePaths.guestWallet;
    }
  }

  if (segments.length >= 2) {
    final prefix = segments[0].toLowerCase();
    final value = Uri.decodeComponent(segments[1]).trim();
    if (value.isNotEmpty) {
      if (prefix == 'invite' || prefix == 'i') {
        return _withOptionalTab(RoutePaths.guestInvitePath(value), uri);
      }
      if (prefix == 'bao-hy' || prefix == 'announcements' || prefix == 'a') {
        return RoutePaths.guestAnnouncementPath(value);
      }
    }
  }

  return null;
}

String _withOptionalTab(String basePath, Uri uri) {
  final tab = uri.queryParameters['tab']?.trim();
  if (tab != null && int.tryParse(tab) != null) {
    return '$basePath?tab=$tab';
  }
  return basePath;
}
