import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/session.dart';
import '../../core/theme/app_typography.dart';
import '../../l10n/app_strings.dart';
import '../../services/listen_repeat/controller.dart';
import '../../services/listen_repeat/recorder.dart';
import '../../services/listen_repeat/recorder_device.dart';
import '../../services/player_controller.dart';
import '../../services/quran_repository.dart';
import '../../widgets/common.dart';

class ListenRepeatPage extends StatefulWidget {
  const ListenRepeatPage({
    super.key,
    required this.verses,
    this.recorder,
    this.player,
  });

  final List<Verse> verses;
  final ListenRepeatRecorder? recorder;
  final PlayerController? player;

  @override
  State<ListenRepeatPage> createState() => _ListenRepeatPageState();
}

class _ListenRepeatPageState extends State<ListenRepeatPage>
    with WidgetsBindingObserver {
  ListenRepeatController? _session;
  bool _leaving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_session != null || widget.verses.isEmpty) return;
    final app = Session.of(context);
    _session = ListenRepeatController(
      player: widget.player ?? app.player,
      recorder: widget.recorder ?? createListenRepeatRecorder(),
      verses: widget.verses,
      voice: app.store.get('qari', '05'),
    );
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if ((state == AppLifecycleState.paused ||
            state == AppLifecycleState.hidden) &&
        _session != null) {
      unawaited(_session!.discardOnBackground());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _session?.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    if (_leaving) return;
    final session = _session;
    try {
      if (session != null) await session.close();
    } catch (_) {
      // The recorder also attempts cleanup during dispose.
    }
    if (!mounted) return;
    setState(() => _leaving = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  String _errorText(BuildContext c, String error) => switch (error) {
    'permissionDenied' => c.t(
      'Izin mikrofon ditolak. Aktifkan izin di pengaturan Android.',
      'Microphone permission denied. Enable it in Android settings.',
    ),
    'unsupported' => c.t(
      'Perekaman belum didukung di perangkat ini.',
      'Recording is not supported on this device.',
    ),
    'audioFailed' => c.t(
      'Contoh qari tidak tersedia. Periksa internet atau unduh murottal terlebih dahulu; latihan rekam tetap bisa dilanjutkan.',
      'Reciter audio is unavailable. Check your connection or download it first; you can still record.',
    ),
    'recordingFailed' => c.t(
      'Perekaman gagal. Periksa izin mikrofon lalu coba lagi.',
      'Recording failed. Check microphone permission and retry.',
    ),
    'playbackFailed' => c.t(
      'Rekaman tidak dapat diputar. Coba rekam ulang.',
      'Recording could not be played. Try recording again.',
    ),
    _ => c.t(
      'Proses gagal. Coba ulangi latihan.',
      'Something went wrong. Please retry.',
    ),
  };

  @override
  Widget build(BuildContext context) {
    final controller = _session;
    return PopScope(
      canPop: _leaving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_leave());
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.t('Dengar & Tirukan', 'Listen & Repeat')),
        ),
        body: controller == null
            ? Center(child: Text(context.t('Tidak ada ayat', 'No verses')))
            : ListenableBuilder(
                listenable: controller,
                builder: (c, _) {
                  final verse = controller.verse;
                  final stage = controller.phase;
                  final canRecord = stage == ListenRepeatPhase.yourTurn ||
                      stage == ListenRepeatPhase.recorded;
                  final isRecording = stage == ListenRepeatPhase.recording;
                  final canReplay = stage == ListenRepeatPhase.recorded;
                  final lock = controller.busy || _leaving;
                  return padded([
                    Text(
                      c.t(
                        'Dengarkan qari, lalu baca sendiri. Satu ayat setiap giliran.',
                        'Listen to the reciter, then recite yourself. One verse at a time.',
                      ),
                      style: Theme.of(c).textTheme.titleMedium,
                    ),
                    Text(
                      c.t(
                        'Rekaman hanya sementara di perangkat, dihapus saat lanjut, ulang, keluar atau aplikasi di latar belakang. Tidak ada penilaian AI maupun perubahan status hafalan.',
                        'Recordings stay temporarily on your device and are deleted on next, retry, exit, or background. No AI assessment or memorization status change.',
                      ),
                    ),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(
                      value: (controller.index + 1) / controller.verses.length,
                    ),
                    Text(
                      '${controller.index + 1} / ${controller.verses.length} • ${c.t('Ayat', 'Verse')} ${verse.number}',
                      key: const Key('listen-repeat-counter'),
                    ),
                    DropdownButtonFormField<String>(
                      key: ValueKey('listen-repeat-voice-${controller.voice}'),
                      initialValue: controller.voice,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: c.t('Pilih qari', 'Choose reciter'),
                      ),
                      items: [
                        for (final item in qaris.entries)
                          DropdownMenuItem(
                            value: item.key,
                            child: Text(
                              item.value,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (lock || isRecording || canReplay)
                          ? null
                          : (voice) {
                              if (voice == null) return;
                              final store = Session.of(c).store;
                              unawaited(() async {
                                await store.set('qari', voice);
                                await controller.chooseVoice(voice);
                              }());
                            },
                    ),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              '${c.t('Ayat', 'Verse')} ${verse.number}',
                              style: Theme.of(c).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 12),
                            SelectableText(
                              verse.arabic,
                              textDirection: TextDirection.rtl,
                              textAlign: TextAlign.right,
                              style: AppTypography.arabic.copyWith(
                                color: Theme.of(c).colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(verse.translation),
                          ],
                        ),
                      ),
                    ),
                    Text(
                      switch (stage) {
                        ListenRepeatPhase.ready => c.t(
                          'Langkah 1 • Dengarkan qari',
                          'Step 1 • Listen to the reciter',
                        ),
                        ListenRepeatPhase.loading => c.t(
                          'Menyiapkan audio…',
                          'Loading audio…',
                        ),
                        ListenRepeatPhase.listening => c.t(
                          'Sedang mendengarkan qari…',
                          'Listening to the reciter…',
                        ),
                        ListenRepeatPhase.yourTurn => c.t(
                          'Langkah 2 • Giliran kamu membaca',
                          'Step 2 • Your turn to recite',
                        ),
                        ListenRepeatPhase.recording => c.t(
                          'Sedang merekam • ${controller.seconds} / 30 detik',
                          'Recording • ${controller.seconds} / 30 seconds',
                        ),
                        ListenRepeatPhase.recorded => c.t(
                          'Langkah 3 • Dengarkan rekamanmu atau lanjut',
                          'Step 3 • Review your recording or continue',
                        ),
                      },
                      key: const Key('listen-repeat-stage'),
                      style: Theme.of(c).textTheme.titleMedium,
                    ),
                    if (controller.error != null)
                      Text(
                        _errorText(c, controller.error!),
                        style: TextStyle(color: Theme.of(c).colorScheme.error),
                      ),
                    if (stage == ListenRepeatPhase.loading)
                      const LinearProgressIndicator(),
                    FilledButton.icon(
                      key: const Key('listen-repeat-listen'),
                      onPressed: lock || isRecording
                          ? null
                          : controller.listen,
                      icon: const Icon(Icons.headphones_rounded),
                      label: Text(
                        c.t('Dengarkan qari', 'Listen to reciter'),
                      ),
                    ),
                    if (stage == ListenRepeatPhase.listening)
                      OutlinedButton.icon(
                        key: const Key('listen-repeat-my-turn'),
                        onPressed: lock ? null : controller.yourTurn,
                        icon: const Icon(Icons.pan_tool_alt_outlined),
                        label: Text(c.t('Giliran saya', 'My turn')),
                      ),
                    if (canRecord)
                      FilledButton.tonalIcon(
                        key: const Key('listen-repeat-record'),
                        onPressed: lock || !controller.recorder.supported
                            ? null
                            : controller.startRecording,
                        icon: const Icon(Icons.mic_rounded),
                        label: Text(c.t('Mulai rekam', 'Start recording')),
                      ),
                    if (isRecording)
                      FilledButton.icon(
                        key: const Key('listen-repeat-stop'),
                        onPressed: lock ? null : controller.stopRecording,
                        icon: const Icon(Icons.stop_rounded),
                        label: Text(c.t('Hentikan rekaman', 'Stop recording')),
                      ),
                    if (canReplay) ...[
                      OutlinedButton.icon(
                        key: const Key('listen-repeat-replay'),
                        onPressed: lock ? null : controller.playRecording,
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(c.t('Dengarkan rekaman', 'Play recording')),
                      ),
                      TextButton(
                        key: const Key('listen-repeat-retry'),
                        onPressed: lock ? null : controller.startRecording,
                        child: Text(c.t('Rekam ulang', 'Record again')),
                      ),
                    ],
                    if (controller.hasNext &&
                        !isRecording &&
                        stage != ListenRepeatPhase.loading)
                      FilledButton.icon(
                        key: const Key('listen-repeat-next'),
                        onPressed: lock ? null : controller.next,
                        icon: const Icon(Icons.skip_next_rounded),
                        label: Text(c.t('Ayat berikutnya', 'Next verse')),
                      ),
                    if (!controller.hasNext &&
                        (canReplay || stage == ListenRepeatPhase.yourTurn))
                      OutlinedButton.icon(
                        key: const Key('listen-repeat-finish'),
                        onPressed: lock ? null : _leave,
                        icon: const Icon(Icons.check_circle_outline),
                        label: Text(c.t('Selesai latihan', 'Finish practice')),
                      ),
                  ]);
                },
              ),
      ),
    );
  }
}
