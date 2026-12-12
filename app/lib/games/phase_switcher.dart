import 'package:flutter/material.dart';

import '../app/theme.dart';

/// Cross-fades between the phases of a round (pass, reveal, ask, guess...),
/// with a small upward slide so each new step reads as "next".
class PhaseSwitcher extends StatelessWidget {
  const PhaseSwitcher({super.key, required this.phaseKey, required this.child});

  final Object phaseKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: Motion.of(context, Motion.reveal),
      switchInCurve: Motion.easeOut,
      switchOutCurve: Motion.easeOut,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.03), end: Offset.zero).animate(animation),
          child: child,
        ),
      ),
      child: KeyedSubtree(key: ValueKey(phaseKey), child: child),
    );
  }
}
