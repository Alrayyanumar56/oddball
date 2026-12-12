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
    // Solid buttons get a darker lower edge, like a printed block's shadow side: flat colour, no shadow.
    final (background, foreground, border, lip) = switch (style) {
      BigButtonStyle.primary => (AppColors.primary, AppColors.onPrimary, Colors.transparent, const Color(0xFFB89A1E)),
      BigButtonStyle.secondary => (AppColors.surfaceHigh, AppColors.text, Colors.transparent, AppColors.pocket),
      BigButtonStyle.ghost => (Colors.transparent, AppColors.text, AppColors.outline, Colors.transparent),
      BigButtonStyle.danger => (AppColors.danger, AppColors.ivory, Colors.transparent, const Color(0xFFA82C0C)),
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
    final radius = BorderRadius.circular(compact ? 14 : 18);
    final lipHeight = style == BigButtonStyle.ghost ? 0.0 : (compact ? 3.0 : 4.0);
    return PressScale(
      onTap: onPressed,
      semanticsLabel: label,
      child: DecoratedBox(
        decoration: BoxDecoration(color: lip, borderRadius: radius),
        child: Container(
          margin: EdgeInsets.only(bottom: lipHeight),
          constraints: BoxConstraints(minHeight: (compact ? 48 : 60) - lipHeight),
          padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 22, vertical: compact ? 10 : 15),
          decoration: BoxDecoration(
            color: background,
            borderRadius: radius,
            border: style == BigButtonStyle.ghost ? Border.all(color: border, width: 1.5) : null,
          ),
          child: content,
        ),
      ),
    );
  }
}
