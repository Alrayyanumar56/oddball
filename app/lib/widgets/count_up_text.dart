import 'package:flutter/material.dart';

import '../app/theme.dart';

/// Counts up to a value for the big reveal. Slows down at the end (ease-out),
/// which builds tension right before the real number lands.
class CountUpText extends StatelessWidget {
  const CountUpText({super.key, required this.value, required this.format, this.style});

  final double value;
  final String Function(double) format;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Motion.of(context, Motion.countUp),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) {
        // Squaring t keeps the number low for longer, then rushes to the real value.
        final shown = t >= 1 ? value : value * t * t;
        return Text(
          t >= 1 ? format(value) : format(shown),
          textAlign: TextAlign.center,
          style: style ?? Theme.of(context).textTheme.displayMedium?.copyWith(color: AppColors.primaryShade),
        );
      },
    );
  }
}

/// Fades and slides a list item in, a little after the one before it.
class StaggerIn extends StatelessWidget {
  const StaggerIn({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final delay = (index * 45).clamp(0, 400);
    final total = Motion.of(context, Duration(milliseconds: 240 + delay));
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Interval(total == Duration.zero ? 0.0 : delay / (240 + delay), 1.0, curve: Motion.easeOut),
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, (1 - t) * 10), child: child),
      ),
      child: child,
    );
  }
}
