import 'package:flutter/material.dart';

import '../app/theme.dart';

/// A rounded navy outline of even width with its child clipped to the inside
/// edge, so artwork never pokes over the corners or shows the page behind them.
class InkFrame extends StatelessWidget {
  const InkFrame({super.key, required this.child, this.radius = 24, this.topRadius, this.width = 3});

  final Widget child;
  final double radius;

  /// Corner radius for the top two corners; defaults to [radius].
  final double? topRadius;
  final double width;

  @override
  Widget build(BuildContext context) {
    final top = topRadius ?? radius;
    BorderRadius r(double inset) => BorderRadius.only(
          topLeft: Radius.circular((top - inset).clamp(0, 999)),
          topRight: Radius.circular((top - inset).clamp(0, 999)),
          bottomLeft: Radius.circular((radius - inset).clamp(0, 999)),
          bottomRight: Radius.circular((radius - inset).clamp(0, 999)),
        );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: r(0),
        boxShadow: [BoxShadow(color: AppColors.ink.withValues(alpha: 0.12), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: Padding(
        padding: EdgeInsets.all(width),
        child: ClipRRect(borderRadius: r(width), child: child),
      ),
    );
  }
}
