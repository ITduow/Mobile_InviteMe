import 'dart:math' as math;
import 'package:equatable/equatable.dart';

/// Extracts the guest invitation token from a full InviteMe URL, QR payload,
/// or raw token string.
abstract final class GuestInvitationTokenParser {
  static String? extractToken(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return null;

    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.hasScheme) {
      final queryToken =
          (uri.queryParameters['token'] ?? uri.queryParameters['code'])?.trim();
      if (queryToken != null && queryToken.isNotEmpty) {
        return queryToken;
      }
      final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
      if (segments.isNotEmpty) {
        final inviteIdx = segments.indexWhere(
          (s) =>
              s == 'invite' ||
              s == 'i' ||
              s == 'guest-invitations' ||
              s == 'rsvp',
        );
        if (inviteIdx >= 0 && inviteIdx + 1 < segments.length) {
          final candidate = Uri.decodeComponent(segments[inviteIdx + 1]).trim();
          return candidate.isEmpty ? null : candidate;
        }
        final last = Uri.decodeComponent(segments.last).trim();
        return last.isEmpty ? null : last;
      }
    }

    // Also handle relative paths like `/invite/abc123`
    if (trimmed.contains('/')) {
      final parts = trimmed
          .split('?')
          .first
          .split('#')
          .first
          .split('/')
          .where((s) => s.isNotEmpty)
          .toList();
      if (parts.isEmpty) return null;
      return Uri.decodeComponent(parts.last).trim();
    }

    return trimmed;
  }
}

/// Detects public wedding announcement links such as
/// `/announcements/:slug`, `/announcement/:slug`, `/bao-hy/:slug`,
/// or `/public/weddings/:slug/announcement`.
abstract final class GuestAnnouncementSlugParser {
  static String? extractSlug(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return null;

    final uri = Uri.tryParse(trimmed);
    final segments = uri != null && uri.hasScheme
        ? uri.pathSegments.where((s) => s.isNotEmpty).toList()
        : trimmed
            .split('?')
            .first
            .split('#')
            .first
            .split('/')
            .where((s) => s.isNotEmpty)
            .toList();

    for (var i = 0; i < segments.length; i++) {
      final seg = segments[i].toLowerCase();
      if ((seg == 'announcements' ||
              seg == 'announcement' ||
              seg == 'bao-hy' ||
              seg == 'tin-vui') &&
          i + 1 < segments.length) {
        final slug = Uri.decodeComponent(segments[i + 1]).trim();
        return slug.isEmpty ? null : slug;
      }
      if (seg == 'announcement' && i > 0) {
        final prev = Uri.decodeComponent(segments[i - 1]).trim();
        if (prev.isNotEmpty && prev.toLowerCase() != 'weddings') {
          return prev;
        }
      }
    }
    return null;
  }
}

final class PublicAnnouncementDetail extends Equatable {
  const PublicAnnouncementDetail({
    required this.slug,
    required this.weddingTitle,
    required this.headline,
    required this.coupleNames,
    required this.message,
    this.ceremonyDateText,
    this.coverImageUrl,
    this.groomFamilyLabel,
    this.brideFamilyLabel,
    this.showFamilyInfo = false,
    this.allowWishes = true,
  });

  factory PublicAnnouncementDetail.fromJson(
    String fallbackSlug,
    Map<String, dynamic> json,
  ) {
    final content = json['content'] is Map<String, dynamic>
        ? json['content'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return PublicAnnouncementDetail(
      slug: (json['slug'] ?? fallbackSlug).toString(),
      weddingTitle: (json['weddingTitle'] ?? 'Thiệp Báo Hỷ').toString(),
      headline: (content['headline'] ?? 'Trân trọng báo tin vui').toString(),
      coupleNames: (content['coupleNames'] ?? json['weddingTitle'] ?? '').toString(),
      message: (content['message'] ?? '').toString(),
      ceremonyDateText: content['ceremonyDateText'] as String?,
      coverImageUrl: content['coverImageUrl'] as String?,
      groomFamilyLabel: content['groomFamilyLabel'] as String?,
      brideFamilyLabel: content['brideFamilyLabel'] as String?,
      showFamilyInfo: content['showFamilyInfo'] == true,
      allowWishes: content['allowWishes'] != false,
    );
  }

  final String slug;
  final String weddingTitle;
  final String headline;
  final String coupleNames;
  final String message;
  final String? ceremonyDateText;
  final String? coverImageUrl;
  final String? groomFamilyLabel;
  final String? brideFamilyLabel;
  final bool showFamilyInfo;
  final bool allowWishes;

  @override
  List<Object?> get props => [
        slug,
        weddingTitle,
        headline,
        coupleNames,
        message,
        ceremonyDateText,
        allowWishes,
      ];
}

final class SavedGuestInvitation extends Equatable {
  const SavedGuestInvitation({
    required this.token,
    required this.title,
    required this.recipientName,
    this.venueName,
    this.startsAt,
    this.coverImageUrl,
    required this.savedAt,
  });

  factory SavedGuestInvitation.fromJson(Map<String, dynamic> json) {
    return SavedGuestInvitation(
      token: (json['token'] ?? '').toString(),
      title: (json['title'] ?? 'Thiệp mời đám cưới').toString(),
      recipientName: (json['recipientName'] ?? '').toString(),
      venueName: json['venueName'] as String?,
      startsAt: json['startsAt'] as String?,
      coverImageUrl: json['coverImageUrl'] as String?,
      savedAt: DateTime.tryParse((json['savedAt'] ?? '').toString()) ??
          DateTime.now(),
    );
  }

  final String token;
  final String title;
  final String recipientName;
  final String? venueName;
  final String? startsAt;
  final String? coverImageUrl;
  final DateTime savedAt;

  Map<String, dynamic> toJson() => {
        'token': token,
        'title': title,
        'recipientName': recipientName,
        'venueName': venueName,
        'startsAt': startsAt,
        if (coverImageUrl != null && coverImageUrl!.trim().isNotEmpty)
          'coverImageUrl': coverImageUrl,
        'savedAt': savedAt.toIso8601String(),
      };

  @override
  List<Object?> get props => [
        token,
        title,
        recipientName,
        venueName,
        startsAt,
        coverImageUrl,
      ];
}

/// Parses a CSS hex color string (`#RGB`, `#RRGGBB`, `#AARRGGBB`) into a 32-bit ARGB int.
int? parseStudioHexArgb(String? raw) {
  if (raw == null) return null;
  var value = raw.trim();
  if (value.isEmpty || value == 'transparent') return null;
  if (value.startsWith('#')) {
    value = value.substring(1);
  }
  if (value.length == 3) {
    value = '${value[0]}${value[0]}${value[1]}${value[1]}${value[2]}${value[2]}';
  }
  if (value.length == 6) {
    value = 'FF$value';
  }
  if (value.length != 8) return null;
  return int.tryParse(value, radix: 16);
}

/// Resolves relative Studio and backend media image paths:
/// - `/media/...` and `/api/...` resolve against [apiOrigin] (falling back to [webBaseUrl]).
/// - Localhost/loopback URLs pointing to `/media/...` or `/api/...` are rewritten
///   to [apiOrigin] when provided so real devices can load seeded/dev media.
/// - Other `/...` paths (such as `/images/template-studio/...`) resolve against [webBaseUrl].
/// - External `http(s)` and `data:` URLs are kept intact.
String? resolveStudioImageUrl(
  String? raw,
  String webBaseUrl, {
  String apiOrigin = '',
}) {
  if (raw == null) return null;
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  if (trimmed.startsWith('data:')) {
    return trimmed;
  }

  final cleanApiOrigin = apiOrigin.trim().replaceAll(RegExp(r'/+$'), '');
  final cleanWebBase = webBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');

  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    final uri = Uri.tryParse(trimmed);
    if (uri != null && cleanApiOrigin.isNotEmpty) {
      final host = uri.host.toLowerCase();
      final isLoopback =
          host == 'localhost' || host == '127.0.0.1' || host == '10.0.2.2';
      if (isLoopback &&
          (uri.path.startsWith('/media/') || uri.path.startsWith('/api/'))) {
        final query = uri.hasQuery ? '?${uri.query}' : '';
        return '$cleanApiOrigin${uri.path}$query';
      }
    }
    return trimmed;
  }

