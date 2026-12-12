import 'package:flutter/material.dart';

import '../app/theme.dart';
import 'big_button.dart';
import 'player_avatar.dart';
import 'press_scale.dart';

/// "Pass to Sara": shown between players so nobody sees a secret meant for someone else.
class PassPhoneGate extends StatelessWidget {
  const PassPhoneGate({super.key, required this.name, required this.onReady, this.hint});

  final String name;
  final VoidCallback onReady;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Spacer(),
          PlayerAvatar(name: name, size: 96),
          const SizedBox(height: 24),
          Text('Pass the phone to', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.muted)),
          const SizedBox(height: 6),
          Text(name, textAlign: TextAlign.center, style: Theme.of(context).textTheme.displayMedium),
          if (hint != null) ...[
            const SizedBox(height: 12),
            Text(hint!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
          ],
          const Spacer(),
          BigButton(label: "I'm $name", icon: Icons.visibility_outlined, onPressed: onReady),
        ],
      ),
    );
  }
}

/// Press and hold to see a secret; let go to hide it. Haptic tick both ways.
class HoldToReveal extends StatefulWidget {
  const HoldToReveal({super.key, required this.secret, this.onFirstReveal, this.caption = 'Press and hold to see your secret'});

  final Widget secret;
  final VoidCallback? onFirstReveal;
  final String caption;

  @override
  State<HoldToReveal> createState() => _HoldToRevealState();
}

class _HoldToRevealState extends State<HoldToReveal> {
  bool _showing = false;
  bool _revealedOnce = false;

  void _show(bool value) {
    if (value == _showing) return;
    setState(() => _showing = value);
    tapHaptic();
    if (value && !_revealedOnce) {
      _revealedOnce = true;
      widget.onFirstReveal?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final duration = Motion.of(context, Motion.reveal);
    // Raw pointer events, not taps: a tap recognizer cancels after ~0.5 s of holding,
    // which would hide the secret while the finger is still down.
    return Listener(
      onPointerDown: (_) => _show(true),
      onPointerUp: (_) => _show(false),
      onPointerCancel: (_) => _show(false),
      child: AnimatedContainer(
        duration: duration,
        curve: Motion.easeOut,
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 240),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          // The secret sits in a dark well; the highlighter ring lights up while it shows.
          color: AppColors.pocket,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: _showing ? AppColors.primary : AppColors.outline, width: _showing ? 3 : 2),
        ),
        child: AnimatedSwitcher(
          duration: duration,
          layoutBuilder: (current, previous) => current ?? const SizedBox.shrink(),
          switchInCurve: Motion.easeOut,
          switchOutCurve: Motion.easeOut,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(animation), child: child),
          ),
          child: _showing
              ? KeyedSubtree(key: const ValueKey('secret'), child: Center(child: widget.secret))
              : Column(
                  key: const ValueKey('hidden'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.touch_app_outlined, size: 48, color: AppColors.muted),
                    const SizedBox(height: 12),
                    Text(widget.caption, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
        ),
      ),
    );
  }
}
