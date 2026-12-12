import 'package:flutter/material.dart';

import '../app/theme.dart';
import 'press_scale.dart';

enum BigButtonStyle { primary, secondary, ghost, danger }

/// The app's main button: large, rounded, readable from across a table.
class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.style = BigButtonStyle.primary,
    this.expand = true,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final BigButtonStyle style;
  final bool expand;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (background, foreground, border) = switch (style) {
      BigButtonStyle.primary => (AppColors.primary, AppColors.onPrimary, Colors.transparent),
      BigButtonStyle.secondary => (AppColors.surfaceHigh, AppColors.text, Colors.transparent),
      BigButtonStyle.ghost => (Colors.transparent, AppColors.text, AppColors.outline),
      BigButtonStyle.danger => (AppColors.danger, Colors.white, Colors.transparent),
    };
    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[Icon(icon, color: foreground, size: compact ? 20 : 24), const SizedBox(width: 10)],
        Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(color: foreground, fontSize: compact ? 16 : 19, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
    return PressScale(
      onTap: onPressed,
      semanticsLabel: label,
      child: Container(
        constraints: BoxConstraints(minHeight: compact ? 48 : 60),
        padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 22, vertical: compact ? 10 : 16),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(compact ? 16 : 20),
          border: Border.all(color: border, width: 1.5),
        ),
        child: content,
      ),
    );
  }
}
