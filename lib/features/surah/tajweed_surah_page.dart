import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../app/session.dart';
import '../../core/theme/app_typography.dart';
import '../../l10n/app_strings.dart';
import '../../services/quran_repository.dart';
import '../../services/tajweed_repository.dart';

class TajweedSurahPage extends StatefulWidget {
  const TajweedSurahPage({super.key, required this.surah});
  final int surah;

  @override
  State<TajweedSurahPage> createState() => _TajweedSurahPageState();
}

class _Loaded {
  const _Loaded(this.verses, this.tajweed);
  final List<Verse> verses;
  final TajweedRepository tajweed;
}

class _TajweedSurahPageState extends State<TajweedSurahPage> {
  Future<_Loaded>? _loading;
  bool _colored = true;
  late final List<TapGestureRecognizer> _taps;

  @override
  void initState() {
    super.initState();
    _taps = [
      for (final kind in TajweedKind.values)
        TapGestureRecognizer()..onTap = () => _showRule(kind),
    ];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loading ??= _load(Session.of(context).quran);
  }

  Future<_Loaded> _load(QuranRepository repository) async {
    final verses = await repository.surah(widget.surah);
    final tajweed = await TajweedRepository.shared();
    for (final verse in verses) {
      if (tajweed.verse(verse.surah, verse.number) == null) {
        throw const FormatException('Missing matched tajwid verse');
      }
    }
    return _Loaded(verses, tajweed);
  }

  @override
  void dispose() {
    for (final tap in _taps) {
      tap.dispose();
    }
    // This page is the only consumer of the heavy colored annotation map.
    // Release the shared reference on exit so it can be garbage-collected.
    TajweedRepository.releaseUnusedAnnotations();
    super.dispose();
  }

  static const _light = [
    Color(0xFFB55A11), Color(0xFF8B3EAE), Color(0xFF087849),
    Color(0xFF007782), Color(0xFF3159BE), Color(0xFFB42C40),
    Color(0xFF806114),
  ];
  static const _dark = [
    Color(0xFFFFB66D), Color(0xFFDBA4F5), Color(0xFF71DFA9),
    Color(0xFF70D8DA), Color(0xFFA6BCFF), Color(0xFFFF999F),
    Color(0xFFE9D48D),
  ];

  Color _ruleColor(BuildContext c, TajweedKind kind) =>
      (Theme.of(c).brightness == Brightness.dark ? _dark : _light)[kind.index];

  String _title(BuildContext c, TajweedKind kind) => switch (kind) {
    TajweedKind.iqlab => 'Iqlab',
    TajweedKind.ikhfa => 'Ikhfa',
    TajweedKind.idgham => 'Idgham',
    TajweedKind.ghunnah => 'Ghunnah',
    TajweedKind.qalqalah => 'Qalqalah',
    TajweedKind.madd => c.t('Mad', 'Madd'),
    TajweedKind.izhar => 'Izhar',
  };

  String _description(BuildContext c, TajweedKind kind) => switch (kind) {
    TajweedKind.iqlab => c.t(
      'Nun sukun atau tanwin berubah menjadi bunyi mim sebelum ba, disertai dengung.',
      'Noon sakinah or tanween changes to a meem sound before baa, with nasalization.',
    ),
    TajweedKind.ikhfa => c.t(
      'Bunyi tertentu dibaca samar dengan dengung sesuai aturan nun, tanwin, atau mim sukun.',
      'A sound is concealed with nasalization under applicable noon, tanween or meem rules.',
    ),
    TajweedKind.idgham => c.t(
      'Memasukkan bunyi huruf ke huruf berikutnya; ada jenis dengan dan tanpa dengung.',
      'Merging a sound into the next letter, with or without nasalization.',
    ),
    TajweedKind.ghunnah => c.t(
      'Dengung pada nun atau mim bertasydid.',
      'Nasalization of a doubled noon or meem.',
    ),
    TajweedKind.qalqalah => c.t(
      'Pantulan bunyi huruf qalqalah dalam kondisi tertentu.',
      'A slight bounce on qalqalah letters in specific conditions.',
    ),
    TajweedKind.madd => c.t(
      'Memanjangkan bacaan; lamanya bergantung pada jenis mad.',
      'Lengthening a vowel; duration depends on the madd category.',
    ),
    TajweedKind.izhar => c.t(
      'Membaca bunyi dengan jelas tanpa meleburkannya ke huruf berikutnya.',
      'Pronouncing the sound clearly rather than merging it.',
    ),
  };