  if (trimmed.startsWith('/media/') || trimmed.startsWith('/api/')) {
    if (cleanApiOrigin.isNotEmpty) return '$cleanApiOrigin$trimmed';
    if (cleanWebBase.isNotEmpty) return '$cleanWebBase$trimmed';
    return trimmed;
  }

  if (trimmed.startsWith('media/')) {
    final withSlash = '/$trimmed';
    if (cleanApiOrigin.isNotEmpty) return '$cleanApiOrigin$withSlash';
    if (cleanWebBase.isNotEmpty) return '$cleanWebBase$withSlash';
    return withSlash;
  }

  if (trimmed.startsWith('/')) {
    if (cleanWebBase.isNotEmpty) return '$cleanWebBase$trimmed';
    if (cleanApiOrigin.isNotEmpty) return '$cleanApiOrigin$trimmed';
    return trimmed;
  }
  return trimmed;
}

/// Maps built-in InviteMe Template Studio asset paths
/// (`/images/template-studio/...` and `/images/templates/...`) to their bundled
/// Flutter asset path so invitations render crisp images instantaneously and
/// offline without depending on an external static web host.
///
/// Built-in `.svg` decorations are pre-rasterized as `<name>.svg.png`.
String? resolveBundledStudioAssetPath(String? raw) {
  if (raw == null) return null;
  final trimmed = raw.trim();
  if (trimmed.isEmpty || trimmed.startsWith('data:')) return null;

  String pathOnly;
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return null;
    pathOnly = uri.path;
  } else {
    pathOnly = trimmed.split('?').first.split('#').first;
  }

  if (!pathOnly.startsWith('/images/template-studio/') &&
      !pathOnly.startsWith('/images/templates/')) {
    return null;
  }

  final lower = pathOnly.toLowerCase();
  if (lower.endsWith('.webp') ||
      lower.endsWith('.png') ||
      lower.endsWith('.jpg') ||
      lower.endsWith('.jpeg')) {
    return 'assets$pathOnly';
  }
  if (lower.endsWith('.svg')) {
    return 'assets$pathOnly.png';
  }
  return null;
}

final class StudioCover extends Equatable {
  const StudioCover({
    required this.enabled,
    this.style,
    this.opening,
    this.background,
    this.names,
    this.date,
    this.decoration,
    this.particles,
  });

  factory StudioCover.fromJson(Map<String, dynamic> json) {
    return StudioCover(
      enabled: json['enabled'] == true,
      style: json['style']?.toString(),
      opening: json['opening']?.toString(),
      background: json['background']?.toString(),
      names: json['names']?.toString(),
      date: json['date']?.toString(),
      decoration: json['decoration']?.toString(),
      particles: json['particles']?.toString(),
    );
  }

  final bool enabled;
  final String? style;
  final String? opening;
  final String? background;
  final String? names;
  final String? date;
  final String? decoration;
  final String? particles;

  @override
  List<Object?> get props => [
        enabled,
        style,
        opening,
        background,
        names,
        date,
        decoration,
        particles,
      ];
}

final class StudioNode extends Equatable {
  const StudioNode({
    required this.id,
    required this.type,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    this.rotation = 0,
    this.opacity = 1,
    this.hidden = false,
    this.nodeProps = const <String, dynamic>{},
  });

