import 'package:flutter/material.dart';

/// Unified minimalist high-contrast design tokens for the entire Mobile_InviteMe app,
/// supporting both Light and Dark mode while matching the iPhone Check-in Prototype.
@immutable
class AppUiTokens extends ThemeExtension<AppUiTokens> {
  const AppUiTokens({
    required this.bg,
    required this.surface,
    required this.surfaceMuted,
    required this.surfaceSubtle,
    required this.border,
    required this.divider,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.ctaBg,
    required this.ctaFg,
    required this.emeraldBg,
    required this.emeraldBorder,
    required this.emeraldText,
    required this.emeraldSolid,
    required this.amberBg,
    required this.amberBorder,
    required this.amberText,
    required this.amberSolid,
    required this.redBg,
    required this.redBorder,
    required this.redText,
    required this.blueBg,
    required this.blueText,
    required this.purpleBg,
    required this.purpleText,
    required this.roseTintBg,
    required this.roseTintBorder,
    required this.roseAccent,
  });

  final Color bg;
  final Color surface;
  final Color surfaceMuted;
  final Color surfaceSubtle;
  final Color border;
  final Color divider;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color ctaBg;
  final Color ctaFg;
  final Color emeraldBg;
  final Color emeraldBorder;
  final Color emeraldText;
  final Color emeraldSolid;
  final Color amberBg;
  final Color amberBorder;
  final Color amberText;
  final Color amberSolid;
  final Color redBg;
  final Color redBorder;
  final Color redText;
  final Color blueBg;
  final Color blueText;
  final Color purpleBg;
  final Color purpleText;
  final Color roseTintBg;
  final Color roseTintBorder;
  final Color roseAccent;

  static const List<FontFeature> tabularNums = [FontFeature.tabularFigures()];

