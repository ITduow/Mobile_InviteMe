import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/local_storage_service.dart';
import '../../features/guest/presentation/widgets/studio_invitation_viewer.dart';
import 'app_ui_components.dart';
import 'app_ui_tokens.dart';

/// Standard photography aspect ratios for wedding cover frames.
enum CoverAspectPreset {
  classic3x2('3:2', 'Chuẩn ảnh cưới', 3 / 2),
  wide16x9('16:9', 'Bìa rộng', 16 / 9),
  editorial4x3('4:3', 'Album cổ điển', 4 / 3),
  square1x1('1:1', 'Khung vuông', 1.0),
  portrait4x5('4:5', 'Ảnh đứng', 4 / 5);

  const CoverAspectPreset(this.ratioLabel, this.label, this.aspectRatio);

  final String ratioLabel;
  final String label;
  final double aspectRatio;

  static CoverAspectPreset fromName(String? raw) {
    for (final v in values) {
      if (v.name == raw) return v;
    }
    return CoverAspectPreset.classic3x2;
  }
}

/// Curated editorial frame treatments for wedding cover photographs.
enum CoverFrameStyle {
  editorial('Tràn viền', Icons.crop_original_rounded),
  galleryMat('Viền trắng', Icons.filter_frames_rounded),
  doubleGold('Chỉ đôi', Icons.auto_awesome_mosaic_outlined),
  arch('Khung vòm', Icons.door_front_door_outlined),
  polaroid('Polaroid', Icons.photo_album_outlined);

  const CoverFrameStyle(this.label, this.icon);

  final String label;
  final IconData icon;

  static CoverFrameStyle fromName(String? raw) {
    for (final v in values) {
      if (v.name == raw) return v;
    }
    return CoverFrameStyle.galleryMat;
  }
}

/// Focal alignment to prevent awkward cropping of faces in wedding photos.
enum CoverFocalAlignment {
  top('Ưu tiên trên', Alignment(0, -0.55)),
  center('Chính giữa', Alignment.center),
  bottom('Ưu tiên dưới', Alignment(0, 0.55));

  const CoverFocalAlignment(this.label, this.alignment);

  final String label;
  final Alignment alignment;

  static CoverFocalAlignment fromName(String? raw) {
    for (final v in values) {
      if (v.name == raw) return v;
    }
    return CoverFocalAlignment.top;
  }
}

/// Per-wedding display framing preference stored locally so couples can tune
/// how their cover photo is framed without changing backend schema.
final class WeddingCoverFrameConfig extends Equatable {
  const WeddingCoverFrameConfig({
    this.aspect = CoverAspectPreset.classic3x2,
    this.frameStyle = CoverFrameStyle.galleryMat,
    this.focal = CoverFocalAlignment.top,
  });

  factory WeddingCoverFrameConfig.fromJson(Map<String, dynamic> json) {
    return WeddingCoverFrameConfig(
      aspect: CoverAspectPreset.fromName(json['aspect'] as String?),
      frameStyle: CoverFrameStyle.fromName(json['frameStyle'] as String?),
      focal: CoverFocalAlignment.fromName(json['focal'] as String?),
    );
  }

  final CoverAspectPreset aspect;
  final CoverFrameStyle frameStyle;
  final CoverFocalAlignment focal;

  WeddingCoverFrameConfig copyWith({
    CoverAspectPreset? aspect,
    CoverFrameStyle? frameStyle,
    CoverFocalAlignment? focal,
  }) {
    return WeddingCoverFrameConfig(
      aspect: aspect ?? this.aspect,
      frameStyle: frameStyle ?? this.frameStyle,
      focal: focal ?? this.focal,
    );
  }

  Map<String, dynamic> toJson() => {
        'aspect': aspect.name,
        'frameStyle': frameStyle.name,
        'focal': focal.name,
      };

  @override
  List<Object?> get props => [aspect, frameStyle, focal];
}

/// Built-in high-resolution curated cover presets bundled in app assets.
/// Each preset can be applied directly (uploaded to backend cover endpoint).
final class WeddingCoverPresetItem {
  const WeddingCoverPresetItem({
    required this.id,
    required this.title,
    required this.assetPath,
    required this.fileName,
    required this.recommendedAspect,
    required this.recommendedFrame,
  });

