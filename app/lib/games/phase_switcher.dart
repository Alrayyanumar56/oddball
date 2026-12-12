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
      // Every phase fills the whole game area. The default layout is a loose Stack,
      // which let phases shrink to their content and sit in the top-left corner.
      layoutBuilder: (current, previous) => Stack(
        fit: StackFit.expand,
        children: [...previous, if (current != null) current],
      ),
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