  static const AppUiTokens light = AppUiTokens(
    bg: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF9FAFB),
    surfaceSubtle: Color(0xFFF3F4F6),
    border: Color(0xFFE5E7EB),
    divider: Color(0xFFF3F4F6),
    borderStrong: Color(0xFFD1D5DB),
    textPrimary: Color(0xFF111827),
    textSecondary: Color(0xFF4B5563),
    textMuted: Color(0xFF6B7280),
    ctaBg: Color(0xFF111827),
    ctaFg: Color(0xFFFFFFFF),
    emeraldBg: Color(0xFFECFDF5),
    emeraldBorder: Color(0xFFA7F3D0),
    emeraldText: Color(0xFF047857),
    emeraldSolid: Color(0xFF059669),
    amberBg: Color(0xFFFFFBEB),
    amberBorder: Color(0xFFFDE68A),
    amberText: Color(0xFFB45309),
    amberSolid: Color(0xFFD97706),
    redBg: Color(0xFFFEF2F2),
    redBorder: Color(0xFFFECACA),
    redText: Color(0xFFB91C1C),
    blueBg: Color(0xFFEFF6FF),
    blueText: Color(0xFF1D4ED8),
    purpleBg: Color(0xFFFAF5FF),
    purpleText: Color(0xFF7E22CE),
    roseTintBg: Color(0xFFFFF5F6),
    roseTintBorder: Color(0xFFFECDD3),
    roseAccent: Color(0xFFB83B5E),
  );

  static const AppUiTokens dark = AppUiTokens(
    bg: Color(0xFF0B0F17),
    surface: Color(0xFF111827),
    surfaceMuted: Color(0xFF161E2E),
    surfaceSubtle: Color(0xFF1F2937),
    border: Color(0xFF273244),
    divider: Color(0xFF1F2937),
    borderStrong: Color(0xFF374151),
    textPrimary: Color(0xFFF9FAFB),
    textSecondary: Color(0xFFD1D5DB),
    textMuted: Color(0xFF9CA3AF),
    ctaBg: Color(0xFFF9FAFB),
    ctaFg: Color(0xFF111827),
    emeraldBg: Color(0xFF064E3B),
    emeraldBorder: Color(0xFF065F46),
    emeraldText: Color(0xFF6EE7B7),
    emeraldSolid: Color(0xFF10B981),
    amberBg: Color(0xFF451A03),
    amberBorder: Color(0xFF78350F),
    amberText: Color(0xFFFCD34D),
    amberSolid: Color(0xFFF59E0B),
    redBg: Color(0xFF450A0A),
    redBorder: Color(0xFF7F1D1D),
    redText: Color(0xFFFCA5A5),
    blueBg: Color(0xFF172554),
    blueText: Color(0xFF93C5FD),
    purpleBg: Color(0xFF2E1065),
    purpleText: Color(0xFFD8B4FE),
    roseTintBg: Color(0xFF2A1219),
    roseTintBorder: Color(0xFF5C2234),
    roseAccent: Color(0xFFFB7185),
  );

  static AppUiTokens of(BuildContext context) {
    final ext = Theme.of(context).extension<AppUiTokens>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  @override
  AppUiTokens copyWith({
    Color? bg,
    Color? surface,
    Color? surfaceMuted,
    Color? surfaceSubtle,
    Color? border,
    Color? divider,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? ctaBg,
    Color? ctaFg,
    Color? emeraldBg,
    Color? emeraldBorder,
    Color? emeraldText,
    Color? emeraldSolid,
    Color? amberBg,
    Color? amberBorder,
    Color? amberText,
    Color? amberSolid,
    Color? redBg,
    Color? redBorder,
    Color? redText,
    Color? blueBg,
    Color? blueText,
    Color? purpleBg,
    Color? purpleText,
    Color? roseTintBg,
    Color? roseTintBorder,
    Color? roseAccent,
  }) {
    return AppUiTokens(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      border: border ?? this.border,
      divider: divider ?? this.divider,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      ctaBg: ctaBg ?? this.ctaBg,
      ctaFg: ctaFg ?? this.ctaFg,
      emeraldBg: emeraldBg ?? this.emeraldBg,
      emeraldBorder: emeraldBorder ?? this.emeraldBorder,
      emeraldText: emeraldText ?? this.emeraldText,
      emeraldSolid: emeraldSolid ?? this.emeraldSolid,
      amberBg: amberBg ?? this.amberBg,
      amberBorder: amberBorder ?? this.amberBorder,
      amberText: amberText ?? this.amberText,
      amberSolid: amberSolid ?? this.amberSolid,
      redBg: redBg ?? this.redBg,
      redBorder: redBorder ?? this.redBorder,
      redText: redText ?? this.redText,
      blueBg: blueBg ?? this.blueBg,
      blueText: blueText ?? this.blueText,
      purpleBg: purpleBg ?? this.purpleBg,
      purpleText: purpleText ?? this.purpleText,
      roseTintBg: roseTintBg ?? this.roseTintBg,
      roseTintBorder: roseTintBorder ?? this.roseTintBorder,
      roseAccent: roseAccent ?? this.roseAccent,
    );
  }

  @override
  AppUiTokens lerp(ThemeExtension<AppUiTokens>? other, double t) {
    if (other is! AppUiTokens) return this;
    return AppUiTokens(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      border: Color.lerp(border, other.border, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      ctaBg: Color.lerp(ctaBg, other.ctaBg, t)!,
      ctaFg: Color.lerp(ctaFg, other.ctaFg, t)!,
      emeraldBg: Color.lerp(emeraldBg, other.emeraldBg, t)!,
      emeraldBorder: Color.lerp(emeraldBorder, other.emeraldBorder, t)!,
      emeraldText: Color.lerp(emeraldText, other.emeraldText, t)!,
      emeraldSolid: Color.lerp(emeraldSolid, other.emeraldSolid, t)!,
      amberBg: Color.lerp(amberBg, other.amberBg, t)!,
      amberBorder: Color.lerp(amberBorder, other.amberBorder, t)!,
      amberText: Color.lerp(amberText, other.amberText, t)!,
      amberSolid: Color.lerp(amberSolid, other.amberSolid, t)!,
      redBg: Color.lerp(redBg, other.redBg, t)!,
      redBorder: Color.lerp(redBorder, other.redBorder, t)!,
      redText: Color.lerp(redText, other.redText, t)!,
      blueBg: Color.lerp(blueBg, other.blueBg, t)!,
      blueText: Color.lerp(blueText, other.blueText, t)!,
      purpleBg: Color.lerp(purpleBg, other.purpleBg, t)!,
      purpleText: Color.lerp(purpleText, other.purpleText, t)!,
      roseTintBg: Color.lerp(roseTintBg, other.roseTintBg, t)!,
      roseTintBorder: Color.lerp(roseTintBorder, other.roseTintBorder, t)!,
      roseAccent: Color.lerp(roseAccent, other.roseAccent, t)!,
    );
  }
}

extension AppUiTokensContext on BuildContext {
  AppUiTokens get ui => AppUiTokens.of(this);
}
