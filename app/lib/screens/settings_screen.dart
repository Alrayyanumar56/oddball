import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/settings_controller.dart';
import '../services/content_repository.dart';
import '../services/sound_service.dart';
import '../widgets/option_chips.dart';

/// Region, language, family and rounds settings. Content syncs on its own in the background.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SettingsController _settings = Get.find<SettingsController>();
  /// Switches click softly up when turned on and down when turned off.
  void _toggle(bool value, void Function(bool) set) {
    set(value);
    playSfx(value ? Sfx.toggleOn : Sfx.toggleOff);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final regions = Get.find<ContentRepository>().regions.values.toList()..sort((a, b) => a.name.compareTo(b.name));
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Obx(
        () => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Text('Region', style: text.titleLarge),
            const SizedBox(height: 4),
            Text('Sets the currency, number style (lakh or million) and kg or lb.', style: text.bodyMedium),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _settings.regionCode.value,
              dropdownColor: AppColors.surfaceHigh,
              items: [
                for (final r in regions) DropdownMenuItem(value: r.code, child: Text('${r.name}  (${r.currencySymbol})')),
              ],
              onChanged: (code) {
                if (code != null) _settings.setRegion(code);
              },
            ),
            const SizedBox(height: 20),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Roman Urdu content'),
              subtitle: const Text('Adds Roman Urdu phrases and words alongside English'),
              value: _settings.romanUrdu.value,
              onChanged: (v) => _toggle(v, _settings.setRomanUrdu),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Family friendly'),
              subtitle: const Text('Keeps things milder and hides cards not meant for kids'),
              value: _settings.familyMode.value,
              onChanged: (v) => _toggle(v, _settings.setFamilyMode),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Dark mode'),
              subtitle: const Text('Navy pages for late nights'),
              value: _settings.darkMode.value,
              onChanged: (v) => _toggle(v, _settings.setDarkMode),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Music'),
              subtitle: const Text('Calm music on the menus, lighter music in games'),
              value: _settings.music.value,
              onChanged: (v) => _toggle(v, _settings.setMusic),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Sound effects'),
              subtitle: const Text('Taps, card flips, right and wrong answers'),
              value: _settings.sounds.value,
              onChanged: (v) => _toggle(v, _settings.setSounds),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Vibration'),
              value: _settings.haptics.value,
              onChanged: (v) => _toggle(v, _settings.setHaptics),
            ),
            const SizedBox(height: 16),
            OptionChips<int>(
              label: 'Rounds per game',
              options: {for (final n in SettingsController.roundChoices) n: n == 0 ? 'Everyone once' : '$n'},
              value: _settings.roundsPerGame.value,
              onChanged: _settings.setRoundsPerGame,
            ),
          ],
        ),
      ),
    );
  }
}
