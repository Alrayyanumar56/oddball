import 'package:flutter/material.dart';

import '../app/theme.dart';

/// Highlighted text for secrets and reveals: heavy dark type on a flat highlighter
/// block, like a word marked up in print. Reads at a glance from across the table.
/// Used for secrets and reveals only, never for body text.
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

  /// The highlighter colour behind the text.
  final Color color;
  final double size;

  /// Small rotation in turns (0.01 ≈ 3.6°), for the one moment that should feel stamped on.
  final double tilt;
  final int maxLines;

  /// Dark ink on light highlighters; ivory on the red-orange stamp.
  static Color inkOn(Color background) => background.computeLuminance() > 0.35 ? AppColors.onPrimary : AppColors.ivory;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: RotationTransition(
        turns: AlwaysStoppedAnimation(tilt),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: size * 0.22, vertical: size * 0.08),
            color: color,
            child: Text(
              text,
              textAlign: TextAlign.center,
              maxLines: maxLines,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppTheme.font,
                fontSize: size,
                fontWeight: FontWeight.w800,
                height: 1.05,
                letterSpacing: -size * 0.02,
                color: inkOn(color),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
