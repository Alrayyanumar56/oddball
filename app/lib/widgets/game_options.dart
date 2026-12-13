import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/settings_controller.dart';
import '../games/game_catalog.dart';
import '../logic/undercover.dart';
import 'press_scale.dart';

/// Games with a difficulty setting, and what it changes (shown under the slider).
const Map<String, String> _difficultyMeaning = {
  GameCatalog.stopTimer: 'How long the clock stays visible',
  GameCatalog.wordChain: 'How much time each turn gets',
  GameCatalog.wordChainDuel: 'How much time each turn gets',
  GameCatalog.mathRush: 'How hard the sums start',
  GameCatalog.mathDuel: 'How hard the sums start',
};

/// Whether [gameKey] has anything to set on its Up next screen.
bool hasGameOptions(String gameKey) => gameKey == GameCatalog.oddOneOut || _difficultyMeaning.containsKey(gameKey);

/// The per-game setup card: role counts for Odd One Out, a difficulty slider for
/// the reflex games. Saved in settings, so the group's choice sticks.
class GameOptionsCard extends StatelessWidget {
  const GameOptionsCard({super.key, required this.gameKey, required this.playerCount});

  final String gameKey;
  final int playerCount;

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<SettingsController>();
    final style = GameStyle.of(gameKey);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.outline, width: 1.5),
      ),
      child: Obx(() {
        if (gameKey == GameCatalog.oddOneOut) {
          final auto = Undercover.roleCounts(playerCount);
          final picked = Undercover.roleCounts(
            playerCount,
            undercovers: settings.undercovers.value < 0 ? null : settings.undercovers.value,
            whites: settings.mrWhites.value < 0 ? null : settings.mrWhites.value,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Stepper(
                label: 'Undercovers',
                value: picked.undercover,
                color: style.color,
                ink: style.ink,
                onChanged: (v) => settings.setUndercovers(v),
              ),
              const SizedBox(height: 10),
              _Stepper(
                label: 'Mr. White',
                value: picked.mrWhite,
                max: 2,
                color: style.color,
                ink: style.ink,
                onChanged: (v) => settings.setMrWhites(v),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'With $playerCount players, at most ${(playerCount - 1) ~/ 2 < 1 ? 1 : (playerCount - 1) ~/ 2} can be odd ones out.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 13),
                    ),
                  ),
                  if (settings.undercovers.value >= 0 || settings.mrWhites.value >= 0)
                    TextButton(
                      onPressed: () {
                        settings.setUndercovers(-1);
                        settings.setMrWhites(-1);
                      },
                      child: Text('Auto (${auto.undercover}+${auto.mrWhite})'),
                    ),
                ],
              ),
            ],
          );
        }
        final level = settings.difficultyOf(gameKey);
        return _DifficultySlider(
          level: level,
          meaning: _difficultyMeaning[gameKey]!,
          onChanged: (v) => settings.setDifficulty(gameKey, v),
        );
      }),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.label, required this.value, required this.onChanged, required this.color, required this.ink, this.max = 3});

  final String label;
  final int value;
  final int max;
  final Color color;
  final Color ink;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget box(String s, {VoidCallback? onTap, bool filled = false}) => PressScale(
          onTap: onTap,
          semanticsLabel: s == '−' ? 'Fewer $label' : s == '+' ? 'More $label' : '$value $label',
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: filled ? color : AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(s,
                style: TextStyle(
                  fontFamily: AppTheme.font,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: filled ? ink : (onTap == null ? AppColors.muted : AppColors.text),
                )),
          ),
        );
    return Row(
      children: [
        Expanded(child: Text(label, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800))),
        box('−', onTap: value > 0 ? () => onChanged(value - 1) : null),
        const SizedBox(width: 8),
        box('$value', filled: true),
        const SizedBox(width: 8),
        box('+', onTap: value < max ? () => onChanged(value + 1) : null),
      ],
    );
  }
}

/// Four-step difficulty with a face whose mood follows the level.
class _DifficultySlider extends StatelessWidget {
  const _DifficultySlider({required this.level, required this.meaning, required this.onChanged});

  final int level;
  final String meaning;
  final ValueChanged<int> onChanged;

  static const _colors = [Color(0xFF2BB673), Color(0xFFFFB020), Color(0xFFFF6B3D), Color(0xFF6A4CE0)];
  static const _faces = [
    Icons.sentiment_very_satisfied_rounded,
    Icons.sentiment_satisfied_rounded,
    Icons.sentiment_dissatisfied_rounded,
    Icons.sentiment_very_dissatisfied_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final color = _colors[level - 1];
    return Column(
      children: [
        Row(
          children: [
            AnimatedContainer(
              duration: Motion.of(context, Motion.quick),
              curve: Motion.easeOut,
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: AppColors.ink, width: 2.5)),
              child: Icon(_faces[level - 1], color: AppColors.ink, size: 38),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(SettingsController.difficultyNames[level - 1].toUpperCase(),
                      style: TextStyle(fontFamily: AppTheme.font, fontSize: 24, fontWeight: FontWeight.w800, color: Color.lerp(color, AppColors.ink, 0.25))),
                  Text(meaning, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 12,
            activeTrackColor: color,
            inactiveTrackColor: AppColors.surfaceHigh,
            thumbColor: Colors.white,
            overlayColor: color.withValues(alpha: 0.15),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 14, elevation: 2),
            showValueIndicator: ShowValueIndicator.never,
            tickMarkShape: SliderTickMarkShape.noTickMark,
          ),
          child: Slider(
            value: level.toDouble(),
            min: 1,
            max: 4,
            divisions: 3,
            semanticFormatterCallback: (v) => SettingsController.difficultyNames[v.round() - 1],
            onChanged: (v) => onChanged(v.round()),
          ),
        ),
      ],
    );
  }
}
