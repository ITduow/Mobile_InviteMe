import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_ui_tokens.dart';

/// Editorial serif typography helper using bundled SIL OFL `EBGaramond`.
TextStyle editorialTextStyle(
  BuildContext context, {
  double fontSize = 22,
  FontWeight fontWeight = FontWeight.w600,
  FontStyle fontStyle = FontStyle.normal,
  Color? color,
  double? height,
  double letterSpacing = -0.2,
}) {
  return TextStyle(
    fontFamily: AppUiTokens.editorialFont,
    fontFamilyFallback: AppUiTokens.editorialFontFallback,
    fontSize: fontSize,
    fontWeight: fontWeight,
    fontStyle: fontStyle,
    color: color ?? context.ui.textPrimary,
    height: height,
    letterSpacing: letterSpacing,
  );
}

/// Unified Warm Editorial Sticky Header (compact 1-tier, optional serif title).
class UiStickyHeader extends StatelessWidget {
  const UiStickyHeader({
    super.key,
    this.kicker,
    required this.title,
    this.leading,
    this.trailing,
    this.bottom,
    this.safeTop = true,
    this.editorialTitle = false,
  });

  final String? kicker;
  final String title;
  final Widget? leading;
  final Widget? trailing;
  final Widget? bottom;
  final bool safeTop;
  final bool editorialTitle;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final topPad = safeTop ? MediaQuery.of(context).padding.top : 0.0;

    return Container(
      padding: EdgeInsets.fromLTRB(20, topPad + 12, 20, 12),
      decoration: BoxDecoration(
        color: ui.surface,
        border: Border(bottom: BorderSide(color: ui.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (kicker != null && kicker!.isNotEmpty)
                      Text(
                        kicker!.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.05,
                          color: ui.textMuted,
                        ),
                      ),
                    if (kicker != null && kicker!.isNotEmpty)
                      const SizedBox(height: 1.5),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: editorialTitle
                          ? editorialTextStyle(
                              context,
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                              height: 1.12,
                            )
                          : TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.3,
                              color: ui.textPrimary,
                            ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ],
            ],
          ),
          if (bottom != null) ...[
            const SizedBox(height: 10),
            bottom!,
          ],
        ],
      ),
    );
  }
}

/// Refined tactile Segmented Control on warm linen track.
class UiSegmentedControl<T> extends StatelessWidget {
  const UiSegmentedControl({
    super.key,
    required this.items,
    required this.selected,
    required this.onChanged,
  });

