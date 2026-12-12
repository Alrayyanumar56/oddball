import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/packs_controller.dart';
import '../controllers/settings_controller.dart';
import '../services/api_client.dart';
import '../services/content_repository.dart';
import '../services/sync_service.dart';
import '../widgets/big_button.dart';
import '../widgets/option_chips.dart';

/// Region, language and family settings, plus the server address and a manual sync.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SettingsController _settings = Get.find<SettingsController>();
  late final TextEditingController _url = TextEditingController(text: _settings.apiBaseUrl.value);
  String? _urlError;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _syncNow() async {
    final error = _settings.setApiBaseUrl(_url.text);
    setState(() => _urlError = error);
    if (error != null) return;
    Get.find<ApiClient>().baseUrl = _settings.apiBaseUrl.value;
    await Get.find<SyncService>().sync(region: _settings.regionCode.value);
    await Get.find<PacksController>().syncPending();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final regions = Get.find<ContentRepository>().regions.values.toList()..sort((a, b) => a.name.compareTo(b.name));
    final sync = Get.find<SyncService>();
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
              onChanged: _settings.setRomanUrdu,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Family friendly'),
              subtitle: const Text('Keeps things milder and hides cards not meant for kids'),
              value: _settings.familyMode.value,
              onChanged: _settings.setFamilyMode,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Vibration'),
              value: _settings.haptics.value,
              onChanged: _settings.setHaptics,
            ),
            const SizedBox(height: 16),
            OptionChips<int>(
              label: 'Rounds per game',
              options: {for (final n in SettingsController.roundChoices) n: n == 0 ? 'Everyone once' : '$n'},
              value: _settings.roundsPerGame.value,
              onChanged: _settings.setRoundsPerGame,
            ),
            const Divider(height: 40, color: AppColors.outline),
            Text('Content server', style: text.titleLarge),
            const SizedBox(height: 4),
            Text(sync.status.value, style: text.bodyMedium),
            const SizedBox(height: 12),
            TextField(
              controller: _url,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(hintText: 'https://your-api.onrender.com', errorText: _urlError),
            ),
            const SizedBox(height: 12),
            BigButton(
              label: sync.syncing.value ? 'Syncing...' : 'Save and sync now',
              icon: Icons.sync_rounded,
              style: BigButtonStyle.secondary,
              onPressed: sync.syncing.value ? null : _syncNow,
            ),
          ],
        ),
      ),
    );
  }
}
