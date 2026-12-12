import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../services/sound_service.dart';

import '../app/theme.dart';
import '../controllers/settings_controller.dart';

/// Makes anything pressable feel physical: scales to 0.97 while pressed (140 ms
/// ease-out) and gives a light haptic tick. Interruptible, because AnimatedScale
/// retargets from wherever it is.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, this.onTap, this.onLongPress, this.semanticsLabel});

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? semanticsLabel;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool down) {
    if (widget.onTap == null && widget.onLongPress == null) return;
    setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticsLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onTap == null
            ? null
            : () {
                tapHaptic();
                widget.onTap!();
              },
        onLongPress: widget.onLongPress,
        child: AnimatedScale(
          scale: _down ? 0.97 : 1,
          duration: Motion.of(context, Motion.press),
          curve: Motion.easeOut,
          child: AnimatedOpacity(
            opacity: enabled ? 1 : 0.45,
            duration: Motion.of(context, Motion.quick),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Light haptic tick, unless the player turned haptics off.
void tapHaptic() {
  playSfx(Sfx.tap);
  if (Get.isRegistered<SettingsController>() && !Get.find<SettingsController>().haptics.value) return;
  HapticFeedback.lightImpact();
}

/// Stronger haptic for reveals and results.
void revealHaptic() {
  playSfx(Sfx.reveal);
  if (Get.isRegistered<SettingsController>() && !Get.find<SettingsController>().haptics.value) return;
  HapticFeedback.mediumImpact();
}