  final String id;
  final String title;
  final String assetPath;
  final String fileName;
  final CoverAspectPreset recommendedAspect;
  final CoverFrameStyle recommendedFrame;
}

const List<WeddingCoverPresetItem> kCuratedWeddingCoverPresets = [
  WeddingCoverPresetItem(
    id: 'meadow',
    title: 'Đồng cỏ nắng sớm',
    assetPath: 'assets/images/templates/story-meadow.png',
    fileName: 'story-meadow.png',
    recommendedAspect: CoverAspectPreset.classic3x2,
    recommendedFrame: CoverFrameStyle.galleryMat,
  ),
  WeddingCoverPresetItem(
    id: 'portrait',
    title: 'Uyên ương cổ điển',
    assetPath: 'assets/images/templates/invite-portrait.png',
    fileName: 'invite-portrait.png',
    recommendedAspect: CoverAspectPreset.classic3x2,
    recommendedFrame: CoverFrameStyle.doubleGold,
  ),
  WeddingCoverPresetItem(
    id: 'minimal-warm',
    title: 'Tối giản ấm áp',
    assetPath: 'assets/images/template-studio/minimalism-brown/photo-3.webp',
    fileName: 'minimal-warm.webp',
    recommendedAspect: CoverAspectPreset.wide16x9,
    recommendedFrame: CoverFrameStyle.editorial,
  ),
  WeddingCoverPresetItem(
    id: 'garden',
    title: 'Vườn hoa lãng mạn',
    assetPath: 'assets/images/template-studio/collection/photo-garden.webp',
    fileName: 'photo-garden.webp',
    recommendedAspect: CoverAspectPreset.portrait4x5,
    recommendedFrame: CoverFrameStyle.arch,
  ),
  WeddingCoverPresetItem(
    id: 'traditional',
    title: 'Áo dài truyền thống',
    assetPath: 'assets/images/template-studio/collection/photo-traditional.webp',
    fileName: 'photo-traditional.webp',
    recommendedAspect: CoverAspectPreset.portrait4x5,
    recommendedFrame: CoverFrameStyle.polaroid,
  ),
  WeddingCoverPresetItem(
    id: 'story-one',
    title: 'Khoảnh khắc hạnh phúc',
    assetPath: 'assets/images/template-studio/story-collection/photo-1.webp',
    fileName: 'story-moment.webp',
    recommendedAspect: CoverAspectPreset.square1x1,
    recommendedFrame: CoverFrameStyle.galleryMat,
  ),
];

String _coverStyleKey(String weddingId) => 'wedding_cover_frame_$weddingId';

final weddingCoverFrameConfigProvider = StateNotifierProvider.family<
    WeddingCoverFrameConfigNotifier, WeddingCoverFrameConfig, String>(
  (ref, weddingId) {
    LocalStorageService? storage;
    try {
      storage = ref.watch(localStorageProvider);
    } catch (_) {
      storage = null;
    }
    return WeddingCoverFrameConfigNotifier(
      weddingId: weddingId,
      storage: storage,
    );
  },
);

final class WeddingCoverFrameConfigNotifier
    extends StateNotifier<WeddingCoverFrameConfig> {
  WeddingCoverFrameConfigNotifier({
    required this.weddingId,
    required LocalStorageService? storage,
  })  : _storage = storage,
        super(_loadInitial(weddingId, storage));

  final String weddingId;
  final LocalStorageService? _storage;

  static WeddingCoverFrameConfig _loadInitial(
    String weddingId,
    LocalStorageService? storage,
  ) {
    if (storage == null) return const WeddingCoverFrameConfig();
    final raw = storage.getString(_coverStyleKey(weddingId));
    if (raw == null || raw.trim().isEmpty) {
      return const WeddingCoverFrameConfig();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return WeddingCoverFrameConfig.fromJson(decoded);
      }
    } catch (_) {
      // Ignore corrupt preference and fall back to default.
    }
    return const WeddingCoverFrameConfig();
  }

  Future<void> update(WeddingCoverFrameConfig next) async {
    state = next;
    await _storage?.setString(
      _coverStyleKey(weddingId),
      jsonEncode(next.toJson()),
    );
  }
}

