import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../shared/ui/app_ui_tokens.dart';
import '../../../../shared/ui/inviteme_brand_logo.dart';
import '../../domain/entities/guest_models.dart';

/// Unified image renderer for InviteMe Studio documents, wedding covers, and
/// announcements. Resolves:
/// 1. Inline `data:image/...;base64,...` URIs via [Image.memory]
/// 2. Bundled built-in Studio assets (`/images/template-studio/...` and
///    `/images/templates/...`, including rasterized `.svg.png`) via [Image.asset]
///    with transparent fallback to [Image.network] if a newly-added server asset
///    is not yet bundled
/// 3. Backend `/media/...` and external `http(s)` URLs via [Image.network]
///    resolved against [apiOrigin] / [webBaseUrl].
class StudioSmartImage extends StatelessWidget {
  const StudioSmartImage({
    super.key,
    required this.rawUrl,
    required this.webBaseUrl,
    this.apiOrigin = '',
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.width,
    this.height,
    this.placeholderColor = const Color(0xFFF5F3F1),
    this.errorWidget,
  });

  final String? rawUrl;
  final String webBaseUrl;
  final String apiOrigin;
  final BoxFit fit;
  final AlignmentGeometry alignment;
  final double? width;
  final double? height;
  final Color placeholderColor;
  final Widget? errorWidget;

  Widget _buildFallback() =>
      errorWidget ??
      Container(
        width: width,
        height: height,
        color: placeholderColor,
        alignment: Alignment.center,
        child: const Icon(
          Icons.photo_outlined,
          size: 22,
          color: Color(0xFFB5ACA0),
        ),
      );

  Widget _buildNetworkImage(String url) {
    return Image.network(
      url,
      fit: fit,
      alignment: alignment,
      width: width,
      height: height,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Container(
          width: width,
          height: height,
          color: placeholderColor,
        );
      },
      errorBuilder: (_, _, _) => _buildFallback(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = rawUrl?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return _buildFallback();
    }

    if (trimmed.startsWith('data:image/')) {
      final commaIdx = trimmed.indexOf(',');
      if (commaIdx > 0 && trimmed.substring(0, commaIdx).contains('base64')) {
        try {
          final bytes = base64Decode(trimmed.substring(commaIdx + 1));
          return Image.memory(
            bytes,
            fit: fit,
            alignment: alignment,
            width: width,
            height: height,
            errorBuilder: (_, _, _) => _buildFallback(),
          );
        } catch (_) {
          return _buildFallback();
        }
      }
      return _buildFallback();
    }

    final resolvedNetworkUrl = resolveStudioImageUrl(
      trimmed,
      webBaseUrl,
      apiOrigin: apiOrigin,
    );
    final bundledAssetPath = resolveBundledStudioAssetPath(trimmed);

    if (bundledAssetPath != null) {
      return Image.asset(
        bundledAssetPath,
        fit: fit,
        alignment: alignment,
        width: width,
        height: height,
        errorBuilder: (_, _, _) {
          if (resolvedNetworkUrl != null &&
              (resolvedNetworkUrl.startsWith('http://') ||
                  resolvedNetworkUrl.startsWith('https://')) &&
              !resolvedNetworkUrl.toLowerCase().endsWith('.svg')) {
            return _buildNetworkImage(resolvedNetworkUrl);
          }
          return _buildFallback();
        },
      );
    }

    if (resolvedNetworkUrl == null ||
        (!resolvedNetworkUrl.startsWith('http://') &&
            !resolvedNetworkUrl.startsWith('https://'))) {
      return _buildFallback();
    }

    return _buildNetworkImage(resolvedNetworkUrl);
  }
}

/// Native Flutter renderer for InviteMe Template Studio documents (`document.nodes`).
///
/// Supports:
/// - Interactive wax-seal / envelope cover (`cover.enabled`)
/// - Proportional scaling from the 480px Studio coordinate system
/// - All 8 live Studio node types: `StudioFrame`, `StudioText`, `StudioImage`,
///   `StudioAlbum` (with pinch-zoom lightbox), `StudioCalendar`, `StudioAction`,
///   `StudioMap`, and `StudioWishes`.
class StudioInvitationViewer extends StatefulWidget {
  const StudioInvitationViewer({
    super.key,
    required this.detail,
    required this.webBaseUrl,
    this.apiOrigin = '',
    this.onOpenRsvp,
    this.onAddToCalendar,
    this.onOpenMaps,
    this.onOpenGifts,
    this.onOpenWishes,
    this.initialCoverOpen = false,
    this.isHostPreview = false,
  });

