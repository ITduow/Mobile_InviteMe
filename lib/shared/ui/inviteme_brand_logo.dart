import 'package:flutter/material.dart';

import 'app_ui_tokens.dart';

enum BrandLogoSize { sm, md, lg, xl }

/// Official InviteMe brand logo mirroring Web's `brand-logo.tsx` 1:1
/// (`inviteme-logo.png`, rounded 28% mark, `#FAF8F2` base, 245% crop).
class InviteMeBrandLogo extends StatelessWidget {
  const InviteMeBrandLogo({
    super.key,
    this.size = BrandLogoSize.md,
    this.markOnly = false,
  });

  final BrandLogoSize size;
  final bool markOnly;

  static const String assetPath = 'assets/images/inviteme-logo.png';

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final (markDim, fontSize, gap) = switch (size) {
      BrandLogoSize.sm => (32.0, 17.0, 8.0),
      BrandLogoSize.md => (40.0, 20.0, 8.0),
      BrandLogoSize.lg => (48.0, 24.0, 10.0),
      BrandLogoSize.xl => (60.0, 30.0, 12.0),
    };

    final mark = Container(
      width: markDim,
      height: markDim,
      decoration: BoxDecoration(
        color: const Color(0xFFFAF8F2),
        borderRadius: BorderRadius.circular(markDim * 0.28),
        border: Border.all(color: ui.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            left: -markDim * 0.725,
            top: -markDim * 0.56,
            width: markDim * 2.45,
            height: markDim * 2.45,
            child: Image.asset(
              assetPath,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, _, _) => Center(
                child: Icon(
                  Icons.favorite_rounded,
                  size: markDim * 0.45,
                  color: ui.roseAccent,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    if (markOnly) return mark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(width: gap),
        Text(
          'InviteMe',
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: ui.textPrimary,
            height: 1.0,
          ),
        ),
      ],
    );
  }
}