/// Publication-grade framed wedding cover photo widget supporting 5 standard
/// aspect ratios (`3:2`, `16:9`, `4:3`, `1:1`, `4:5`), 5 luxury frame styles
/// (`editorial`, `galleryMat`, `doubleGold`, `arch`, `polaroid`), focal
/// alignment (face-safe top framing by default), optional overlay badges, and
/// an editorial empty-cover canvas when no image has been uploaded yet.
class WeddingCoverFrameWidget extends StatelessWidget {
  const WeddingCoverFrameWidget({
    super.key,
    required this.weddingTitle,
    required this.coverImageUrl,
    required this.webBaseUrl,
    this.apiOrigin = '',
    this.config = const WeddingCoverFrameConfig(),
    this.topOverlay,
    this.captionSubtitle,
    this.maxHeight = 360,
    this.compactEmptyHeight = 148,
    this.onTapImage,
  });

  final String weddingTitle;
  final String? coverImageUrl;
  final String webBaseUrl;
  final String apiOrigin;
  final WeddingCoverFrameConfig config;
  final Widget? topOverlay;
  final String? captionSubtitle;
  final double maxHeight;
  final double compactEmptyHeight;
  final VoidCallback? onTapImage;

  bool get _hasPhoto =>
      coverImageUrl != null && coverImageUrl!.trim().isNotEmpty;