  final GuestInvitationDetail detail;
  final String webBaseUrl;
  final String apiOrigin;
  final VoidCallback? onOpenRsvp;
  final VoidCallback? onAddToCalendar;
  final VoidCallback? onOpenMaps;
  final VoidCallback? onOpenGifts;
  final VoidCallback? onOpenWishes;
  final bool initialCoverOpen;
  final bool isHostPreview;

  @override
  State<StudioInvitationViewer> createState() => _StudioInvitationViewerState();
}

class _StudioInvitationViewerState extends State<StudioInvitationViewer> {
  late bool _coverOpened;

  @override
  void initState() {
    super.initState();
    final hasCover = widget.detail.document?.cover?.enabled == true;
    _coverOpened = widget.initialCoverOpen || !hasCover;
  }

  @override
  void didUpdateWidget(covariant StudioInvitationViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.detail.token != widget.detail.token ||
        oldWidget.detail.document?.templateId !=
            widget.detail.document?.templateId) {
      final hasCover = widget.detail.document?.cover?.enabled == true;
      _coverOpened = widget.initialCoverOpen || !hasCover;
    }
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.detail.document;
    if (doc == null || !doc.hasRenderableContent) {
      return const SizedBox.shrink();
    }

    final cover = doc.cover;
    final hasCover = cover != null && cover.enabled;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.97, end: 1.0).animate(animation),
            child: child,
          ),
        );
      },
      child: hasCover && !_coverOpened
          ? _StudioCoverCard(
              key: const ValueKey('studio-cover'),
              cover: cover,
              detail: widget.detail,
              webBaseUrl: widget.webBaseUrl,
              apiOrigin: widget.apiOrigin,
              onOpen: () => setState(() => _coverOpened = true),
            )
          : Column(
              key: const ValueKey('studio-canvas-wrap'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _StudioUtilityBar(
                  detail: widget.detail,
                  hasCover: hasCover,
                  isHostPreview: widget.isHostPreview,
                  onReplayCover: hasCover
                      ? () => setState(() => _coverOpened = false)
                      : null,
                ),
                const SizedBox(height: 10),
                _StudioCanvas(
                  doc: doc,
                  detail: widget.detail,
                  webBaseUrl: widget.webBaseUrl,
                  apiOrigin: widget.apiOrigin,
                  onOpenRsvp: widget.onOpenRsvp,
                  onAddToCalendar: widget.onAddToCalendar,
                  onOpenMaps: widget.onOpenMaps,
                  onOpenGifts: widget.onOpenGifts,
                  onOpenWishes: widget.onOpenWishes,
                ),
                if (widget.detail.brandingBadge) ...[
                  const SizedBox(height: 14),
                  const Center(
                    child: Opacity(
                      opacity: 0.85,
                      child: InviteMeBrandLogo(size: BrandLogoSize.sm),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

Color _parseColor(String? raw, Color fallback) {
  final argb = parseStudioHexArgb(raw);
  return argb != null ? Color(argb) : fallback;
}

bool _isLightColor(Color c) => c.computeLuminance() > 0.6;

TextStyle _studioTextStyle({
  required String? fontFamily,
  required double fontSize,
  required Color color,
  String? fontWeight,
  String? fontStyle,
  double? lineHeight,
  double? letterSpacing,
}) {
  final fam = (fontFamily ?? '').toLowerCase();
  final useSerif = fam.isEmpty ||
      fam.contains('garamond') ||
      fam.contains('serif') ||
      fam.contains('playfair') ||
      fam.contains('cormorant') ||
      fam.contains('lora') ||
      fam.contains('merriweather');

  FontWeight weight = FontWeight.w400;
  final fw = (fontWeight ?? '').toLowerCase();
  if (fw == 'bold' || fw == '700' || fw == '800' || fw == '900') {
    weight = FontWeight.w700;
  } else if (fw == '600' || fw == 'semibold') {
    weight = FontWeight.w600;
  } else if (fw == '500' || fw == 'medium') {
    weight = FontWeight.w500;
  }

  return TextStyle(
    fontFamily: useSerif ? 'EBGaramond' : null,
    fontFamilyFallback: useSerif
        ? const ['EBGaramondVi', 'Georgia', 'Times New Roman', 'serif']
        : const ['sans-serif'],
    fontSize: fontSize,
    color: color,
    fontWeight: weight,
    fontStyle:
        (fontStyle ?? '').toLowerCase() == 'italic' ? FontStyle.italic : null,
    height: lineHeight,
    letterSpacing: letterSpacing,
  );
}

class _StudioUtilityBar extends StatelessWidget {
  const _StudioUtilityBar({
    required this.detail,
    required this.hasCover,
    required this.isHostPreview,
    this.onReplayCover,
  });

  final GuestInvitationDetail detail;
  final bool hasCover;
  final bool isHostPreview;
  final VoidCallback? onReplayCover;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: ui.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: ui.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isHostPreview
                      ? Icons.visibility_outlined
                      : Icons.auto_awesome_outlined,
                  size: 14,
                  color: ui.roseAccent,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isHostPreview
                        ? 'Xem trước thiệp gửi ${detail.addressedName}'
                        : 'Kính gửi ${detail.addressedName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: ui.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (hasCover && onReplayCover != null) ...[
          const SizedBox(width: 8),
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onReplayCover,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: ui.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: ui.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.mark_email_unread_outlined,
                    size: 14,
                    color: ui.textPrimary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Xem lại bìa',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: ui.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _StudioCoverCard extends StatelessWidget {
  const _StudioCoverCard({
    super.key,
    required this.cover,
    required this.detail,
    required this.webBaseUrl,
    this.apiOrigin = '',
    required this.onOpen,
  });

  final StudioCover cover;
  final GuestInvitationDetail detail;
  final String webBaseUrl;
  final String apiOrigin;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final bgColor = _parseColor(cover.background, const Color(0xFF496737));
    final onBg = _isLightColor(bgColor)
        ? const Color(0xFF2B241E)
        : const Color(0xFFFFFBF6);
    final hasDecoration = cover.decoration?.trim().isNotEmpty == true;
    final displayNames = (cover.names?.trim().isNotEmpty == true)
        ? cover.names!.trim()
        : (detail.coupleNames?.trim().isNotEmpty == true
            ? detail.coupleNames!.trim()
            : detail.weddingTitle);

    String? displayDate = cover.date?.trim();
    if ((displayDate == null || displayDate.isEmpty) &&
        detail.startsAt != null) {
      final dt = DateTime.tryParse(detail.startsAt!)?.toLocal();
      if (dt != null) {
        displayDate = DateFormat('dd / MM / yyyy').format(dt);
      }
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, minHeight: 540),
        child: Material(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          elevation: 4,
          shadowColor: bgColor.withValues(alpha: 0.35),
          child: InkWell(
            onTap: onOpen,
            child: Stack(
              children: [
                if (hasDecoration) ...[
                  Positioned(
                    top: -20,
                    left: -24,
                    width: 210,
                    height: 260,
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: 0.22,
                        child: StudioSmartImage(
                          rawUrl: cover.decoration,
                          webBaseUrl: webBaseUrl,
                          apiOrigin: apiOrigin,
                          fit: BoxFit.contain,
                          placeholderColor: Colors.transparent,
                          errorWidget: const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -24,
                    right: -24,
                    width: 210,
                    height: 260,
                    child: IgnorePointer(
                      child: Transform.rotate(
                        angle: math.pi,
                        child: Opacity(
                          opacity: 0.22,
                          child: StudioSmartImage(
                            rawUrl: cover.decoration,
                            webBaseUrl: webBaseUrl,
                            apiOrigin: apiOrigin,
                            fit: BoxFit.contain,
                            placeholderColor: Colors.transparent,
                            errorWidget: const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(minHeight: 512),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: onBg.withValues(alpha: 0.35),
                        width: 1,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 32,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          children: [
                            Text(
                              'TRÂN TRỌNG KÍNH MỜI',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 2.2,
                                color: onBg.withValues(alpha: 0.85),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: onBg.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: onBg.withValues(alpha: 0.28),
                                ),
                              ),
                              child: Text(
                                detail.addressedName,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: onBg,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 28),
                          child: Column(
                            children: [
                              Text(
                                displayNames,
                                textAlign: TextAlign.center,
                                style: _studioTextStyle(
                                  fontFamily: 'EB Garamond',
                                  fontSize: 34,
                                  color: onBg,
                                  lineHeight: 1.25,
                                  letterSpacing: 0.4,
                                ),
                              ),
                              if (displayDate != null &&
                                  displayDate.isNotEmpty) ...[
                                const SizedBox(height: 18),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 28,
                                      height: 1,
                                      color: onBg.withValues(alpha: 0.45),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      child: Text(
                                        displayDate,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          letterSpacing: 1.8,
                                          color: onBg.withValues(alpha: 0.9),
                                          fontFeatures: AppUiTokens.tabularNums,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      width: 28,
                                      height: 1,
                                      color: onBg.withValues(alpha: 0.45),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        Column(
                          children: [
                            // Embossed wax seal visual
                            Container(
                              key: const Key('studio-cover-open-button'),
                              width: 68,
                              height: 68,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xFFD6B272),
                                border: Border.all(
                                  color: const Color(0xFFF7E4B8),
                                  width: 2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.28),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.mail_outline_rounded,
                                  color: Color(0xFF4A3412),
                                  size: 28,
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: onBg,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Chạm để mở thiệp',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.3,
                                      color: bgColor,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 16,
                                    color: bgColor,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StudioCanvas extends StatelessWidget {
  const _StudioCanvas({
    required this.doc,
    required this.detail,
    required this.webBaseUrl,
    this.apiOrigin = '',
    this.onOpenRsvp,
    this.onAddToCalendar,
    this.onOpenMaps,
    this.onOpenGifts,
    this.onOpenWishes,
  });

  final StudioDocument doc;
  final GuestInvitationDetail detail;
  final String webBaseUrl;
  final String apiOrigin;
  final VoidCallback? onOpenRsvp;
  final VoidCallback? onAddToCalendar;
  final VoidCallback? onOpenMaps;
  final VoidCallback? onOpenGifts;
  final VoidCallback? onOpenWishes;

  @override
  Widget build(BuildContext context) {
    final bgColor = _parseColor(doc.background, const Color(0xFFFFFBF6));

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth.isFinite ? constraints.maxWidth : 390.0;
        final canvasWidth = math.min(maxW, 480.0);
        final scale = canvasWidth / doc.width;
        final canvasHeight = doc.height * scale;

        return Center(
          child: Container(
            width: canvasWidth,
            height: canvasHeight,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE7E2DA)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  for (final node in doc.nodes)
                    _buildPositionedNode(context, node, scale),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPositionedNode(
    BuildContext context,
    StudioNode node,
    double scale,
  ) {
    final left = node.x * scale;
    final top = node.y * scale;
    final width = node.width > 0 ? node.width * scale : null;
    final height = node.height > 0 ? node.height * scale : null;

    Widget child = switch (node.type) {
      'StudioText' => _StudioTextNode(node: node, scale: scale),
      'StudioImage' => _StudioImageNode(
          node: node,
          scale: scale,
          webBaseUrl: webBaseUrl,
          apiOrigin: apiOrigin,
        ),
      'StudioAlbum' => _StudioAlbumNode(
          node: node,
          scale: scale,
          webBaseUrl: webBaseUrl,
          apiOrigin: apiOrigin,
        ),
      'StudioCalendar' => _StudioCalendarNode(
          node: node,
          scale: scale,
          fallbackIsoDate: detail.startsAt,
        ),
      'StudioAction' => _StudioActionNode(
          node: node,
          scale: scale,
          onOpenRsvp: onOpenRsvp,
          onAddToCalendar: onAddToCalendar,
          onOpenMaps: onOpenMaps,
          onOpenGifts: onOpenGifts,
        ),
      'StudioMap' => _StudioMapNode(
          node: node,
          scale: scale,
          detail: detail,
          onOpenMaps: onOpenMaps,
        ),
      'StudioWishes' => _StudioWishesNode(
          node: node,
          scale: scale,
          detail: detail,
          onOpenWishes: onOpenWishes,
        ),
      _ => const SizedBox.shrink(),
    };

    if (node.rotation != 0) {
      child = Transform.rotate(
        angle: node.rotation * math.pi / 180.0,
        child: child,
      );
    }
    if (node.opacity < 0.999) {
      child = Opacity(opacity: node.opacity, child: child);
    }

    return Positioned(
      left: left,
      top: top,
      width: width,
      height: height,
      child: child,
    );
  }
}

class _StudioTextNode extends StatelessWidget {
  const _StudioTextNode({required this.node, required this.scale});

  final StudioNode node;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final bg = node.background != null && node.background!.trim().isNotEmpty
        ? _parseColor(node.background, Colors.transparent)
        : null;
    final borderColor =
        node.borderColor != null && node.borderColor!.trim().isNotEmpty
            ? _parseColor(node.borderColor, Colors.transparent)
            : null;
    final textColor = _parseColor(node.color, const Color(0xFF2B241E));
    final radius = node.borderRadius * scale;
    final hasText = node.text.trim().isNotEmpty;

    final align = switch (node.textAlign.toLowerCase()) {
      'left' || 'start' => TextAlign.left,
      'right' || 'end' => TextAlign.right,
      _ => TextAlign.center,
    };
    final boxAlign = switch (align) {
      TextAlign.left => Alignment.centerLeft,
      TextAlign.right => Alignment.centerRight,
      _ => Alignment.center,
    };

    final showCardShadow =
        !hasText && bg != null && bg != Colors.transparent && radius > 0;
    final showPolaroidShadow =
        !hasText && bg != null && bg.toARGB32() == 0xFFFFFFFF;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius > 0 ? BorderRadius.circular(radius) : null,
        border: borderColor != null && node.borderWidth > 0
            ? Border.all(color: borderColor, width: node.borderWidth * scale)
            : showCardShadow
                ? Border.all(
                    color: textColor.withValues(alpha: 0.14),
                    width: 1,
                  )
                : null,
        boxShadow: (showCardShadow || showPolaroidShadow)
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 8 * scale,
                  offset: Offset(0, 3 * scale),
                ),
              ]
            : null,
      ),
      padding: hasText
          ? EdgeInsets.symmetric(horizontal: 4 * scale, vertical: 2 * scale)
          : EdgeInsets.zero,
      child: hasText
          ? Align(
              alignment: boxAlign,
              child: Text(
                node.text,
                textAlign: align,
                softWrap: true,
                overflow: TextOverflow.fade,
                style: _studioTextStyle(
                  fontFamily: node.fontFamily,
                  fontSize: (node.fontSize * scale).clamp(8.5, 64.0),
                  color: textColor,
                  fontWeight: node.fontWeight,
                  fontStyle: node.fontStyle,
                  lineHeight: node.lineHeight,
                  letterSpacing: node.letterSpacing * scale,
                ),
              ),
            )
          : null,
    );
  }
}

class _StudioImageNode extends StatelessWidget {
  const _StudioImageNode({
    required this.node,
    required this.scale,
    required this.webBaseUrl,
    this.apiOrigin = '',
  });

  final StudioNode node;
  final double scale;
  final String webBaseUrl;
  final String apiOrigin;

  @override
  Widget build(BuildContext context) {
    final rawSrc = node.src?.trim();
    if (rawSrc == null || rawSrc.isEmpty) return const SizedBox.shrink();

    final fit = switch (node.objectFit.toLowerCase()) {
      'contain' => BoxFit.contain,
      'fill' => BoxFit.fill,
      _ => BoxFit.cover,
    };

    final radius = node.borderRadius * scale;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: StudioSmartImage(
        rawUrl: rawSrc,
        webBaseUrl: webBaseUrl,
        apiOrigin: apiOrigin,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        placeholderColor: const Color(0xFFF2EFE9),
        errorWidget: Container(
          color: const Color(0xFFF2EFE9),
          alignment: Alignment.center,
          child: Icon(
            Icons.photo_outlined,
            size: (22 * scale).clamp(14.0, 28.0),
            color: const Color(0xFFB5ACA0),
          ),
        ),
      ),
    );
  }
}

class _StudioAlbumNode extends StatelessWidget {
  const _StudioAlbumNode({
    required this.node,
    required this.scale,
    required this.webBaseUrl,
    this.apiOrigin = '',
  });

  final StudioNode node;
  final double scale;
  final String webBaseUrl;
  final String apiOrigin;

  void _openLightbox(
    BuildContext context,
    List<String> rawUrls,
    int initialIndex,
  ) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.9),
      builder: (ctx) => _AlbumLightboxDialog(
        rawUrls: rawUrls,
        webBaseUrl: webBaseUrl,
        apiOrigin: apiOrigin,
        initialIndex: initialIndex,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bg = _parseColor(node.background, const Color(0xFFFFFBF6));
    final accent = _parseColor(node.accent, const Color(0xFF496737));
    final textColor = _parseColor(node.color, accent);
    final rawUrls = node.images.where((s) => s.trim().isNotEmpty).toList();

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14 * scale),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      padding: EdgeInsets.all(12 * scale),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  node.title?.isNotEmpty == true ? node.title! : 'ALBUM ẢNH',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _studioTextStyle(
                    fontFamily: node.fontFamily,
                    fontSize: (16 * scale).clamp(11.0, 20.0),
                    color: textColor,
                    fontWeight: '600',
                    letterSpacing: 1.0 * scale,
                  ),
                ),
              ),
              if (rawUrls.isNotEmpty)
                Text(
                  '${rawUrls.length} ảnh · Chạm xem lớn',
                  style: TextStyle(
                    fontSize: (10.5 * scale).clamp(8.5, 12.0),
                    color: textColor.withValues(alpha: 0.7),
                  ),
                ),
            ],
          ),
          SizedBox(height: 10 * scale),
          Expanded(
            child: rawUrls.isEmpty
                ? Center(
                    child: Icon(
                      Icons.photo_library_outlined,
                      color: textColor.withValues(alpha: 0.4),
                      size: 28 * scale,
                    ),
                  )
                : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: rawUrls.length,
                    separatorBuilder: (_, _) => SizedBox(width: 8 * scale),
                    itemBuilder: (context, index) {
                      return GestureDetector(
                        onTap: () => _openLightbox(context, rawUrls, index),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10 * scale),
                          child: AspectRatio(
                            aspectRatio: 0.78,
                            child: StudioSmartImage(
                              rawUrl: rawUrls[index],
                              webBaseUrl: webBaseUrl,
                              apiOrigin: apiOrigin,
                              fit: BoxFit.cover,
                              placeholderColor: accent.withValues(alpha: 0.08),
                              errorWidget: Container(
                                color: accent.withValues(alpha: 0.08),
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.photo_outlined,
                                  color: accent.withValues(alpha: 0.45),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _AlbumLightboxDialog extends StatefulWidget {
  const _AlbumLightboxDialog({
    required this.rawUrls,
    required this.webBaseUrl,
    this.apiOrigin = '',
    required this.initialIndex,
  });

  final List<String> rawUrls;
  final String webBaseUrl;
  final String apiOrigin;
  final int initialIndex;

  @override
  State<_AlbumLightboxDialog> createState() => _AlbumLightboxDialogState();
}

class _AlbumLightboxDialogState extends State<_AlbumLightboxDialog> {
  late final PageController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: Colors.black.withValues(alpha: 0.92),
      child: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: widget.rawUrls.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, index) {
              return InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: Center(
                  child: StudioSmartImage(
                    rawUrl: widget.rawUrls[index],
                    webBaseUrl: widget.webBaseUrl,
                    apiOrigin: widget.apiOrigin,
                    fit: BoxFit.contain,
                    placeholderColor: Colors.transparent,
                    errorWidget: const Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white54,
                      size: 48,
                    ),
                  ),
                ),
              );
            },
          ),
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: SafeArea(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${_index + 1} / ${widget.rawUrls.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black54,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StudioCalendarNode extends StatelessWidget {
  const _StudioCalendarNode({
    required this.node,
    required this.scale,
    this.fallbackIsoDate,
  });

  final StudioNode node;
  final double scale;
  final String? fallbackIsoDate;

  DateTime _resolveDate() {
    final raw = node.eventDate ?? fallbackIsoDate;
    if (raw != null && raw.trim().isNotEmpty) {
      final parsed = DateTime.tryParse(raw.trim());
      if (parsed != null) return parsed.toLocal();
    }
    return DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    final bg = _parseColor(node.background, const Color(0xFFFFFBF6));
    final accent = _parseColor(node.accent, const Color(0xFF496737));
    final textColor = _parseColor(node.color, accent);
    final eventDate = _resolveDate();
    final firstOfMonth = DateTime(eventDate.year, eventDate.month, 1);
    final daysInMonth = DateTime(eventDate.year, eventDate.month + 1, 0).day;
    // Monday = 1 -> offset 0; Sunday = 7 -> offset 6
    final leadingBlanks = firstOfMonth.weekday - 1;
    final totalCells = leadingBlanks + daysInMonth;
    final rows = (totalCells / 7).ceil();

    const weekdays = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14 * scale),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      padding: EdgeInsets.all(12 * scale),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            node.title?.isNotEmpty == true
                ? node.title!
                : 'THÁNG ${eventDate.month} / ${eventDate.year}',
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _studioTextStyle(
              fontFamily: node.fontFamily,
              fontSize: (14 * scale).clamp(10.0, 18.0),
              color: textColor,
              fontWeight: '600',
              letterSpacing: 1.0 * scale,
            ),
          ),
          SizedBox(height: 2 * scale),
          Text(
            'Tháng ${eventDate.month} năm ${eventDate.year}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: (11 * scale).clamp(8.5, 13.0),
              color: textColor.withValues(alpha: 0.72),
            ),
          ),
          SizedBox(height: 8 * scale),
          Row(
            children: [
              for (final d in weekdays)
                Expanded(
                  child: Center(
                    child: Text(
                      d,
                      style: TextStyle(
                        fontSize: (10 * scale).clamp(8.0, 12.0),
                        fontWeight: FontWeight.w600,
                        color: textColor.withValues(alpha: 0.65),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 4 * scale),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (var r = 0; r < rows; r++)
                  Expanded(
                    child: Row(
                      children: [
                        for (var c = 0; c < 7; c++)
                          Expanded(
                            child: Builder(
                              builder: (_) {
                                final dayNum = r * 7 + c - leadingBlanks + 1;
                                if (dayNum < 1 || dayNum > daysInMonth) {
                                  return const SizedBox.shrink();
                                }
                                final isWeddingDay = dayNum == eventDate.day;
                                return Center(
                                  child: Container(
                                    width: (24 * scale).clamp(18.0, 30.0),
                                    height: (24 * scale).clamp(18.0, 30.0),
                                    decoration: isWeddingDay
                                        ? BoxDecoration(
                                            color: accent,
                                            shape: BoxShape.circle,
                                          )
                                        : null,
                                    alignment: Alignment.center,
                                    child: Text(
                                      '$dayNum',
                                      style: TextStyle(
                                        fontSize:
                                            (11 * scale).clamp(8.5, 13.0),
                                        fontWeight: isWeddingDay
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: isWeddingDay
                                            ? Colors.white
                                            : textColor,
                                        fontFeatures: AppUiTokens.tabularNums,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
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

class _StudioActionNode extends StatelessWidget {
  const _StudioActionNode({
    required this.node,
    required this.scale,
    this.onOpenRsvp,
    this.onAddToCalendar,
    this.onOpenMaps,
    this.onOpenGifts,
  });

  final StudioNode node;
  final double scale;
  final VoidCallback? onOpenRsvp;
  final VoidCallback? onAddToCalendar;
  final VoidCallback? onOpenMaps;
  final VoidCallback? onOpenGifts;

  @override
  Widget build(BuildContext context) {
    final action = (node.action ?? 'rsvp').toLowerCase();
    final accent = _parseColor(node.accent, const Color(0xFF496737));
    final bg = _parseColor(node.background, const Color(0xFFFFFBF6));
    final isPrimary = action == 'rsvp';

    final (icon, handler, fallbackTitle) = switch (action) {
      'calendar' => (
          Icons.event_available_rounded,
          onAddToCalendar,
          'THÊM VÀO LỊCH',
        ),
      'map' => (Icons.directions_rounded, onOpenMaps, 'XEM BẢN ĐỒ'),
      'gift' => (Icons.card_giftcard_rounded, onOpenGifts, 'MỪNG CƯỚI'),
      _ => (Icons.how_to_reg_rounded, onOpenRsvp, 'XÁC NHẬN THAM DỰ'),
    };

    final fill = isPrimary ? accent : bg;
    final fg = isPrimary
        ? (_isLightColor(accent) ? const Color(0xFF2B241E) : Colors.white)
        : accent;

    return Material(
      color: fill,
      borderRadius: BorderRadius.circular(12 * scale),
      child: InkWell(
        key: Key('studio-action-$action'),
        borderRadius: BorderRadius.circular(12 * scale),
        onTap: handler,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12 * scale),
            border: Border.all(
              color: accent.withValues(alpha: isPrimary ? 0.9 : 0.45),
              width: 1.2,
            ),
          ),
          padding: EdgeInsets.symmetric(horizontal: 12 * scale),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: (17 * scale).clamp(13.0, 20.0), color: fg),
              SizedBox(width: 8 * scale),
              Flexible(
                child: Text(
                  node.title?.isNotEmpty == true ? node.title! : fallbackTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _studioTextStyle(
                    fontFamily: node.fontFamily,
                    fontSize: (14 * scale).clamp(10.5, 17.0),
                    color: fg,
                    fontWeight: '700',
                    letterSpacing: 0.7 * scale,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudioMapNode extends StatelessWidget {
  const _StudioMapNode({
    required this.node,
    required this.scale,
    required this.detail,
    this.onOpenMaps,
  });

  final StudioNode node;
  final double scale;
  final GuestInvitationDetail detail;
  final VoidCallback? onOpenMaps;

  @override
  Widget build(BuildContext context) {
    final bg = _parseColor(node.background, const Color(0xFFFFFBF6));
    final accent = _parseColor(node.accent, const Color(0xFF496737));
    final textColor = _parseColor(node.color, accent);
    final venueName = detail.venueName?.trim();
    final address = (detail.venueAddress?.trim().isNotEmpty == true)
        ? detail.venueAddress!.trim()
        : (node.address?.trim() ?? '');

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14 * scale),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      padding: EdgeInsets.all(14 * scale),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            children: [
              Container(
                width: (36 * scale).clamp(26.0, 42.0),
                height: (36 * scale).clamp(26.0, 42.0),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.location_on_rounded,
                  size: (20 * scale).clamp(15.0, 24.0),
                  color: accent,
                ),
              ),
              SizedBox(height: 8 * scale),
              Text(
                node.title?.isNotEmpty == true
                    ? node.title!
                    : 'ĐỊA ĐIỂM TIỆC CƯỚI',
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _studioTextStyle(
                  fontFamily: node.fontFamily,
                  fontSize: (14.5 * scale).clamp(10.5, 18.0),
                  color: textColor,
                  fontWeight: '600',
                  letterSpacing: 1.0 * scale,
                ),
              ),
            ],
          ),
          Column(
            children: [
              if (venueName != null && venueName.isNotEmpty)
                Text(
                  venueName,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: (13.5 * scale).clamp(10.5, 16.0),
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              if (address.isNotEmpty) ...[
                SizedBox(height: 4 * scale),
                Text(
                  address,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: (12 * scale).clamp(9.5, 14.0),
                    height: 1.35,
                    color: textColor.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ],
          ),
          SizedBox(
            width: double.infinity,
            height: (40 * scale).clamp(36.0, 44.0),
            child: OutlinedButton.icon(
              onPressed: onOpenMaps,
              style: OutlinedButton.styleFrom(
                foregroundColor: accent,
                side: BorderSide(color: accent.withValues(alpha: 0.5)),
                padding: EdgeInsets.symmetric(horizontal: 14 * scale),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10 * scale),
                ),
              ),
              icon: Icon(
                Icons.directions_rounded,
                size: (16 * scale).clamp(13.0, 18.0),
              ),
              label: Text(
                'Mở Google Maps',
                style: TextStyle(
                  fontSize: (12.5 * scale).clamp(11.0, 14.0),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StudioWishesNode extends StatelessWidget {
  const _StudioWishesNode({
    required this.node,
    required this.scale,
    required this.detail,
    this.onOpenWishes,
  });

  final StudioNode node;
  final double scale;
  final GuestInvitationDetail detail;
  final VoidCallback? onOpenWishes;

  @override
  Widget build(BuildContext context) {
    final bg = _parseColor(node.background, const Color(0xFFFFFBF6));
    final accent = _parseColor(node.accent, const Color(0xFF496737));
    final textColor = _parseColor(node.color, accent);

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14 * scale),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      padding: EdgeInsets.all(14 * scale),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            children: [
              Icon(
                Icons.favorite_border_rounded,
                size: (24 * scale).clamp(18.0, 28.0),
                color: accent,
              ),
              SizedBox(height: 6 * scale),
              Text(
                node.title?.isNotEmpty == true ? node.title! : 'SỔ LƯU BÚT',
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _studioTextStyle(
                  fontFamily: node.fontFamily,
                  fontSize: (15 * scale).clamp(11.0, 18.0),
                  color: textColor,
                  fontWeight: '600',
                  letterSpacing: 1.0 * scale,
                ),
              ),
            ],
          ),
          Text(
            detail.greeting?.isNotEmpty == true
                ? detail.greeting!
                : 'Gửi những lời chúc phúc chân thành tới cô dâu & chú rể trong ngày trọng đại.',
            textAlign: TextAlign.center,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: (12.5 * scale).clamp(10.0, 14.5),
              height: 1.45,
              color: textColor.withValues(alpha: 0.8),
            ),
          ),
          SizedBox(
            width: double.infinity,
            height: (42 * scale).clamp(36.0, 44.0),
            child: FilledButton.icon(
              onPressed: onOpenWishes,
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 14 * scale),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10 * scale),
                ),
              ),
              icon: Icon(
                Icons.edit_note_rounded,
                size: (17 * scale).clamp(14.0, 19.0),
              ),
              label: Text(
                'Gửi lời chúc & mừng cưới',
                style: TextStyle(
                  fontSize: (12.5 * scale).clamp(11.0, 14.0),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
