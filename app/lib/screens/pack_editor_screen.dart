import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/packs_controller.dart';
import '../logic/validators.dart';
import '../models/custom_pack.dart';
import '../widgets/big_button.dart';

/// Create or edit a word pack: a name and one word per line. Validated with the
/// same rules the API uses, so a saved pack always syncs.
class PackEditorScreen extends StatefulWidget {
  const PackEditorScreen({super.key, this.pack});

  final CustomPack? pack;

  @override
  State<PackEditorScreen> createState() => _PackEditorScreenState();
}

class _PackEditorScreenState extends State<PackEditorScreen> {
  late final TextEditingController _name = TextEditingController(text: widget.pack?.name ?? '');
  late final TextEditingController _words = TextEditingController(text: widget.pack?.items.join('\n') ?? '');
  String? _nameError;
  List<String> _wordErrors = [];
  bool _saving = false;

  bool get _editing => widget.pack != null;

  List<String> get _lines => _words.text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();

  @override
  void dispose() {
    _name.dispose();
    _words.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final nameError = Validators.packName(_name.text);
    final wordErrors = Validators.packWords(_lines);
    setState(() {
      _nameError = nameError;
      _wordErrors = wordErrors;
    });
    if (nameError != null || wordErrors.isNotEmpty) return;
    setState(() => _saving = true);
    final controller = Get.find<PacksController>();
    if (_editing) {
      await controller.edit(widget.pack!, _name.text, _lines);
    } else {
      await controller.create(_name.text, _lines);
    }
    Get.back();
    Get.snackbar(_editing ? 'Pack updated' : 'Pack created', 'It is ready to play in Guess It.',
        snackPosition: SnackPosition.BOTTOM);
  }

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Delete "${widget.pack!.name}"?'),
        content: const Text('Friends who imported it keep their copy.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirm != true) return;
    await Get.find<PacksController>().delete(widget.pack!);
    Get.back();
    Get.snackbar('Pack deleted', widget.pack!.name, snackPosition: SnackPosition.BOTTOM);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Edit pack' : 'New pack'),
        actions: [
          if (_editing) IconButton(tooltip: 'Delete pack', onPressed: _delete, icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  TextField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    maxLength: Validators.maxPackNameLength,
                    decoration: InputDecoration(hintText: 'Pack name, e.g. Uni life', errorText: _nameError),
                  ),
                  const SizedBox(height: 8),
                  Text('Words, one per line (${_lines.length})', style: text.titleMedium),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _words,
                    minLines: 8,
                    maxLines: 16,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(hintText: 'Canteen\nViva\nAttendance shortage\n...'),
                  ),
                  for (final e in _wordErrors)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(e, style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600)),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: BigButton(label: _saving ? 'Saving...' : 'Save pack', icon: Icons.save_outlined, onPressed: _saving ? null : _save),
            ),
          ],
        ),
      ),
    );
  }
}
