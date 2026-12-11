import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter/services.dart';

import '../app/session.dart';
import '../l10n/app_strings.dart';
import '../services/app_store.dart';
import '../services/player_controller.dart';

/// Keep legacy installations on their original one-round range setting.
int audioRepeatCount(AppStore store) {
  final value = store.get<int>('audioRepeatCount', 1);
  return value >= 1 && value <= PlayerController.maxRepeatCount ? value : 1;
}

RepeatMode audioRepeatMode(AppStore store) =>
    store.get<String>('audioRepeatMode', 'range') == 'verse'
        ? RepeatMode.verse
        : RepeatMode.range;

/// Reusable audio repeat editor for Surah, 30 Juz, Hafalan, and player.
class AudioRepeatButton extends StatelessWidget {
  const AudioRepeatButton({
    super.key,
    this.compact = false,
    this.updateCurrentPlayback = false,
  });

  final bool compact;
  final bool updateCurrentPlayback;

  Future<void> _edit(BuildContext context) async {
    final session = Session.of(context);
    final selection = await showDialog<(int, RepeatMode)>(
      context: context,
      builder: (_) => _RepeatSettingsDialog(
        initialCount: audioRepeatCount(session.store),
        initialMode: audioRepeatMode(session.store),
      ),
    );
    if (!context.mounted || selection == null) return;
    try {
      await session.store.update((next) {
        next['audioRepeatCount'] = selection.$1;
        next['audioRepeatMode'] = selection.$2.name;
      });
      if (updateCurrentPlayback && session.player.current != null) {
        await session.player.changeRepeats(selection.$1, mode: selection.$2);
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.t(
            'Gagal menyimpan pengulangan.',
            'Could not save repeat settings.',
          ))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = Session.of(context);
    final count = audioRepeatCount(session.store);
    final mode = audioRepeatMode(session.store);
    final tooltip = context.t(
      'Atur pengulangan ayat',
      'Configure verse repetition',
    );
    if (compact) {
      return IconButton(
        key: const Key('repeat-settings-button'),
        tooltip: tooltip,
        onPressed: () => _edit(context),
        icon: const Icon(Icons.repeat_rounded),
      );
    }
    return OutlinedButton.icon(
      key: const Key('repeat-settings-button'),
      onPressed: () => _edit(context),
      icon: const Icon(Icons.repeat_rounded, size: 18),
      label: Text(
        '${context.t('Ulangi', 'Repeat')} $count× · ${mode == RepeatMode.verse ? context.t('tiap ayat', 'per verse') : context.t('rentang', 'range')}',
      ),
    );
  }
}

/// Owns the TextEditingController until the closing dialog animation has
/// completed; disposing it immediately after Navigator.pop breaks widgets.
class _RepeatSettingsDialog extends StatefulWidget {
  const _RepeatSettingsDialog({
    required this.initialCount,
    required this.initialMode,
  });

  final int initialCount;
  final RepeatMode initialMode;

  @override
  State<_RepeatSettingsDialog> createState() => _RepeatSettingsDialogState();
}

class _RepeatSettingsDialogState extends State<_RepeatSettingsDialog> {
  late final TextEditingController controller;
  late RepeatMode selectedMode;
  String? validation;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController(text: widget.initialCount.toString());
    selectedMode = widget.initialMode;
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _save() {
    final count = int.tryParse(controller.text.trim());
    if (count == null || count < 1 || count > PlayerController.maxRepeatCount) {
      setState(() => validation = context.t(
        'Masukkan angka 1 sampai 20.',
        'Enter a number from 1 to 20.',
      ));
      return;
    }
    Navigator.of(context).pop((count, selectedMode));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(
      context.t('Pengulangan ayat kustom', 'Custom verse repetition'),
    ),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.t(
            'Jumlah pengulangan (1–20). Batas ini menjaga antrean audio tetap terkendali.',
            'Number of repetitions (1–20). This limit keeps the audio queue manageable.',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('repeat-count-input'),
          controller: controller,
          autofocus: false,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          maxLength: 2,
          onChanged: (_) {
            if (validation != null) setState(() => validation = null);
          },
          decoration: InputDecoration(
            labelText: context.t('Ulangi berapa kali?', 'Repeat how many times?'),
            suffixText: '×',
            errorText: validation,
            border: const OutlineInputBorder(),
          ),
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final preset in [1, 3, 5, 10])
              ActionChip(
                label: Text('$preset×'),
                onPressed: () {
                  controller.text = '$preset';
                  setState(() => validation = null);
                },
              ),
          ],
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<RepeatMode>(
          key: const Key('repeat-mode-dropdown'),
          initialValue: selectedMode,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: context.t('Cara mengulang', 'Repeat mode'),
            border: const OutlineInputBorder(),
          ),
          items: [
            DropdownMenuItem(
              value: RepeatMode.verse,
              child: Text(context.t('Setiap ayat dulu', 'Repeat each verse first')),
            ),
            DropdownMenuItem(
              value: RepeatMode.range,
              child: Text(context.t('Seluruh rentang ayat', 'Repeat the whole verse range')),
            ),
          ],
          onChanged: (value) {
            if (value != null) setState(() => selectedMode = value);
          },
        ),
        const SizedBox(height: 8),
        Text(
          selectedMode == RepeatMode.verse
              ? context.t(
                  'Contoh 3×: ayat 1, 1, 1, lalu ayat 2, 2, 2.',
                  'Example 3×: verse 1, 1, 1, then verse 2, 2, 2.',
                )
              : context.t(
                  'Contoh 3×: ayat 1–5 diputar tiga putaran.',
                  'Example 3×: verses 1–5 play for three rounds.',
                ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.t('Batal', 'Cancel')),
      ),
      FilledButton(
        key: const Key('save-repeat-settings'),
        onPressed: _save,
        child: Text(context.t('Simpan', 'Save')),
      ),
    ],
  );
}
