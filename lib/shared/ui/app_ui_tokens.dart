import 'package:flutter/material.dart';

/// Pure White Luxury Minimal design tokens for Mobile_InviteMe:
/// Pure White (#FFFFFF) canvas, Crisp Pearl (#F7F7F9) subtle surfaces,
/// Jet Ink (#111114) typography/CTAs, and restrained Bridal Rose (#C9335A) accent.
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
    required this.goldBg,
    required this.goldBorder,
    required this.goldText,
    required this.goldSolid,
    required this.cardShadow,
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
  final Color goldBg;
  final Color goldBorder;
  final Color goldText;
  final Color goldSolid;
  final Color cardShadow;

  static const String editorialFont = 'EBGaramond';
  static const String editorialFontVi = 'EBGaramondVi';
  static const List<String> editorialFontFallback = [editorialFontVi];
  static const List<FontFeature> tabularNums = [FontFeature.tabularFigures()];

  static const AppUiTokens light = AppUiTokens(
    bg: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF7F7F9),
    surfaceSubtle: Color(0xFFF1F2F5),
    border: Color(0xFFECECEF),
    divider: Color(0xFFF2F2F5),
    borderStrong: Color(0xFFD4D4D8),
    textPrimary: Color(0xFF111114),
    textSecondary: Color(0xFF52525B),
    textMuted: Color(0xFF71717A),
    ctaBg: Color(0xFF111114),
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
    redText: Color(0xFFDC2626),
    blueBg: Color(0xFFEFF6FF),
    blueText: Color(0xFF2563EB),
    purpleBg: Color(0xFFFAF5FF),
    purpleText: Color(0xFF7E22CE),
    roseTintBg: Color(0xFFFFF1F4),
    roseTintBorder: Color(0xFFFBCFE0),
    roseAccent: Color(0xFFC9335A),
    // Subtle neutral-rose accent tokens (eliminates muddy brown/yellow tones)
    goldBg: Color(0xFFF7F7F9),
    goldBorder: Color(0xFFE4E4E7),
    goldText: Color(0xFF3F3F46),
    goldSolid: Color(0xFFC9335A),
    cardShadow: Color(0x0F111114),
  );

  static const AppUiTokens dark = AppUiTokens(
    bg: Color(0xFF09090B),
    surface: Color(0xFF141417),
    surfaceMuted: Color(0xFF1C1C21),
    surfaceSubtle: Color(0xFF27272A),
    border: Color(0xFF27272A),
    divider: Color(0xFF1F1F23),
    borderStrong: Color(0xFF3F3F46),
    textPrimary: Color(0xFFFAFAFA),
    textSecondary: Color(0xFFD4D4D8),
    textMuted: Color(0xFFA1A1AA),
    ctaBg: Color(0xFFFAFAFA),
    ctaFg: Color(0xFF09090B),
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
    roseTintBorder: Color(0xFF5F2134),
    roseAccent: Color(0xFFFB7185),
    goldBg: Color(0xFF1C1C21),
    goldBorder: Color(0xFF3F3F46),
    goldText: Color(0xFFE4E4E7),
    goldSolid: Color(0xFFFB7185),
    cardShadow: Color(0x38000000),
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
    Color? goldBg,
    Color? goldBorder,
    Color? goldText,
    Color? goldSolid,
    Color? cardShadow,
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
      goldBg: goldBg ?? this.goldBg,
      goldBorder: goldBorder ?? this.goldBorder,
      goldText: goldText ?? this.goldText,
      goldSolid: goldSolid ?? this.goldSolid,
      cardShadow: cardShadow ?? this.cardShadow,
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
      goldBg: Color.lerp(goldBg, other.goldBg, t)!,
      goldBorder: Color.lerp(goldBorder, other.goldBorder, t)!,
      goldText: Color.lerp(goldText, other.goldText, t)!,
      goldSolid: Color.lerp(goldSolid, other.goldSolid, t)!,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t)!,
    );
  }
}

extension AppUiTokensContext on BuildContext {
  AppUiTokens get ui => AppUiTokens.of(this);
}
