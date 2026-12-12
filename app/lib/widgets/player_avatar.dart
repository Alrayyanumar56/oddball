import 'package:flutter/material.dart';

import '../app/theme.dart';

/// A coloured circle with a player's initial. The colour comes from the name,
/// so the same player keeps the same colour all night.
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({super.key, required this.name, this.size = 44});

  final String name;
  final double size;

  static const List<Color> _palette = AppColors.players;

  static Color colorFor(String name) => _palette[name.codeUnits.fold<int>(0, (a, b) => a + b) % _palette.length];

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: colorFor(name), shape: BoxShape.circle),
      child: Text(
        initial,
        style: TextStyle(color: AppColors.background, fontSize: size * 0.45, fontWeight: FontWeight.w800),
      ),
    );
  }
}