  factory StudioNode.fromJson(String id, Map<String, dynamic> json) {
    final typeMap = json['type'] is Map<String, dynamic>
        ? json['type'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final resolvedType =
        (typeMap['resolvedName'] ?? json['resolvedName'] ?? 'StudioUnknown')
            .toString();
    final rawProps = json['props'] is Map<String, dynamic>
        ? json['props'] as Map<String, dynamic>
        : const <String, dynamic>{};

    return StudioNode(
      id: id,
      type: resolvedType,
      x: (rawProps['x'] as num?)?.toDouble() ?? 0,
      y: (rawProps['y'] as num?)?.toDouble() ?? 0,
      width: (rawProps['width'] as num?)?.toDouble() ?? 0,
      height: (rawProps['height'] as num?)?.toDouble() ?? 0,
      rotation: (rawProps['rotation'] as num?)?.toDouble() ?? 0,
      opacity: ((rawProps['opacity'] as num?)?.toDouble() ?? 1).clamp(0.0, 1.0),
      hidden: json['hidden'] == true,
      nodeProps: Map<String, dynamic>.unmodifiable(rawProps),
    );
  }

  final String id;
  final String type;
  final double x;
  final double y;
  final double width;
  final double height;
  final double rotation;
  final double opacity;
  final bool hidden;
  final Map<String, dynamic> nodeProps;

  String get text => (nodeProps['text'] ?? '').toString();
  String? get title => nodeProps['title']?.toString();
  String? get color => nodeProps['color']?.toString();
  String? get background => nodeProps['background']?.toString();
  String? get accent => nodeProps['accent']?.toString();
  String? get borderColor => nodeProps['borderColor']?.toString();
  double get borderWidth => (nodeProps['borderWidth'] as num?)?.toDouble() ?? 0;
  double get borderRadius => (nodeProps['borderRadius'] as num?)?.toDouble() ?? 0;
  double get fontSize => (nodeProps['fontSize'] as num?)?.toDouble() ?? 16;
  String? get fontFamily => nodeProps['fontFamily']?.toString();
  String? get fontWeight => nodeProps['fontWeight']?.toString();
  String? get fontStyle => nodeProps['fontStyle']?.toString();
  double get lineHeight => (nodeProps['lineHeight'] as num?)?.toDouble() ?? 1.25;
  double get letterSpacing => (nodeProps['letterSpacing'] as num?)?.toDouble() ?? 0;
  String get textAlign => (nodeProps['textAlign'] ?? 'center').toString();
  String? get src => nodeProps['src']?.toString();
  String get objectFit => (nodeProps['objectFit'] ?? 'cover').toString();
  String? get action => nodeProps['action']?.toString();
  String? get address => nodeProps['address']?.toString();
  String? get eventDate => nodeProps['eventDate']?.toString();
  String? get eventTime => nodeProps['eventTime']?.toString();
  String? get timezone => nodeProps['timezone']?.toString();
  List<String> get images {
    final raw = nodeProps['images'];
    if (raw is! List) return const <String>[];
    return raw
        .map((e) => e?.toString().trim() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
  }

  @override
  List<Object?> get props => [id, type, x, y, width, height, rotation, opacity, hidden];
}

final class StudioDocument extends Equatable {
  const StudioDocument({
    required this.width,
    required this.height,
    required this.background,
    required this.nodes,
    this.templateId,
    this.schemaVersion = 1,
    this.cover,
    this.rawJson,
  });

  static StudioDocument? tryFromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final rawNodes = raw['nodes'];
    if (rawNodes is! Map<String, dynamic> || rawNodes.isEmpty) return null;

    final root = rawNodes['ROOT'] is Map<String, dynamic>
        ? rawNodes['ROOT'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final rootProps = root['props'] is Map<String, dynamic>
        ? root['props'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final orderedIds = <String>[];
    if (root['nodes'] is List) {
      for (final item in root['nodes'] as List) {
        final id = item?.toString();
        if (id != null && id.isNotEmpty && rawNodes[id] is Map<String, dynamic>) {
          orderedIds.add(id);
        }
      }
    }
    if (orderedIds.isEmpty) {
      for (final entry in rawNodes.entries) {
        if (entry.key != 'ROOT' && entry.value is Map<String, dynamic>) {
          orderedIds.add(entry.key);
        }
      }
    }

    final parsedNodes = <StudioNode>[];
    for (final id in orderedIds) {
      final nodeJson = rawNodes[id];
      if (nodeJson is Map<String, dynamic>) {
        final node = StudioNode.fromJson(id, nodeJson);
        if (!node.hidden) {
          parsedNodes.add(node);
        }
      }
    }

    final rawCover = rootProps['cover'];
    final cover = rawCover is Map<String, dynamic>
        ? StudioCover.fromJson(rawCover)
        : null;

    final width = ((rootProps['width'] as num?)?.toDouble() ?? 480).clamp(240.0, 2000.0);
    final height = ((rootProps['height'] as num?)?.toDouble() ?? 1200).clamp(320.0, 20000.0);

    return StudioDocument(
      templateId: raw['templateId']?.toString(),
      schemaVersion: (raw['schemaVersion'] as num?)?.toInt() ?? 1,
      width: width,
      height: height,
      background: (rootProps['background'] ?? '#fffbf6').toString(),
      cover: cover,
      nodes: parsedNodes,
      rawJson: raw,
    );
  }

  final String? templateId;
  final int schemaVersion;
  final double width;
  final double height;
  final String background;
  final StudioCover? cover;
  final List<StudioNode> nodes;
  final Map<String, dynamic>? rawJson;

  bool get hasRenderableContent => nodes.isNotEmpty;

  @override
  List<Object?> get props => [
        templateId,
        schemaVersion,
        width,
        height,
        background,
        cover,
        nodes,
      ];
}

final class GuestInvitationDetail extends Equatable {
  const GuestInvitationDetail({
    required this.token,
    required this.weddingTitle,
    required this.recipientName,
    this.weddingSlug,
    this.honorific,
    this.greeting,
    this.venueName,
    this.venueAddress,
    this.startsAt,
    this.receptionName,
    this.mapUrl,
    this.rsvpDeadline,
    this.coupleNames,
    this.coverImageUrl,
    this.brandingBadge = false,
    this.document,
  });

  factory GuestInvitationDetail.fromJson(
    String token,
    Map<String, dynamic> json,
  ) {
    final binding = json['bindingContext'] is Map<String, dynamic>
        ? json['bindingContext'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final wedding = json['wedding'] is Map<String, dynamic>
        ? json['wedding'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final guest = json['guest'] is Map<String, dynamic>
        ? json['guest'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final reception = json['reception'] is Map<String, dynamic>
        ? json['reception'] as Map<String, dynamic>
        : const <String, dynamic>{};

    String? firstNonEmpty(List<Object?> candidates) {
      for (final c in candidates) {
        final s = c?.toString().trim();
        if (s != null && s.isNotEmpty) return s;
      }
      return null;
    }

    final coupleNames = firstNonEmpty([
      json['coupleNames'],
      binding['coupleNames'],
    ]);
    final weddingTitle = firstNonEmpty([
          json['weddingTitle'],
          coupleNames,
          binding['invitationTitle'],
          wedding['title'],
          json['title'],
        ]) ??
        'Thiệp mời đám cưới';
    final recipientName = firstNonEmpty([
          json['recipientName'],
          binding['recipientName'],
          json['recipientLabel'],
          binding['recipientLabel'],
          guest['recipientName'],
          guest['fullName'],
        ]) ??
        'Quý khách';
    final honorific = firstNonEmpty([
      json['honorific'],
      binding['honorific'],
      guest['honorific'],
    ]);

    return GuestInvitationDetail(
      token: token,
      weddingTitle: weddingTitle,
      recipientName: recipientName,
      weddingSlug: firstNonEmpty([
        json['weddingSlug'],
        wedding['slug'],
        json['slug'],
      ]),
      honorific: honorific,
      greeting: firstNonEmpty([
        json['greeting'],
        json['openingMessage'],
        binding['wordingContent'],
        json['content'],
      ]),
      venueName: firstNonEmpty([
        json['venueName'],
        binding['venueName'],
        reception['venueName'],
        wedding['venueName'],
      ]),
      venueAddress: firstNonEmpty([
        json['venueAddress'],
        binding['venueAddress'],
        reception['venueAddress'],
        wedding['venueAddress'],
      ]),
      startsAt: firstNonEmpty([
        json['startsAt'],
        binding['startsAt'],
        reception['startsAt'],
        wedding['mainEventAt'],
      ]),
      receptionName: firstNonEmpty([
        json['receptionName'],
        binding['receptionName'],
        binding['invitationTitle'],
        reception['name'],
      ]),
      mapUrl: firstNonEmpty([
        json['mapUrl'],
        binding['mapUrl'],
        reception['mapUrl'],
      ]),
      rsvpDeadline: firstNonEmpty([
        json['rsvpDeadline'],
        binding['rsvpDeadline'],
      ]),
      coupleNames: coupleNames,
      coverImageUrl: firstNonEmpty([
        json['coverImageUrl'],
        binding['coverImageUrl'],
        wedding['coverImageUrl'],
        reception['coverImageUrl'],
      ]),
      brandingBadge: json['brandingBadge'] == true,
      document: StudioDocument.tryFromJson(json['document']),
    );
  }

  final String token;
  final String weddingTitle;
  final String recipientName;
  final String? weddingSlug;
  final String? honorific;
  final String? greeting;
  final String? venueName;
  final String? venueAddress;
  final String? startsAt;
  final String? receptionName;
  final String? mapUrl;
  final String? rsvpDeadline;
  final String? coupleNames;
  final String? coverImageUrl;
  final bool brandingBadge;
  final StudioDocument? document;

  /// Best available cover image for this invitation: explicit `coverImageUrl`
  /// first, then the first photo node or album image inside the Studio document.
  String? get effectiveCoverImageUrl {
    final direct = coverImageUrl?.trim();
    if (direct != null && direct.isNotEmpty) return direct;
    final nodes = document?.nodes;
    if (nodes == null || nodes.isEmpty) return null;
    for (final node in nodes) {
      if (node.type == 'StudioImage') {
        final src = node.src?.trim();
        if (src != null &&
            src.isNotEmpty &&
            !src.toLowerCase().endsWith('.svg')) {
          return src;
        }
      }
    }
    for (final node in nodes) {
      if (node.type == 'StudioAlbum' && node.images.isNotEmpty) {
        return node.images.first;
      }
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
        'weddingTitle': weddingTitle,
        'recipientName': recipientName,
        'weddingSlug': weddingSlug,
        'honorific': honorific,
        'greeting': greeting,
        'venueName': venueName,
        'venueAddress': venueAddress,
        'startsAt': startsAt,
        'receptionName': receptionName,
        'mapUrl': mapUrl,
        'rsvpDeadline': rsvpDeadline,
        'coupleNames': coupleNames,
        if (coverImageUrl != null) 'coverImageUrl': coverImageUrl,
        'brandingBadge': brandingBadge,
        if (document?.rawJson != null) 'document': document!.rawJson,
      };

  String get addressedName {
    final trimmedHonorific = honorific?.trim() ?? '';
    final trimmedName = recipientName.trim();
    if (trimmedHonorific.isEmpty) return trimmedName;
    if (trimmedName.toLowerCase().startsWith('${trimmedHonorific.toLowerCase()} ')) {
      return trimmedName;
    }
    return '$trimmedHonorific $trimmedName';
  }

  @override
  List<Object?> get props => [
        token,
        weddingTitle,
        recipientName,
        weddingSlug,
        honorific,
        greeting,
        venueName,
        venueAddress,
        startsAt,
        receptionName,
        mapUrl,
        rsvpDeadline,
        coupleNames,
        coverImageUrl,
        brandingBadge,
        document,
      ];
}

final class GuestGiftBankAccount extends Equatable {
  const GuestGiftBankAccount({
    required this.id,
    required this.bankName,
    required this.accountNumber,
    required this.accountName,
    this.label,
    this.qrImageUrl,
    this.transferContent,
  });

  factory GuestGiftBankAccount.fromJson(Map<String, dynamic> json) {
    final account = json['account'] is Map<String, dynamic>
        ? json['account'] as Map<String, dynamic>
        : json;
    return GuestGiftBankAccount(
      id: (account['id'] ?? '').toString(),
      bankName: (account['bankName'] ?? '').toString(),
      accountNumber: (account['accountNumber'] ?? '').toString(),
      accountName: (account['accountName'] ?? '').toString(),
      label: (account['label'] ?? json['role']) as String?,
      qrImageUrl: (json['qrImageUrl'] ?? json['imageUrl']) as String?,
      transferContent: json['transferContent'] as String?,
    );
  }

  final String id;
  final String bankName;
  final String accountNumber;
  final String accountName;
  final String? label;
  final String? qrImageUrl;
  final String? transferContent;

  @override
  List<Object?> get props =>
      [id, bankName, accountNumber, accountName, label, qrImageUrl];
}

final class GuestGiftEntry extends Equatable {
  const GuestGiftEntry({
    required this.id,
    required this.status,
    required this.method,
    this.amount,
    this.itemName,
    this.itemQuantity,
    this.message,
    this.qrImageUrl,
    this.transferContent,
  });

  factory GuestGiftEntry.fromJson(Map<String, dynamic> json) {
    return GuestGiftEntry(
      id: (json['id'] ?? '').toString(),
      status: (json['status'] ?? 'PENDING').toString(),
      method: (json['method'] ?? 'QR').toString(),
      amount: (json['amount'] as num?)?.toInt(),
      itemName: json['itemName'] as String?,
      itemQuantity: (json['itemQuantity'] as num?)?.toInt(),
      message: json['message'] as String?,
      qrImageUrl: json['qrImageUrl'] as String?,
      transferContent: json['transferContent'] as String?,
    );
  }

  final String id;
  final String status;
  final String method;
  final int? amount;
  final String? itemName;
  final int? itemQuantity;
  final String? message;
  final String? qrImageUrl;
  final String? transferContent;

  @override
  List<Object?> get props => [id, status, method, amount, itemName];
}

final class GuestGiftPageData extends Equatable {
  const GuestGiftPageData({
    required this.recipientName,
    required this.weddingTitle,
    required this.qrEnabled,
    required this.accounts,
    required this.suggestedAmounts,
    required this.myGifts,
  });

  factory GuestGiftPageData.fromJson(Map<String, dynamic> json) {
    final qrCards = json['qrCards'] is List
        ? json['qrCards'] as List
        : const <dynamic>[];
    final manualCards = json['manualQrCards'] is List
        ? json['manualQrCards'] as List
        : const <dynamic>[];
    final rawAccounts = json['accounts'] is List
        ? json['accounts'] as List
        : const <dynamic>[];
    final sourceCards = qrCards.isNotEmpty
        ? qrCards
        : manualCards.isNotEmpty
            ? manualCards
            : rawAccounts;
    final rawSuggested = json['suggestedAmounts'] is List
        ? json['suggestedAmounts'] as List
        : const <dynamic>[];
    final rawGifts = json['myGifts'] is List
        ? json['myGifts'] as List
        : const <dynamic>[];

    return GuestGiftPageData(
      recipientName: (json['recipientName'] ?? '').toString(),
      weddingTitle: (json['weddingTitle'] ?? '').toString(),
      qrEnabled: json['qrEnabled'] != false,
      accounts: sourceCards
          .whereType<Map<String, dynamic>>()
          .map(GuestGiftBankAccount.fromJson)
          .toList(),
      suggestedAmounts: rawSuggested.whereType<num>().map((e) => e.toInt()).toList(),
      myGifts: rawGifts
          .whereType<Map<String, dynamic>>()
          .map(GuestGiftEntry.fromJson)
          .toList(),
    );
  }

  final String recipientName;
  final String weddingTitle;
  final bool qrEnabled;
  final List<GuestGiftBankAccount> accounts;
  final List<int> suggestedAmounts;
  final List<GuestGiftEntry> myGifts;

  @override
  List<Object?> get props =>
      [recipientName, weddingTitle, qrEnabled, accounts, myGifts];
}

final class GuestStoryWish extends Equatable {
  const GuestStoryWish({
    required this.id,
    required this.name,
    required this.message,
    required this.createdAt,
    this.likeCount = 0,
  });

  factory GuestStoryWish.fromJson(Map<String, dynamic> json) {
    return GuestStoryWish(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Khách mời').toString(),
      message: (json['message'] ?? '').toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
      likeCount: (json['likeCount'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final String name;
  final String message;
  final String createdAt;
  final int likeCount;

  @override
  List<Object?> get props => [id, name, message, createdAt, likeCount];
}

final class GuestRsvpParticipant extends Equatable {
  const GuestRsvpParticipant({
    required this.id,
    required this.fullName,
    required this.attendanceStatus,
    this.guestId,
  });

  factory GuestRsvpParticipant.fromJson(Map<String, dynamic> json) {
    return GuestRsvpParticipant(
      id: (json['id'] ?? '').toString(),
      fullName: (json['fullName'] ?? '').toString(),
      attendanceStatus: (json['attendanceStatus'] ?? 'PENDING').toString(),
      guestId: json['guestId']?.toString(),
    );
  }

  final String id;
  final String fullName;
  final String attendanceStatus;
  final String? guestId;

  @override
  List<Object?> get props => [id, fullName, attendanceStatus, guestId];
}

final class GuestRsvpAttendeeInput extends Equatable {
  const GuestRsvpAttendeeInput({
    this.participantId,
    this.guestId,
    required this.fullName,
    required this.decision,
  });

  final String? participantId;
  final String? guestId;
  final String fullName;
  final String decision;

  Map<String, dynamic> toJson() => {
        if (participantId != null && participantId!.isNotEmpty)
          'participantId': participantId,
        if (guestId != null && guestId!.isNotEmpty) 'guestId': guestId,
        'fullName': fullName.trim(),
        'decision': decision,
      };

  @override
  List<Object?> get props => [participantId, guestId, fullName, decision];
}

final class GuestRsvpData extends Equatable {
  const GuestRsvpData({
    required this.version,
    required this.status,
    required this.expectedPeople,
    required this.confirmedPartySize,
    this.note,
    this.dietaryNote,
    this.isLocked = false,
    this.hasResponded = false,
    this.pendingApproval = false,
    this.recipientName,
    this.thankYouMessage,
    this.receiptNotice,
    this.autoApproveExtraRemaining = 0,
    this.allowExtraSlotRequests = true,
    this.participants = const [],
    this.pendingExtraNames = const [],
  });

  factory GuestRsvpData.fromJson(Map<String, dynamic> json) {
    final statusRaw = (json['status'] ?? 'PENDING').toString().toUpperCase();
    final rawParticipants = json['participants'] is List
        ? json['participants'] as List
        : const <dynamic>[];
    final participants = rawParticipants
        .whereType<Map<String, dynamic>>()
        .map(GuestRsvpParticipant.fromJson)
        .toList();
    final pendingReq = json['pendingRequest'] is Map<String, dynamic>
        ? json['pendingRequest'] as Map<String, dynamic>
        : null;
    final rawExtras = pendingReq != null && pendingReq['extraAttendees'] is List
        ? pendingReq['extraAttendees'] as List
        : const <dynamic>[];
    final pendingExtras = rawExtras
        .whereType<Map<String, dynamic>>()
        .map((e) => (e['fullName'] ?? '').toString().trim())
        .where((s) => s.isNotEmpty)
        .toList();

    return GuestRsvpData(
      version: (json['version'] as num?)?.toInt() ?? 0,
      status: statusRaw,
      expectedPeople: (json['maxPeople'] as num?)?.toInt() ??
          (json['expectedPeople'] as num?)?.toInt() ??
          (json['expectedPartySize'] as num?)?.toInt() ??
          (participants.isNotEmpty ? participants.length : 1),
      confirmedPartySize: (json['confirmedPartySize'] as num?)?.toInt() ??
          (json['partySize'] as num?)?.toInt() ??
          1,
      note: json['note'] as String?,
      dietaryNote: json['dietaryNote'] as String?,
      isLocked: json['isLocked'] == true || json['locked'] == true,
      hasResponded: json['rsvpId'] != null || statusRaw != 'PENDING',
      pendingApproval: pendingReq != null ||
          json['pendingApproval'] == true ||
          json['hasPendingChangeRequest'] == true,
      recipientName: json['recipientName'] as String?,
      thankYouMessage: json['thankYouMessage'] as String?,
      receiptNotice: (json['receiptNotice'] ?? json['message']) as String?,
      autoApproveExtraRemaining:
          (json['autoApproveExtraRemaining'] as num?)?.toInt() ?? 0,
      allowExtraSlotRequests: json['allowExtraSlotRequests'] != false,
      participants: participants,
      pendingExtraNames: pendingExtras,
    );
  }

  final int version;
  final String status; // PENDING, ATTENDING, MAYBE, DECLINED
  final int expectedPeople;
  final int confirmedPartySize;
  final String? note;
  final String? dietaryNote;
  final bool isLocked;
  final bool hasResponded;
  final bool pendingApproval;
  final String? recipientName;
  final String? thankYouMessage;
  final String? receiptNotice;
  final int autoApproveExtraRemaining;
  final bool allowExtraSlotRequests;
  final List<GuestRsvpParticipant> participants;
  final List<String> pendingExtraNames;

  @override
  List<Object?> get props => [
        version,
        status,
        expectedPeople,
        confirmedPartySize,
        note,
        dietaryNote,
        isLocked,
        pendingApproval,
        autoApproveExtraRemaining,
        allowExtraSlotRequests,
        participants,
        pendingExtraNames,
      ];
}

final class GuestMapSeatAssignment extends Equatable {
  const GuestMapSeatAssignment({
    required this.position,
    this.personName,
    required this.status,
    this.tableId,
    this.tableName,
    this.seatNumber,
    this.plannedTableName,
    this.plannedSeatNumber,
  });

  factory GuestMapSeatAssignment.fromJson(Map<String, dynamic> json) {
    return GuestMapSeatAssignment(
      position: (json['position'] as num?)?.toInt() ?? 1,
      personName: json['personName'] as String?,
      status: (json['status'] ?? 'PENDING').toString(),
      tableId: json['tableId']?.toString(),
      tableName: json['tableName'] as String?,
      seatNumber: (json['seatNumber'] as num?)?.toInt(),
      plannedTableName: json['plannedTableName'] as String?,
      plannedSeatNumber: (json['plannedSeatNumber'] as num?)?.toInt(),
    );
  }

  final int position;
  final String? personName;
  final String status;
  final String? tableId;
  final String? tableName;
  final int? seatNumber;
  final String? plannedTableName;
  final int? plannedSeatNumber;

  bool get movedFromPlannedTable =>
      plannedTableName != null &&
      plannedTableName!.trim().isNotEmpty &&
      tableName != null &&
      tableName!.trim().isNotEmpty &&
      plannedTableName!.trim() != tableName!.trim();

  @override
  List<Object?> get props => [
        position,
        personName,
        status,
        tableId,
        tableName,
        seatNumber,
        plannedTableName,
        plannedSeatNumber,
      ];
}

final class GuestMapTable extends Equatable {
  const GuestMapTable({
    required this.id,
    required this.name,
    required this.capacity,
    this.side,
    this.row,
    this.column,
    this.shape = 'round',
    this.x,
    this.y,
    this.isMyTable = false,
    this.mySeatNumbers = const [],
    this.isReserve = false,
  });

  factory GuestMapTable.fromJson(Map<String, dynamic> json) {
    final rawSeats = json['mySeatNumbers'];
    final seats = rawSeats is List
        ? rawSeats.map((e) => (e as num).toInt()).toList()
        : const <int>[];
    return GuestMapTable(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      capacity: (json['capacity'] as num?)?.toInt() ?? 10,
      side: json['side'] as String?,
      row: (json['row'] as num?)?.toInt(),
      column: (json['column'] as num?)?.toInt(),
      shape: (json['shape'] ?? 'round').toString(),
      x: (json['x'] as num?)?.toDouble(),
      y: (json['y'] as num?)?.toDouble(),
      isMyTable: json['isMyTable'] == true,
      mySeatNumbers: seats,
      isReserve: json['isReserve'] == true,
    );
  }

  final String id;
  final String name;
  final int capacity;
  final String? side;
  final int? row;
  final int? column;
  final String shape;
  final double? x;
  final double? y;
  final bool isMyTable;
  final List<int> mySeatNumbers;
  final bool isReserve;

  @override
  List<Object?> get props => [
        id,
        name,
        capacity,
        side,
        row,
        column,
        shape,
        x,
        y,
        isMyTable,
        mySeatNumbers,
        isReserve,
      ];
}

final class GuestMapObject extends Equatable {
  const GuestMapObject({
    required this.id,
    required this.type,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  factory GuestMapObject.fromJson(Map<String, dynamic> json) {
    final type = (json['type'] ?? 'entrance').toString();
    final rawW = (json['width'] as num?)?.toDouble();
    final rawH = (json['height'] as num?)?.toDouble();
    final dims = guestMapObjectDimensions(type, rawW, rawH);
    return GuestMapObject(
      id: (json['id'] ?? '').toString(),
      type: type,
      x: (json['x'] as num?)?.toDouble() ?? 0,
      y: (json['y'] as num?)?.toDouble() ?? 0,
      width: dims.width,
      height: dims.height,
    );
  }

  final String id;
  final String type;
  final double x;
  final double y;
  final double width;
  final double height;

  @override
  List<Object?> get props => [id, type, x, y, width, height];
}

({double width, double height}) guestMapObjectDimensions(
  String type, [
  double? width,
  double? height,
]) {
  if (width != null && height != null && width > 0 && height > 0) {
    return (width: width, height: height);
  }
  return switch (type) {
    'stage' => (width: 250, height: 112),
    'danceFloor' => (width: 240, height: 150),
    'aisle' => (width: 88, height: 340),
    'giftTable' => (width: 164, height: 68),
    'entrance' => (width: 164, height: 56),
    _ => (width: 140, height: 64),
  };
}

final class GuestMapRect extends Equatable {
  const GuestMapRect({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    this.label,
  });

  final double x;
  final double y;
  final double width;
  final double height;
  final String? label;

  @override
  List<Object?> get props => [x, y, width, height, label];
}

final class GuestMapReception extends Equatable {
  const GuestMapReception({
    this.receptionId,
    required this.receptionName,
    this.venueName,
    this.startsAt,
    required this.seats,
    required this.tables,
    this.splitZones = true,
    this.brideTablesPerRow = 2,
    this.groomTablesPerRow = 2,
    this.receptionMode,
    this.stage,
    this.zones = const [],
    this.objects = const [],
  });

  factory GuestMapReception.fromJson(Map<String, dynamic> json) {
    final layout = json['layout'] is Map<String, dynamic>
        ? json['layout'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final rawStage = layout['stage'];
    GuestMapRect? stage;
    if (rawStage is Map<String, dynamic>) {
      final rawW = (rawStage['width'] as num?)?.toDouble();
      final rawH = (rawStage['height'] as num?)?.toDouble();
      stage = GuestMapRect(
        x: (rawStage['x'] as num?)?.toDouble() ?? 0,
        y: (rawStage['y'] as num?)?.toDouble() ?? 48,
        width: rawW != null && rawW > 0 ? rawW : 250,
        height: rawH != null && rawH > 0 ? rawH : 112,
      );
    }

    final parsedZones = <GuestMapRect>[];
    final rawZones = layout['zones'];
    if (rawZones is Map<String, dynamic>) {
      for (final entry in rawZones.entries) {
        final v = entry.value;
        if (v is Map<String, dynamic>) {
          final w = (v['width'] as num?)?.toDouble() ?? 0;
          final h = (v['height'] as num?)?.toDouble() ?? 0;
          if (w > 0 && h > 0) {
            parsedZones.add(
              GuestMapRect(
                x: (v['x'] as num?)?.toDouble() ?? 0,
                y: (v['y'] as num?)?.toDouble() ?? 0,
                width: w,
                height: h,
                label: entry.key,
              ),
            );
          }
        }
      }
    }

    final rawObjects = layout['objects'] is List
        ? layout['objects'] as List
        : const <dynamic>[];
    final parsedObjects = rawObjects
        .whereType<Map<String, dynamic>>()
        .map(GuestMapObject.fromJson)
        .toList();

    final rawSeats =
        json['seats'] is List ? json['seats'] as List : const <dynamic>[];
    final rawTables =
        json['tables'] is List ? json['tables'] as List : const <dynamic>[];

    return GuestMapReception(
      receptionId: json['receptionId']?.toString(),
      receptionName: (json['receptionName'] ?? 'Tiệc cưới').toString(),
      venueName: json['venueName'] as String?,
      startsAt: json['startsAt'] as String?,
      seats: rawSeats
          .whereType<Map<String, dynamic>>()
          .map(GuestMapSeatAssignment.fromJson)
          .toList(),
      tables: rawTables
          .whereType<Map<String, dynamic>>()
          .map(GuestMapTable.fromJson)
          .toList(),
      splitZones: layout['splitZones'] != false,
      brideTablesPerRow:
          (layout['brideTablesPerRow'] as num?)?.toInt().clamp(1, 4) ?? 2,
      groomTablesPerRow:
          (layout['groomTablesPerRow'] as num?)?.toInt().clamp(1, 4) ?? 2,
      receptionMode: layout['receptionMode'] as String?,
      stage: stage,
      zones: parsedZones,
      objects: parsedObjects,
    );
  }

  final String? receptionId;
  final String receptionName;
  final String? venueName;
  final String? startsAt;
  final List<GuestMapSeatAssignment> seats;
  final List<GuestMapTable> tables;
  final bool splitZones;
  final int brideTablesPerRow;
  final int groomTablesPerRow;
  final String? receptionMode;
  final GuestMapRect? stage;
  final List<GuestMapRect> zones;
  final List<GuestMapObject> objects;

  @override
  List<Object?> get props => [
        receptionId,
        receptionName,
        venueName,
        startsAt,
        seats,
        tables,
        splitZones,
        brideTablesPerRow,
        groomTablesPerRow,
        receptionMode,
        stage,
        zones,
        objects,
      ];
}

final class GuestSeatingMapResponse extends Equatable {
  const GuestSeatingMapResponse({
    required this.recipientName,
    this.honorific,
    required this.published,
    required this.receptions,
  });

  factory GuestSeatingMapResponse.fromJson(Map<String, dynamic> json) {
    final rawReceptions = json['receptions'] is List
        ? json['receptions'] as List
        : const <dynamic>[];
    return GuestSeatingMapResponse(
      recipientName: (json['recipientName'] ?? '').toString(),
      honorific: json['honorific'] as String?,
      published: json['published'] == true,
      receptions: rawReceptions
          .whereType<Map<String, dynamic>>()
          .map(GuestMapReception.fromJson)
          .toList(),
    );
  }

  final String recipientName;
  final String? honorific;
  final bool published;
  final List<GuestMapReception> receptions;

  @override
  List<Object?> get props => [recipientName, published, receptions];
}

final class PositionedGuestTable {
  const PositionedGuestTable({
    required this.table,
    required this.cx,
    required this.cy,
    required this.size,
  });

  final GuestMapTable table;
  final double cx;
  final double cy;
  final double size;
}

final class SeatDotPoint {
  const SeatDotPoint({
    required this.seatNumber,
    required this.x,
    required this.y,
  });

  final int seatNumber;
  final double x;
  final double y;
}

final class GuestFloorScene {
  const GuestFloorScene({
    required this.tables,
    required this.stage,
    required this.zones,
    required this.aisle,
    required this.objects,
    required this.minX,
    required this.minY,
    required this.width,
    required this.height,
  });

  final List<PositionedGuestTable> tables;
  final GuestMapRect stage;
  final List<GuestMapRect> zones;
  final GuestMapRect? aisle;
  final List<GuestMapObject> objects;
  final double minX;
  final double minY;
  final double width;
  final double height;
}

/// 1:1 parity with Web `SeatingCanvas` & `guest-seating-map.ts`
/// (`234x234` cell, `270` spacing, `202` top offset, `128` aisle width).
GuestFloorScene computeGuestFloorScene(GuestMapReception reception) {
  const double tableSize = 234;
  const double spacing = 270;
  const double topOffset = 202;
  const double brideStartX = 32;
  const double aisleWidth = 128;
  const double padding = 96;

  final brideCols = math.max(1, reception.brideTablesPerRow);
  final groomCols = math.max(1, reception.groomTablesPerRow);
  final mode = reception.receptionMode ?? 'JOINT';
  final single = mode == 'BRIDE' || mode == 'GROOM';
  final singleCols = mode == 'BRIDE' ? brideCols : groomCols;
  final looseCols = single ? singleCols : brideCols;
  final aisleStart = brideCols * spacing + 14;
  final groomStart = aisleStart + aisleWidth + 18;
  final defaultCenter = single
      ? (singleCols * spacing + brideStartX) / 2
      : aisleStart + aisleWidth / 2;

  final looseTables = reception.tables
      .where((t) => t.side == null || t.row == null || t.column == null)
      .toList();
  final lastRow = reception.tables.fold<int>(
    0,
    (prev, t) => math.max(prev, t.row ?? 0),
  );

  final positioned = reception.tables.map((table) {
    late final double x;
    late final double y;
    if (table.x != null && table.y != null) {
      x = table.x!;
      y = table.y!;
    } else if (table.row != null && table.column != null && table.side != null) {
      final row = math.max(1, table.row!) - 1;
      final col = math.max(1, table.column!) - 1;
      x = (!single && table.side == 'GROOM' ? groomStart : brideStartX) +
          col * spacing;
      y = topOffset + row * spacing;
    } else {
      final idx = math.max(0, looseTables.indexOf(table));
      final row = lastRow + (idx ~/ looseCols);
      final col = idx % looseCols;
      x = brideStartX + col * spacing;
      y = topOffset + row * spacing;
    }
    return PositionedGuestTable(
      table: table,
      cx: x + tableSize / 2,
      cy: y + tableSize / 2,
      size: tableSize,
    );
  }).toList();

  // Avoid rendering a duplicate stage if layout.stage is absent and objects already include a stage.
  GuestMapObject? embeddedStage;
  if (reception.stage == null) {
    for (final obj in reception.objects) {
      if (obj.type == 'stage') {
        embeddedStage = obj;
        break;
      }
    }
  }
  final objects = embeddedStage != null
      ? reception.objects.where((o) => o.id != embeddedStage!.id).toList()
      : List<GuestMapObject>.from(reception.objects);

  // Explicit zones first; otherwise auto-derive Bride/Groom zones & central aisle in JOINT mode
  // ONLY when Bride & Groom clusters are separated (exact parity with Web guest-seating-map.ts).
  final zones = List<GuestMapRect>.from(reception.zones);
  GuestMapRect? aisle;
  final hasExplicitAisle = objects.any((o) => o.type == 'aisle');

  if (!single && positioned.isNotEmpty) {
    GuestMapRect? boxFor(List<PositionedGuestTable> group, String side) {
      if (group.isEmpty) return null;
      final minX = group.map((t) => t.cx - t.size / 2).reduce(math.min) - 24;
      final maxX = group.map((t) => t.cx + t.size / 2).reduce(math.max) + 24;
      final minY = group.map((t) => t.cy - t.size / 2).reduce(math.min) - 44;
      final maxY = group.map((t) => t.cy + t.size / 2).reduce(math.max) + 24;
      return GuestMapRect(
        x: minX,
        y: minY,
        width: maxX - minX,
        height: maxY - minY,
        label: side,
      );
    }

    final brideZone =
        boxFor(positioned.where((t) => t.table.side == 'BRIDE').toList(), 'BRIDE');
    final groomZone =
        boxFor(positioned.where((t) => t.table.side == 'GROOM').toList(), 'GROOM');
    final separated = brideZone != null && groomZone != null
        ? groomZone.x > brideZone.x + brideZone.width - 16
        : true;

    if (zones.isEmpty && separated) {
      if (brideZone != null) zones.add(brideZone);
      if (groomZone != null) zones.add(groomZone);
    }

    if (!hasExplicitAisle &&
        brideZone != null &&
        groomZone != null &&
        groomZone.x > brideZone.x + brideZone.width) {
      final gapLeft = brideZone.x + brideZone.width;
      final gapWidth = groomZone.x - gapLeft;
      if (gapWidth >= 32) {
        final w = (gapWidth - 16).clamp(40.0, 84.0);
        final topY = math.min(brideZone.y, groomZone.y);
        final bottomY = math.max(
          brideZone.y + brideZone.height,
          groomZone.y + groomZone.height,
        );
        aisle = GuestMapRect(
          x: gapLeft + (gapWidth - w) / 2,
          y: topY,
          width: w,
          height: math.max(160, bottomY - topY),
          label: 'AISLE',
        );
      }
    }
  }

  final lefts = <double>[];
  final rights = <double>[];
  final tops = <double>[];
  final bottoms = <double>[];

  void addBox(double x, double y, double w, double h) {
    lefts.add(x);
    rights.add(x + w);
    tops.add(y);
    bottoms.add(y + h);
  }

  for (final t in positioned) {
    addBox(t.cx - t.size / 2, t.cy - t.size / 2, t.size, t.size);
  }
  for (final z in zones) {
    addBox(z.x, z.y, z.width, z.height);
  }
  if (aisle != null) {
    addBox(aisle.x, aisle.y, aisle.width, aisle.height);
  }
  for (final obj in objects) {
    addBox(obj.x, obj.y, obj.width, obj.height);
  }

  final centerX = lefts.isNotEmpty
      ? (lefts.reduce(math.min) + rights.reduce(math.max)) / 2
      : defaultCenter;
  final stageCenterX =
      aisle != null ? (aisle.x + aisle.width / 2) : centerX;
  final minContentTop =
      tops.isNotEmpty ? tops.reduce(math.min) : topOffset - 44;

  final GuestMapRect stage;
  if (reception.stage != null) {
    // Respect exact host-positioned stage coordinates 1:1 (never teleport!).
    stage = reception.stage!;
  } else if (embeddedStage != null) {
    stage = GuestMapRect(
      x: embeddedStage.x,
      y: embeddedStage.y,
      width: embeddedStage.width,
      height: embeddedStage.height,
      label: 'STAGE',
    );
  } else {
    stage = GuestMapRect(
      x: stageCenterX - 125,
      y: math.min(20.0, minContentTop - 112 - 28),
      width: 250,
      height: 112,
    );
  }
  addBox(stage.x, stage.y, stage.width, stage.height);

  final minX = (lefts.isNotEmpty ? lefts.reduce(math.min) : 0.0) - padding;
  final minY = (tops.isNotEmpty ? tops.reduce(math.min) : 0.0) - padding;
  final maxX = (rights.isNotEmpty ? rights.reduce(math.max) : 900.0) + padding;
  final maxY = (bottoms.isNotEmpty ? bottoms.reduce(math.max) : 640.0) + padding;

  return GuestFloorScene(
    tables: positioned,
    stage: stage,
    zones: zones,
    aisle: aisle,
    objects: objects,
    minX: minX,
    minY: minY,
    width: math.max(480, maxX - minX),
    height: math.max(380, maxY - minY),
  );
}

/// Generates a concise Vietnamese wayfinding hint matching Web `buildTableWayfindingHint`.
String buildGuestTableWayfindingHint(
  PositionedGuestTable item,
  GuestFloorScene scene,
) {
  final parts = <String>[item.table.name];
  if (item.table.side == 'GROOM') {
    parts.add('Khu Nhà trai');
  } else if (item.table.side == 'BRIDE') {
    parts.add('Khu Nhà gái');
  }
  if (item.table.row != null && item.table.row! >= 1) {
    parts.add('Hàng ${item.table.row} tính từ sân khấu');
  } else if (scene.tables.length > 1) {
    final stageCenterY = scene.stage.y + scene.stage.height / 2;
    final ys = scene.tables.map((t) => t.cy).toList();
    final minY = ys.reduce(math.min);
    final maxY = ys.reduce(math.max);
    final span = math.max(1.0, maxY - minY);
    final relative = (item.cy - stageCenterY).abs() / span;
    if (relative <= 0.35) {
      parts.add('Gần sân khấu');
    } else if (relative >= 0.72) {
      parts.add('Gần lối vào sảnh');
    } else {
      parts.add('Khu vực giữa sảnh');
    }
  }
  return parts.join(' · ');
}

/// 1:1 parity with Web `seatPositionsForShape` & `tableSeatPoint`.
List<SeatDotPoint> seatPositionsForShape(String shape, int capacity) {
  final count = capacity.clamp(1, 20);
  final positions = <SeatDotPoint>[];

  if (shape == 'twoSided' || shape == 'fourSided') {
    final ends = shape == 'fourSided' && count >= 2 ? 2 : 0;
    final longSeats = count - ends;
    final topCount = (longSeats / 2).ceil();
    final bottomCount = longSeats - topCount;
    const width = 148.0;

    for (var i = 0; i < topCount; i++) {
      final ratio = topCount == 1 ? 0.5 : i / (topCount - 1);
      positions.add(SeatDotPoint(
        seatNumber: i + 1,
        x: -width / 2 + ratio * width,
        y: -62,
      ));
    }
    for (var i = 0; i < bottomCount; i++) {
      final ratio = bottomCount == 1 ? 0.5 : i / (bottomCount - 1);
      positions.add(SeatDotPoint(
        seatNumber: topCount + i + 1,
        x: -width / 2 + ratio * width,
        y: 62,
      ));
    }
    if (ends == 2) {
      positions.add(SeatDotPoint(seatNumber: longSeats + 1, x: -94, y: 0));
      positions.add(SeatDotPoint(seatNumber: longSeats + 2, x: 94, y: 0));
    }
    return positions;
  }

  const radius = 76.0;
  for (var i = 0; i < count; i++) {
    final angle = -math.pi / 2 + (i * 2 * math.pi) / count;
    positions.add(SeatDotPoint(
      seatNumber: i + 1,
      x: math.cos(angle) * radius,
      y: math.sin(angle) * radius,
    ));
  }
  return positions;
}

final class GuestRsvpHubReception extends Equatable {
  const GuestRsvpHubReception({
    required this.receptionInvitationId,
    required this.receptionId,
    required this.label,
    required this.rsvp,
    this.venueName,
    this.startsAt,
  });

  factory GuestRsvpHubReception.fromJson(Map<String, dynamic> json) {
    final rsvpMap = json['rsvp'] is Map<String, dynamic>
        ? json['rsvp'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final name = (json['receptionName'] ??
            json['invitationTitle'] ??
            json['receptionType'] ??
            'Buổi tiệc')
        .toString();
    return GuestRsvpHubReception(
      receptionInvitationId: (json['receptionInvitationId'] ?? '').toString(),
      receptionId: (json['receptionId'] ?? '').toString(),
      label: name,
      venueName: json['venueName'] as String?,
      startsAt: json['startsAt'] as String?,
      rsvp: GuestRsvpData.fromJson(rsvpMap),
    );
  }

  final String receptionInvitationId;
  final String receptionId;
  final String label;
  final String? venueName;
  final String? startsAt;
  final GuestRsvpData rsvp;

  @override
  List<Object?> get props =>
      [receptionInvitationId, receptionId, label, venueName, startsAt, rsvp];
}

final class GuestRsvpHubData extends Equatable {
  const GuestRsvpHubData({
    required this.weddingTitle,
    required this.recipientName,
    required this.receptions,
  });

  factory GuestRsvpHubData.fromJson(Map<String, dynamic> json) {
    final rawReceptions = json['receptions'] is List
        ? json['receptions'] as List
        : const <dynamic>[];
    return GuestRsvpHubData(
      weddingTitle: (json['weddingTitle'] ?? 'Đám cưới').toString(),
      recipientName: (json['recipientName'] ?? 'Quý khách').toString(),
      receptions: rawReceptions
          .whereType<Map<String, dynamic>>()
          .map(GuestRsvpHubReception.fromJson)
          .where((r) => r.receptionInvitationId.isNotEmpty)
          .toList(),
    );
  }

  final String weddingTitle;
  final String recipientName;
  final List<GuestRsvpHubReception> receptions;

  @override
  List<Object?> get props => [weddingTitle, recipientName, receptions];
}

final class GuestThankYouLetter extends Equatable {
  const GuestThankYouLetter({
    required this.guestName,
    required this.weddingTitle,
    required this.content,
    this.sentAt,
  });

  factory GuestThankYouLetter.fromJson(Map<String, dynamic> json) {
    return GuestThankYouLetter(
      guestName: (json['guestName'] ?? 'Quý khách').toString(),
      weddingTitle: (json['weddingTitle'] ?? 'Cô dâu & Chú rể').toString(),
      content: (json['content'] ?? '').toString(),
      sentAt: json['sentAt'] as String?,
    );
  }

  final String guestName;
  final String weddingTitle;
  final String content;
  final String? sentAt;

  @override
  List<Object?> get props => [guestName, weddingTitle, content, sentAt];
}
