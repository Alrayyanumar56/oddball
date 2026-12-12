import 'package:flutter/material.dart';

import '../app/theme.dart';

/// A player as a flat ink dot with their initial.
/// The colour comes from the name, so the same player keeps the same coin all night.
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({super.key, required this.name, this.size = 44});

  final String name;
  final double size;

  static const List<Color> _palette = AppColors.players;

  static Color colorFor(String name) => _palette[name.codeUnits.fold<int>(0, (a, b) => a + b) % _palette.length];

  /// Dark ink on every colour; the red-orange stamp is dark enough to need ivory.
  static Color inkFor(Color coin) => coin == AppColors.queen ? AppColors.ivory : AppColors.coinBlack;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase();
    final coin = colorFor(name);
    final ink = inkFor(coin);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: coin, shape: BoxShape.circle),
      child: Text(
        initial,
        style: TextStyle(fontFamily: AppTheme.font, color: ink, fontSize: size * 0.44, fontWeight: FontWeight.w800, height: 1),
      ),
    );
  }
}