  final List<({T value, String label})> items;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: ui.surfaceSubtle,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: items.map((item) {
          final isSelected = item.value == selected;
          return Expanded(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(9),
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(item.value);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(
                    vertical: 8.5,
                    horizontal: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? ui.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    border: isSelected
                        ? Border.all(color: ui.border.withValues(alpha: 0.7))
                        : Border.all(color: Colors.transparent),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: ui.cardShadow,
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                      color: isSelected ? ui.textPrimary : ui.textMuted,
                      fontFeatures: AppUiTokens.tabularNums,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Compact N-column stats row with tabular numerals & soft elevation.
class UiStatGrid extends StatelessWidget {
  const UiStatGrid({
    super.key,
    required this.stats,
  });

  final List<({String value, String label, Color? valueColor})> stats;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Row(
      children: [
        for (var i = 0; i < stats.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                color: ui.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: ui.border.withValues(alpha: 0.8)),
                boxShadow: [
                  BoxShadow(
                    color: ui.cardShadow,
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Text(
                    stats[i].value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: stats[i].valueColor ?? ui.textPrimary,
                      fontFeatures: AppUiTokens.tabularNums,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    stats[i].label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: ui.textMuted,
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

/// Elevated editorial card on Warm Ivory canvas with soft shadow and optional left accent.
class UiSectionCard extends StatelessWidget {
  const UiSectionCard({
    super.key,
    required this.child,
    this.padding,
    this.backgroundColor,
    this.borderColor,
    this.elevated = true,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? ui.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: borderColor ?? ui.border.withValues(alpha: 0.8),
        ),
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: ui.cardShadow,
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: padding != null ? Padding(padding: padding!, child: child) : child,
    );
  }
}

/// Uppercase small section heading.
class UiSectionHeading extends StatelessWidget {
  const UiSectionHeading(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          text.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.75,
            color: ui.textMuted,
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Small semantic status badge.
class UiStatusPill extends StatelessWidget {
  const UiStatusPill({
    super.key,
    required this.text,
    required this.background,
    required this.foreground,
    this.borderColor,
    this.roundedFull = false,
  });

  final String text;
  final Color background;
  final Color foreground;
  final Color? borderColor;
  final bool roundedFull;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(roundedFull ? 999 : 8),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: foreground,
          fontFeatures: AppUiTokens.tabularNums,
        ),
      ),
    );
  }
}

/// Clean search input on warm surface.
class UiSearchField extends StatelessWidget {
  const UiSearchField({
    super.key,
    this.controller,
    required this.hintText,
    this.onChanged,
    this.onSubmitted,
    this.suffixIcon,
    this.prefixIcon = Icons.search_rounded,
  });

  final TextEditingController? controller;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffixIcon;
  final IconData prefixIcon;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return TextField(
      controller: controller,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: TextStyle(fontSize: 14, color: ui.textPrimary),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: ui.surface,
        hintText: hintText,
        hintStyle: TextStyle(fontSize: 13.5, color: ui.textMuted),
        prefixIcon: Icon(prefixIcon, size: 19, color: ui.textMuted),
        suffixIcon: suffixIcon,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: ui.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: ui.roseAccent, width: 1.4),
        ),
      ),
    );
  }
}

enum UiButtonTone { ink, brand, emerald }

/// Tactile primary CTA button supporting Ink, Rose Brand, and Emerald tones.
class UiPrimaryButton extends StatelessWidget {
  const UiPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.compact = false,
    this.tone = UiButtonTone.ink,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool compact;
  final UiButtonTone tone;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final (bg, fg) = switch (tone) {
      UiButtonTone.ink => (ui.ctaBg, ui.ctaFg),
      UiButtonTone.brand => (ui.roseAccent, Colors.white),
      UiButtonTone.emerald => (ui.emeraldSolid, Colors.white),
    };

    return ElevatedButton(
      onPressed: (loading || onPressed == null)
          ? null
          : () {
              HapticFeedback.lightImpact();
              onPressed!();
            },
      style: ElevatedButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        disabledBackgroundColor: ui.border,
        disabledForegroundColor: ui.textMuted,
        elevation: 0,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 13 : 18,
          vertical: compact ? 9 : 14,
        ),
        minimumSize: compact ? Size.zero : const Size.fromHeight(48),
        tapTargetSize: compact
            ? MaterialTapTargetSize.shrinkWrap
            : MaterialTapTargetSize.padded,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(compact ? 10 : 14),
        ),
      ),
      child: loading
          ? SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: fg,
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: compact ? 15 : 18),
                  const SizedBox(width: 7),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: compact ? 12.5 : 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

/// Dashed-border secondary action button (+ Thêm ..., + Mời ...).
class UiDashedActionButton extends StatelessWidget {
  const UiDashedActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onPressed == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onPressed!();
            },
      child: CustomPaint(
        painter: _UiDashedBorderPainter(color: ui.borderStrong, radius: 14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
          decoration: BoxDecoration(
            color: ui.surfaceMuted.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: ui.textSecondary),
                const SizedBox(width: 7),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: ui.textSecondary,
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

class _UiDashedBorderPainter extends CustomPainter {
  const _UiDashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        final end = (d + 5.0).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(d, end), paint);
        d += 9.0;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _UiDashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

/// Editorial bottom navigation bar with soft active pill tint & haptic click.
class UiMinimalNavBar extends StatelessWidget {
  const UiMinimalNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.accentActive = false,
  });

  final List<({IconData icon, IconData? activeIcon, String label, int badge})>
      items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool accentActive;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final activeColor = accentActive ? ui.roseAccent : ui.textPrimary;
    final activePillBg = accentActive ? ui.roseTintBg : ui.surfaceSubtle;

    return Container(
      decoration: BoxDecoration(
        color: ui.surface,
        border: Border(top: BorderSide(color: ui.divider)),
        boxShadow: [
          BoxShadow(
            color: ui.cardShadow,
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onSelected(i);
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: i == selectedIndex
                                ? activePillBg
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Icon(
                                i == selectedIndex
                                    ? (items[i].activeIcon ?? items[i].icon)
                                    : items[i].icon,
                                size: 21,
                                color: i == selectedIndex
                                    ? activeColor
                                    : ui.textMuted,
                              ),
                              if (items[i].badge > 0)
                                Positioned(
                                  right: -9,
                                  top: -5,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4.5,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: ui.roseAccent,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      items[i].badge > 99
                                          ? '99+'
                                          : '${items[i].badge}',
                                      style: const TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                        fontFeatures: AppUiTokens.tabularNums,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2.5),
                        Text(
                          items[i].label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: i == selectedIndex
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: i == selectedIndex
                                ? activeColor
                                : ui.textMuted,
                          ),
                        ),
                      ],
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

/// Consistent Bottom Sheet shell with handle bar, warm radius-28 corners, keyboard-aware.
class UiBottomSheetShell extends StatelessWidget {
  const UiBottomSheetShell({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final maxHeight = MediaQuery.of(context).size.height * 0.88;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: ui.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 10, 20, bottomInset + 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: ui.borderStrong,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            color: ui.textPrimary,
                          ),
                        ),
                        if (subtitle != null && subtitle!.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            subtitle!,
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.35,
                              color: ui.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 19,
                      color: ui.textMuted,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// Filter pill button (used across Guests, Gifts, Notifications).
class UiFilterPill extends StatelessWidget {
  const UiFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6.5),
        decoration: BoxDecoration(
          color: selected ? ui.ctaBg : ui.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? ui.ctaBg : ui.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? ui.ctaFg : ui.textSecondary,
            fontFeatures: AppUiTokens.tabularNums,
          ),
        ),
      ),
    );
  }
}

/// Friendly warm empty-state card with tinted icon medallion.
class UiEmptyStateCard extends StatelessWidget {
  const UiEmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return UiSectionCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: ui.roseTintBg,
              shape: BoxShape.circle,
              border: Border.all(color: ui.roseTintBorder),
            ),
            child: Icon(icon, size: 24, color: ui.roseAccent),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: ui.textPrimary,
            ),
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: ui.textMuted,
              ),
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: 14),
            action!,
          ],
        ],
      ),
    );
  }
}

/// Warm Editorial skeleton placeholder that adapts safely to both bounded
/// compact boxes (e.g. QR frame) and unbounded scroll views.
class UiLoadingSkeleton extends StatelessWidget {
  const UiLoadingSkeleton({super.key, this.cardCount = 2});

  final int cardCount;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxHeight < 260 || constraints.maxWidth < 260) {
          return Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: ui.roseAccent,
              ),
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  minHeight: 3,
                  backgroundColor: ui.surfaceSubtle,
                  valueColor: AlwaysStoppedAnimation<Color>(ui.roseAccent),
                ),
              ),
              const SizedBox(height: 16),
              for (var i = 0; i < cardCount; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                UiSectionCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: ui.surfaceSubtle,
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  height: 12,
                                  width: 140,
                                  decoration: BoxDecoration(
                                    color: ui.surfaceSubtle,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  height: 10,
                                  width: 190,
                                  decoration: BoxDecoration(
                                    color: ui.surfaceMuted,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Container(
                        height: 34,
                        decoration: BoxDecoration(
                          color: ui.surfaceMuted,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
