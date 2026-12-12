import 'package:flutter/material.dart';

import '../app/theme.dart';

/// The Oddball mark drawn in Flutter: three balls, the middle one lifted, bigger and yellow.
/// Same geometry as assets/brand/icon.svg, so the launcher icon and the home screen match.
class OddballMark extends StatelessWidget {
  const OddballMark({super.key, this.size = 40});

  /// Radius of the yellow ball.
  final double size;

  @override
  Widget build(BuildContext context) {
    final r = size;
    final small = r * 0.62;
    final gap = r * 1.62;
    final lift = r * 0.42;
    final width = gap * 2 + small * 2;
    final height = r * 2 + lift;
    Widget ball(double cx, double cy, double radius, Color color) => Positioned(
          left: cx - radius,
          top: cy - radius,
          child: Container(
            width: radius * 2,
            height: radius * 2,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        );
    final cx = width / 2;
    final cy = r + lift * 0.6;
    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: height + small * 0.2,
        child: Stack(
          children: [
            ball(cx - gap, cy + lift * 0.35, small, AppColors.text),
            ball(cx + gap, cy + lift * 0.35, small, AppColors.text),
            ball(cx, cy - lift, r, AppColors.primary),
            ball(cx - r * 0.32, cy - lift - r * 0.34, r * 0.2, const Color(0xFFFFF3B8)),
          ],
        ),
      ),
    );
  }
}

/// Mark plus the lowercase name, for the home screen header.
class OddballWordmark extends StatelessWidget {
  const OddballWordmark({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      label: 'Oddball',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const OddballMark(size: 22),
          const SizedBox(width: 14),
          ExcludeSemantics(
            child: Text(
              'oddball',
              style: Theme.of(context).textTheme.displayMedium?.copyWith(height: 1.0),
            ),
          ),
        ],
      ),
    );
  }
}