  void _showRule(TajweedKind kind) {
    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(Icons.circle, size: 16, color: _ruleColor(c, kind)),
                const SizedBox(width: 10),
                Text(_title(c, kind), style: Theme.of(c).textTheme.titleLarge),
              ]),
              const SizedBox(height: 12),
              Text(_description(c, kind)),
              const SizedBox(height: 12),
              Text(
                c.t(
                  'Penjelasan umum. Tetap pelajari tajwid bersama guru.',
                  'General guidance. Learn tajweed with a qualified teacher.',
                ),
                style: Theme.of(c).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext c, String name) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: Theme.of(c).textTheme.headlineSmall),
        const SizedBox(height: 12),
        Text(
          c.t('Panduan warna — ketuk untuk penjelasan', 'Color guide — tap to explain'),
          style: Theme.of(c).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final kind in TajweedKind.values)
              ActionChip(
                key: ValueKey('tajweed-legend-${kind.name}'),
                avatar: CircleAvatar(
                  radius: 7,
                  backgroundColor: _ruleColor(c, kind),
                ),
                label: Text(_title(c, kind)),
                onPressed: () => _showRule(kind),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          c.t(
            'Teks tajwid: edisi Utsmani Hafs yang dipasangkan dengan anotasi Quran.ws (CC BY 4.0, korpus 0.4.2). Teks Arab pada pembaca utama menggunakan edisi Utsmani Hafs yang sama; terjemahan tetap bersumber dari EQuran.id. Warna hanya sebagian kategori tajwid; bukan penilaian bacaan.',
            'Tajweed text: the matching Uthmani Hafs edition and Quran.ws annotations (CC BY 4.0, corpus 0.4.2). The main Quran reader uses the same Uthmani Hafs edition; translations remain sourced from EQuran.id. Colors show selected categories, not a recitation assessment.',
          ),
          style: Theme.of(c).textTheme.bodySmall,
        ),
        SwitchListTile.adaptive(
          key: const Key('tajweed-colors-toggle'),
          contentPadding: EdgeInsets.zero,
          title: Text(c.t('Tampilkan warna', 'Show colors')),
          value: _colored,
          onChanged: (value) => setState(() => _colored = value),
        ),
      ],
    ),
  );

  Widget _ayah(BuildContext c, Verse verse, TajweedVerse data) {
    final spans = [
      for (final segment in tajweedSegments(data, colorsEnabled: _colored))
        TextSpan(
          text: segment.text,
          style: segment.kind == null
              ? null
              : TextStyle(color: _ruleColor(c, segment.kind!)),
          recognizer: segment.kind == null
              ? null
              : _taps[segment.kind!.index],
        ),
    ];
    return Card(
      key: ValueKey('tajweed-ayah-${verse.ref}'),
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${c.t('Ayat', 'Verse')} ${verse.number}',
              style: Theme.of(c).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            SelectableText.rich(
              TextSpan(children: spans),
              key: ValueKey('tajweed-text-${verse.ref}'),
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
              style: AppTypography.arabic.copyWith(
                color: Theme.of(c).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            Text(verse.translation),
            if (_colored && data.marks.isEmpty)
              Text(
                c.t(
                  'Belum ada anotasi untuk kategori yang ditampilkan.',
                  'No annotations for the displayed categories.',
                ),
                style: Theme.of(c).textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chapter = Session.of(context).quran.chapters[widget.surah - 1];
    return Scaffold(
      appBar: AppBar(title: Text(context.t('Tajwid Berwarna', 'Colored Tajweed'))),
      body: FutureBuilder<_Loaded>(
        future: _loading,
        builder: (c, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(c.t(
                  'Sumber tajwid belum dapat diverifikasi. Gunakan pembaca biasa.',
                  'The tajweed source cannot be verified. Use the normal reader.',
                )),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data!;
          return ListView.builder(
            key: const Key('tajweed-surah-list'),
            itemCount: data.verses.length + 1,
            itemBuilder: (c, i) {
              if (i == 0) return _header(c, chapter.name);
              final v = data.verses[i - 1];
              return _ayah(c, v, data.tajweed.verse(v.surah, v.number)!);
            },
          );
        },
      ),
    );
  }
}