  Widget _buildEmptyEditorialCanvas(
    BuildContext context,
    AppUiTokens ui,
    bool isDark,
  ) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF281A20), Color(0xFF1A1418)]
              : const [Color(0xFFFFF7F9), Color(0xFFFDEBF0)],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: ui.roseAccent.withValues(alpha: isDark ? 0.25 : 0.2),
                  ),
                ),
              ),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: ui.surface.withValues(alpha: 0.92),
                    shape: BoxShape.circle,
                    border: Border.all(color: ui.roseTintBorder),
                  ),
                  child: Icon(
                    Icons.photo_camera_outlined,
                    size: 19,
                    color: ui.roseAccent,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'KHUNG ẢNH BÌA ${config.aspect.ratioLabel}',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.3,
                    color: ui.roseAccent,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Chạm "Thêm ảnh bìa" để chọn ảnh cưới hoặc khung mẫu',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: ui.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoCore(BuildContext context, AppUiTokens ui, bool isDark) {
    final fallback = _buildEmptyEditorialCanvas(context, ui, isDark);
    if (!_hasPhoto) return fallback;

    final image = StudioSmartImage(
      rawUrl: coverImageUrl,
      webBaseUrl: webBaseUrl,
      apiOrigin: apiOrigin,
      fit: BoxFit.cover,
      alignment: config.focal.alignment,
      width: double.infinity,
      height: double.infinity,
      placeholderColor: ui.roseTintBg,
      errorWidget: fallback,
    );

    if (onTapImage == null) return image;
    return GestureDetector(
      onTap: onTapImage,
      child: image,
    );
  }

  Widget _wrapWithAspectRatio(Widget child) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: _hasPhoto ? maxHeight : compactEmptyHeight,
      ),
      child: _hasPhoto
          ? AspectRatio(
              aspectRatio: config.aspect.aspectRatio,
              child: child,
            )
          : SizedBox(
              width: double.infinity,
              height: compactEmptyHeight,
              child: child,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final photo = _buildPhotoCore(context, ui, isDark);

    Widget framed;
    switch (config.frameStyle) {
      case CoverFrameStyle.editorial:
        framed = _wrapWithAspectRatio(
          Stack(
            fit: StackFit.expand,
            children: [
              photo,
              if (_hasPhoto)
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.34),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.16),
                        ],
                        stops: const [0.0, 0.48, 1.0],
                      ),
                    ),
                  ),
                ),
              if (_hasPhoto)
                IgnorePointer(
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.32),
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );

      case CoverFrameStyle.galleryMat:
        framed = Container(
          color: isDark ? const Color(0xFF17171B) : const Color(0xFFFAF9F8),
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          child: Container(
            decoration: BoxDecoration(
              color: ui.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: ui.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.08),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.all(5),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: _wrapWithAspectRatio(
                Stack(
                  fit: StackFit.expand,
                  children: [
                    photo,
                    if (_hasPhoto)
                      IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.30),
                                Colors.transparent,
                              ],
                              stops: const [0.0, 0.42],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );

      case CoverFrameStyle.doubleGold:
        const goldColor = Color(0xFFC8A46B);
        framed = Container(
          color: isDark ? const Color(0xFF1A1614) : const Color(0xFFFFFDF9),
          padding: const EdgeInsets.all(12),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: goldColor.withValues(alpha: 0.55),
                width: 1.2,
              ),
            ),
            padding: const EdgeInsets.all(4),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: _wrapWithAspectRatio(
                Stack(
                  fit: StackFit.expand,
                  children: [
                    photo,
                    if (_hasPhoto)
                      IgnorePointer(
                        child: Padding(
                          padding: const EdgeInsets.all(7),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.45),
                                width: 0.9,
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (_hasPhoto)
                      IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.30),
                                Colors.transparent,
                              ],
                              stops: const [0.0, 0.42],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );

      case CoverFrameStyle.arch:
        const archRadius = BorderRadius.only(
          topLeft: Radius.circular(160),
          topRight: Radius.circular(160),
          bottomLeft: Radius.circular(14),
          bottomRight: Radius.circular(14),
        );
        framed = Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? const [Color(0xFF23181D), Color(0xFF161518)]
                  : const [Color(0xFFFFF5F7), Color(0xFFFFFFFF)],
            ),
          ),
          padding: const EdgeInsets.fromLTRB(20, 44, 20, 14),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: archRadius,
                  border: Border.all(
                    color: ui.roseAccent.withValues(alpha: 0.32),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color:
                          Colors.black.withValues(alpha: isDark ? 0.3 : 0.09),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(5),
                child: ClipRRect(
                  borderRadius: archRadius,
                  child: _wrapWithAspectRatio(photo),
                ),
              ),
            ),
          ),
        );

      case CoverFrameStyle.polaroid:
        framed = Container(
          color: isDark ? const Color(0xFF151518) : const Color(0xFFF6F5F4),
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1F1F24) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: ui.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.1),
                  blurRadius: 16,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(9, 9, 9, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: _wrapWithAspectRatio(
                    Stack(
                      fit: StackFit.expand,
                      children: [
                        photo,
                        if (_hasPhoto)
                          IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.black.withValues(alpha: 0.28),
                                    Colors.transparent,
                                  ],
                                  stops: const [0.0, 0.42],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  weddingTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: editorialTextStyle(
                    context,
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                if (captionSubtitle != null &&
                    captionSubtitle!.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    captionSubtitle!.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      letterSpacing: 0.6,
                      color: ui.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
    }

    if (topOverlay == null) return framed;

    final isWideEdge = config.frameStyle == CoverFrameStyle.editorial ||
        config.frameStyle == CoverFrameStyle.arch;

    return Stack(
      children: [
        framed,
        Positioned(
          top: isWideEdge ? 12 : 20,
          left: isWideEdge ? 12 : 20,
          right: isWideEdge ? 12 : 20,
          child: topOverlay!,
        ),
      ],
    );
  }
}

/// Full-screen pinch-to-zoom viewer for inspecting the wedding cover photo.
void showWeddingCoverLightbox(
  BuildContext context, {
  required String rawUrl,
  required String webBaseUrl,
  required String apiOrigin,
  required String title,
}) {
  showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.92),
    builder: (ctx) => Dialog.fullscreen(
      backgroundColor: Colors.black.withValues(alpha: 0.94),
      child: Stack(
        children: [
          Center(
            child: InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: StudioSmartImage(
                rawUrl: rawUrl,
                webBaseUrl: webBaseUrl,
                apiOrigin: apiOrigin,
                fit: BoxFit.contain,
                placeholderColor: Colors.transparent,
                errorWidget: const Icon(
                  Icons.broken_image_outlined,
                  color: Colors.white54,
                  size: 48,
                ),
              ),
            ),
          ),
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black54,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
