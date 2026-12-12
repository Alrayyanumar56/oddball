import 'package:flutter/material.dart';

import '../app/theme.dart';
import 'press_scale.dart';

/// A one-line choice shown on a game's start card: a short label and a row of
/// chips with one already picked. Groups can change it with one tap or ignore it,
/// so it never becomes a setup step.
class OptionChips<T> extends StatelessWidget {
  const OptionChips({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.titleMedium),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final entry in options.entries)
              PressScale(
                semanticsLabel: '${entry.value}${entry.key == value ? ', selected' : ''}',
                onTap: () => onChanged(entry.key),
                child: AnimatedContainer(
                  duration: Motion.of(context, Motion.quick),
                  curve: Motion.easeOut,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  decoration: BoxDecoration(
                    color: entry.key == value ? AppColors.primary : AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    entry.value,
                    style: TextStyle(
                      fontFamily: AppTheme.font,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: entry.key == value ? AppColors.onPrimary : AppColors.text,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
