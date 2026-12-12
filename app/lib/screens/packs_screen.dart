import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/packs_controller.dart';
import '../models/custom_pack.dart';
import '../widgets/big_button.dart';
import '../widgets/count_up_text.dart';
import '../widgets/press_scale.dart';
import 'pack_editor_screen.dart';

/// The group's own word packs. Packs marked "use in games" show up in Guess It.
class PacksScreen extends StatelessWidget {
  const PacksScreen({super.key});

  Future<void> _import(BuildContext context) async {
    // The dialog owns its text controller and disposes it itself, after its closing
    // animation. Disposing it here, right after showDialog returned, tore it down while
    // the dialog was still on screen and caused the red error screen.
    final code = await showDialog<String>(context: context, builder: (_) => const _ImportDialog());
    if (code == null) return;
    if (code.trim().length != 6) {
      Get.snackbar('Check the code', 'Share codes are six characters long.', snackPosition: SnackPosition.BOTTOM);
      return;
    }
    final error = await Get.find<PacksController>().importByCode(code);
    Get.snackbar(error == null ? 'Pack imported' : 'Could not import', error ?? 'It is ready to play in Guess It.',
        snackPosition: SnackPosition.BOTTOM);
  }

  @override
  Widget build(BuildContext context) {
    final packs = Get.find<PacksController>();
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Word packs'),
        actions: [
          IconButton(tooltip: 'Import with a code', onPressed: () => _import(context), icon: const Icon(Icons.download_rounded)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        onPressed: () => Get.to(() => const PackEditorScreen()),
        icon: const Icon(Icons.add),
        label: const Text('New pack', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Obx(() {
        if (packs.packs.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.style_outlined, size: 64, color: AppColors.muted),
                const SizedBox(height: 16),
                Text('No packs yet', style: text.headlineMedium),
                const SizedBox(height: 8),
                Text(
                  'Make a pack of inside jokes, uni words or family nicknames, and play it in Guess It.',
                  textAlign: TextAlign.center,
                  style: text.bodyLarge,
                ),
                const SizedBox(height: 20),
                BigButton(label: 'Import with a code', style: BigButtonStyle.ghost, expand: false, onPressed: () => _import(context)),
              ],
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
          itemCount: packs.packs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) => StaggerIn(index: i, child: _PackTile(pack: packs.packs[i])),
        );
      }),
    );
  }
}

class _PackTile extends StatelessWidget {
  const _PackTile({required this.pack});

  final CustomPack pack;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final controller = Get.find<PacksController>();
    return PressScale(
      semanticsLabel: 'Edit ${pack.name}',
      onTap: pack.isImported ? null : () => Get.to(() => PackEditorScreen(pack: pack)),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20)),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(pack.name, style: text.titleLarge),
                  const SizedBox(height: 2),
                  Text(
                    '${pack.items.length} words'
                    '${pack.isImported ? '  ·  imported' : ''}'
                    '${pack.needsSync && !pack.isImported ? '  ·  waiting to sync' : ''}',
                    style: text.bodyMedium,
                  ),
                  if (pack.shareCode != null)
                    GestureDetector(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: pack.shareCode!));
                        Get.snackbar('Code copied', 'Friends can import it with ${pack.shareCode}', snackPosition: SnackPosition.BOTTOM);
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text('Share code: ${pack.shareCode}',
                            style: const TextStyle(color: AppColors.teal, fontWeight: FontWeight.w800, letterSpacing: 1)),
                      ),
                    ),
                ],
              ),
            ),
            Column(
              children: [
                Switch(value: pack.useInGames, onChanged: (v) => controller.toggleUse(pack, v)),
                const Text('Play', style: TextStyle(color: AppColors.muted, fontSize: 12)),
              ],
            ),
            if (pack.isImported)
              IconButton(tooltip: 'Remove pack', onPressed: () => controller.delete(pack), icon: const Icon(Icons.delete_outline)),
          ],
        ),
      ),
    );
  }
}

class _ImportDialog extends StatefulWidget {
  const _ImportDialog();

  @override
  State<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<_ImportDialog> {
  final TextEditingController _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Import a friend's pack"),
      content: TextField(
        controller: _code,
        autofocus: true,
        textCapitalization: TextCapitalization.characters,
        maxLength: 6,
        decoration: const InputDecoration(hintText: 'Six-character code'),
        onSubmitted: (value) => Navigator.pop(context, value),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(context, _code.text), child: const Text('Import')),
      ],
    );
  }
}
