import 'package:flutter/material.dart';

import '../app/theme.dart';

/// The Oddball mark: three dots. Two ivory dots sit on the line; the red-orange one in
/// the middle is bigger and lifted, the odd one out.
/// Same geometry as assets/brand/icon.svg, so the launcher icon and the home screen match.
class OddballMark extends StatelessWidget {
  const OddballMark({super.key, this.size = 40});

  /// Radius of the queen.
  final double size;

  @override
  Widget build(BuildContext context) {
    final r = size;
    final small = r * 0.64;
    final gap = r * 1.84;
    final lift = r * 0.4;
    final width = gap * 2 + small * 2;
    // The queen's top must sit inside the box: it is the highest point of the mark.
    final queenCy = r;
    final sideCy = queenCy + lift;
    final height = sideCy + small;
    final cx = width / 2;

    Widget dot(double x, double y, double radius, Color fill) => Positioned(
          left: x - radius,
          top: y - radius,
          child: Container(
            width: radius * 2,
            height: radius * 2,
            decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
          ),
        );

    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            dot(cx - gap, sideCy, small, AppColors.ivory),
            dot(cx + gap, sideCy, small, AppColors.ivory),
            dot(cx, queenCy, r, AppColors.stamp),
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
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const OddballMark(size: 20),
          const SizedBox(width: 12),
          ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                'oddball',
                style: Theme.of(context).textTheme.displayMedium?.copyWith(height: 1.15, letterSpacing: -1.2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
