import 'package:flutter/material.dart';

import '../../app/session.dart';
import '../../core/theme/app_typography.dart';
import '../../l10n/app_strings.dart';
import '../../services/memorization_coach.dart';
import '../../services/offline_recitation/device.dart';
import '../../services/offline_recitation/domain.dart';
import '../../services/practice_store.dart';
import '../../services/quran_repository.dart';
import '../../widgets/common.dart';
import '../offline_recitation/offline_recitation_page.dart';
import 'listen_repeat_page.dart';
import 'practice_page.dart';

/// A guided entry point for existing practice modes, not a tajwid grader.
class MemorizationCoachPage extends StatefulWidget {
  const MemorizationCoachPage({super.key, this.recitationDevice});
  final RecitationDevice? recitationDevice;

  @override
  State<MemorizationCoachPage> createState() =>
      _MemorizationCoachPageState();
}

class _MemorizationCoachPageState extends State<MemorizationCoachPage> {
  int? _surah;
  Future<List<Verse>>? _verses;
  String? _selectedRef;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_surah != null) return;
    final session = Session.of(context);
    final requested = session.store.get<int>('dailyPlanSurah', 1);
    _surah = requested >= 1 && requested <= session.quran.chapters.length
        ? requested
        : 1;
    _verses = session.quran.surah(_surah!);
  }

  String _reason(BuildContext c, CoachReason reason) => switch (reason) {
    CoachReason.dueReview =>
      c.t('Murajaah jatuh tempo', 'Review due today'),
    CoachReason.needsRepetition => c.t(
      'Perlu pengulangan (penilaian sendiri)',
      'Repeat (your own assessment)',
    ),
    CoachReason.learning => c.t('Sedang dihafal', 'Learning'),
    CoachReason.newVerse => c.t('Ayat berikutnya', 'Next verse'),
    CoachReason.refresh => c.t('Penyegaran hafalan', 'Refresh memorization'),
  };

  String _guidance(BuildContext c, CoachReason reason) => switch (reason) {
    CoachReason.dueReview => c.t(
      'Ayat ini sudah ditandai hafal dan jadwal murajaahnya tiba. Coba baca tanpa melihat, baru periksa teks.',
      'This verse was marked memorized and its review is due. Recite without looking, then check the text.',
    ),
    CoachReason.needsRepetition => c.t(
      'Pada latihan manual sebelumnya, ayat ini dinilai perlu bantuan atau pengulangan. Ulangi perlahan dan nilai sendiri lagi.',
      'A previous self-assessment indicated that this verse needed help or repetition. Practice slowly and assess yourself again.',
    ),
    CoachReason.learning => c.t(
      'Lanjutkan ayat yang sedang dipelajari. Dengarkan contoh qari, tirukan, lalu coba tanpa teks.',
      'Continue the verse you are learning. Listen to the reciter, repeat, then try without the text.',
    ),
    CoachReason.newVerse => c.t(
      'Mulai dari ayat ini. Dengarkan qari, baca dengan teks, lalu uji dari ingatan.',
      'Start with this verse. Listen to the reciter, read along, then try from memory.',
    ),
    CoachReason.refresh => c.t(
      'Belum ada ayat baru atau murajaah mendesak dalam pilihan ini. Segarkan hafalan dengan latihan mandiri.',
      'No new or urgent review verses in this selection. Refresh your memorization with self-practice.',
    ),
  };

  void _open(Widget page) {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = Session.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('AI Pembimbing Hafalan', 'Memorization Coach')),
      ),
      body: FutureBuilder<List<Verse>>(
        future: _verses,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return failure(context, () => setState(() {
              _verses = session.quran.surah(_surah!);
            }));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final verses = snapshot.data!;
          return ListenableBuilder(
            listenable: session.store,
            builder: (context, _) {
              final suggestions = MemorizationCoach.suggest(
                verses: verses,
                progress: session.store.map('progress'),
                reviews: session.store.map('reviews'),
                dueRefs: session.store.dueReviews(DateTime.now()),
              );
              final chosen = suggestions.isEmpty
                  ? null
                  : suggestions.where((s) => s.verse.ref == _selectedRef).firstOrNull ??
                      suggestions.first;
              final verse = chosen?.verse;
              final scheme = Theme.of(context).colorScheme;
              return padded([
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF064735), Color(0xFF087F5B)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.psychology_alt_outlined,
                          color: Color(0xFFF0D49A), size: 32),
                      const SizedBox(height: 8),
                      Text(
                        context.t('Latihan yang sesuai progresmu',
                            'Practice guided by your progress'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context.t(
                          'Saran dibuat dari status hafalan dan hasil latihan mandiri yang tersimpan di perangkat, bukan dari penilaian akurasi suara AI.',
                          'Suggestions use locally saved progress and self-assessments, not an AI pronunciation accuracy score.',
                        ),
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<int>(
                  key: ValueKey('coach-surah-${_surah!}'),
                  initialValue: _surah,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: context.t('Pilih surah', 'Choose surah'),
                  ),
                  items: [
                    for (final chapter in session.quran.chapters)
                      DropdownMenuItem<int>(
                        value: chapter.number,
                        child: Text(
                          '${chapter.number}. ${chapter.name}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value == null || value == _surah) return;
                    setState(() {
                      _surah = value;
                      _selectedRef = null;
                      _verses = session.quran.surah(value);
                    });
                  },
                ),
                const SizedBox(height: 16),
                Text(
                  context.t('Rekomendasi latihan', 'Suggested verses'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  context.t(
                    'Prioritas: murajaah jatuh tempo, latihan yang perlu diulang, ayat dipelajari, lalu ayat baru. Pilih satu ayat.',
                    'Priority: due reviews, verses you rated for repetition, learning, then new verses. Choose one verse.',
                  ),
                ),
                const SizedBox(height: 8),
                for (final suggestion in suggestions)
                  Card(
                    child: ListTile(
                      key: ValueKey('coach-suggestion-${suggestion.verse.ref}'),
                      selected: verse?.ref == suggestion.verse.ref,
                      leading: Icon(
                        suggestion.verse.ref == verse?.ref
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        color: scheme.primary,
                      ),
                      title: Text(
                        '${context.t('Ayat', 'Verse')} ${suggestion.verse.number}',
                      ),
                      subtitle: Text(_reason(context, suggestion.reason)),
                      onTap: () => setState(
                        () => _selectedRef = suggestion.verse.ref,
                      ),
                    ),
                  ),
                if (chosen != null && verse != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    context.t('Panduan untuk ayat ini', 'Guidance for this verse'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(_guidance(context, chosen.reason)),
                  const SizedBox(height: 12),
                  Text(
                    '${session.quran.chapters[_surah! - 1].name} • ${verse.ref}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  SelectableText(
                    verse.arabic,
                    textDirection: TextDirection.rtl,
                    style: AppTypography.arabic.copyWith(
                      fontSize: 27,
                      height: 1.9,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(context.t('1. Dengarkan dan tirukan',
                      '1. Listen and repeat'),
                      style: Theme.of(context).textTheme.titleMedium),
                  OutlinedButton.icon(
                    key: const Key('coach-listen-repeat'),
                    onPressed: () => _open(ListenRepeatPage(verses: [verse])),
                    icon: const Icon(Icons.record_voice_over_outlined),
                    label: Text(context.t(
                        'Dengar & Tirukan', 'Listen & Repeat')),
                  ),
                  const SizedBox(height: 10),
                  Text(context.t('2. Coba pengenalan bacaan offline',
                      '2. Try offline speech recognition'),
                      style: Theme.of(context).textTheme.titleMedium),
                  Text(context.t(
                    'Eksperimental: transkrip AI bisa keliru. Tidak menilai tajwid, makhraj, atau benar-salah bacaan.',
                    'Experimental: AI transcripts can be inaccurate. This does not grade tajwid, articulation or recitation correctness.',
                  )),
                  OutlinedButton.icon(
                    key: const Key('coach-offline-recitation'),
                    onPressed: referenceWords([verse]).length > 400
                        ? null
                        : () => _open(OfflineRecitationPage(
                              verses: [verse],
                              device: widget.recitationDevice,
                            )),
                    icon: const Icon(Icons.mic_none),
                    label: Text(context.t(
                        'AI Koreksi Offline (eksperimental)',
                        'Offline AI recognition (experimental)')),
                  ),
                  const SizedBox(height: 10),
                  Text(context.t('3. Nilai hafalan sendiri',
                      '3. Self-assess your memorization'),
                      style: Theme.of(context).textTheme.titleMedium),
                  FilledButton.icon(
                    key: const Key('coach-manual-practice'),
                    onPressed: () => _open(PracticePage(
                      verses: [verse],
                      review: chosen.reason == CoachReason.dueReview ||
                          chosen.reason == CoachReason.refresh ||
                          chosen.reason == CoachReason.needsRepetition,
                    )),
                    icon: const Icon(Icons.fact_check_outlined),
                    label: Text(context.t(
                        'Ujian hafalan mandiri', 'Self-assessment practice')),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.t(
                      'Hasil pengenalan suara tidak otomatis mengubah status hafalan. Penilaian mandiri tersimpan hanya setelah kamu memilih Simpan.',
                      'Speech recognition never changes memorization status. Self-assessments are stored only when you choose Save.',
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                if (suggestions.isEmpty)
                  Text(context.t('Belum ada ayat yang bisa dipilih.',
                      'No verses available.')),
                const SizedBox(height: 24),
              ]);
            },
          );
        },
      ),
    );
  }
}
