import 'package:flutter/material.dart';

import '../app/theme.dart';

/// Big outlined "sticker" text, the label style from the short-form guessing videos:
/// a bright fill with a thick dark edge, so a number or item name reads at a glance
/// from across the table. Used for secrets and reveals, never for body text.
class StickerText extends StatelessWidget {
  const StickerText(
    this.text, {
    super.key,
    this.color = AppColors.primary,
    this.size = 56,
    this.tilt = 0,
    this.maxLines = 2,
  });

  final String text;
  final Color color;
  final double size;

  /// Small rotation in turns (0.01 ≈ 3.6°). A slight tilt makes it feel stuck on, not typeset.
  final double tilt;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(
      fontFamily: AppTheme.font,
      fontSize: size,
      fontWeight: FontWeight.w800,
      height: 1.0,
      letterSpacing: -size * 0.02,
    );
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size * 0.16
      ..strokeJoin = StrokeJoin.round
      ..color = AppColors.stickerEdge;

    Text layer(TextStyle style) =>
        Text(text, textAlign: TextAlign.center, maxLines: maxLines, overflow: TextOverflow.ellipsis, style: style);

    return Semantics(
      label: text,
      excludeSemantics: true,
      child: RotationTransition(
        turns: AlwaysStoppedAnimation(tilt),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Stack(
            children: [
              layer(base.copyWith(foreground: edge)),
              layer(base.copyWith(color: color)),
            ],
          ),
        ),
      ),
    );
  }
}
