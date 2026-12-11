import 'package:flutter/material.dart';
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
    final controller = TextEditingController(
      text: audioRepeatCount(session.store).toString(),
    );
    var selectedMode = audioRepeatMode(session.store);
    String? validation;
    final selection = await showDialog<(int, RepeatMode)>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, updateDialog) => AlertDialog(
          scrollable: true,
          title: Text(
            dialogContext.t('Pengulangan ayat kustom', 'Custom verse repetition'),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                dialogContext.t(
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
                  if (validation != null) {
                    updateDialog(() => validation = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: dialogContext.t('Ulangi berapa kali?', 'Repeat how many times?'),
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
                        updateDialog(() => validation = null);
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
                  labelText: dialogContext.t('Cara mengulang', 'Repeat mode'),
                  border: const OutlineInputBorder(),
                ),
                items: [
                  DropdownMenuItem(
                    value: RepeatMode.verse,
                    child: Text(dialogContext.t(
                      'Setiap ayat dulu',
                      'Repeat each verse first',
                    )),
                  ),
                  DropdownMenuItem(
                    value: RepeatMode.range,
                    child: Text(dialogContext.t(
                      'Seluruh rentang ayat',
                      'Repeat the whole verse range',
                    )),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) updateDialog(() => selectedMode = value);
                },
              ),
              const SizedBox(height: 8),
              Text(
                selectedMode == RepeatMode.verse
                    ? dialogContext.t(
                        'Contoh 3×: ayat 1, 1, 1, lalu ayat 2, 2, 2.',
                        'Example 3×: verse 1, 1, 1, then verse 2, 2, 2.',
                      )
                    : dialogContext.t(
                        'Contoh 3×: ayat 1–5 diputar tiga putaran.',
                        'Example 3×: verses 1–5 play for three rounds.',
                      ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(dialogContext.t('Batal', 'Cancel')),
            ),
            FilledButton(
              key: const Key('save-repeat-settings'),
              onPressed: () {
                final count = int.tryParse(controller.text.trim());
                if (count == null ||
                    count < 1 ||
                    count > PlayerController.maxRepeatCount) {
                  updateDialog(() => validation = dialogContext.t(
                    'Masukkan angka 1 sampai 20.',
                    'Enter a number from 1 to 20.',
                  ));
                  return;
                }
                Navigator.pop(dialogContext, (count, selectedMode));
              },
              child: Text(dialogContext.t('Simpan', 'Save')),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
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
        '${context.t('Ulangi', 'Repeat')} $count× · ' +
            (mode == RepeatMode.verse
                ? context.t('tiap ayat', 'per verse')
                : context.t('rentang', 'range')),
      ),
    );
  }
}
