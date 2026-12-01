import 'package:flutter/material.dart';

import '../../app/session.dart';
import '../../l10n/app_strings.dart';
import '../../services/daily_memorization_plan.dart';
import '../../widgets/common.dart';
import '../surah/surah_detail_page.dart';

class DailyMemorizationPlanPage extends StatefulWidget {
  const DailyMemorizationPlanPage({super.key});

  @override
  State<DailyMemorizationPlanPage> createState() =>
      _DailyMemorizationPlanPageState();
}

class _DailyMemorizationPlanPageState extends State<DailyMemorizationPlanPage> {
  Future<DailyMemorizationPlan>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = Session.of(context);
    _future ??= DailyMemorizationPlanner.today(session.store, session.quran);
  }

  @override
  Widget build(BuildContext context) {
    final session = Session.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('Rencana hafalan harian', 'Daily memorization plan')),
      ),
      body: FutureBuilder<DailyMemorizationPlan>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return failure(context, () {
              setState(() {
                _future = DailyMemorizationPlanner.today(
                  session.store,
                  session.quran,
                );
              });
            });
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final plan = snapshot.data!;
          final chapter = session.quran.chapters[plan.surah - 1];
          return ListenableBuilder(
            listenable: session.store,
            builder: (context, _) {
              final progress = session.store.map('progress');
              final completed = plan.completed(progress);
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: ListView(
                    key: const PageStorageKey('daily-memorization-plan'),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                context.t(
                                  'Ayat pilihan hari ini',
                                  "Today's selected verses",
                                ),
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 6),
                              Text('${plan.date} • ${context.t('Target', 'Goal')}: ${plan.goal} ${context.t('ayat', 'verses')}'),
                              const SizedBox(height: 10),
                              LinearProgressIndicator(
                                value: plan.refs.isEmpty
                                    ? 0.0
                                    : completed / plan.refs.length,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '$completed / ${plan.refs.length} ${context.t('ayat sudah hafal', 'verses memorized')}',
                                key: const Key('daily-plan-progress'),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                context.t(
                                  'Daftar disimpan untuk hari ini. Besok aplikasi memilih ayat yang belum hafal. Ubah target melalui tab Progres.',
                                  'This list stays fixed today. Tomorrow, unfinished verses are selected. Change the goal in Progress.',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        key: ValueKey('daily-plan-surah-${plan.surah}'),
                        initialValue: plan.surah,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: context.t('Surah untuk hafalan', 'Memorization surah'),
                        ),
                        items: [
                          for (final item in session.quran.chapters)
                            DropdownMenuItem<int>(
                              value: item.number,
                              child: Text(
                                '${item.number}. ${item.name}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) {
                          if (value == null || value == plan.surah) return;
                          perform(context, () async {
                            await DailyMemorizationPlanner.chooseSurah(
                              session.store,
                              session.quran,
                              value,
                            );
                            if (!mounted) return;
                            setState(() {
                              _future = DailyMemorizationPlanner.today(
                                session.store,
                                session.quran,
                              );
                            });
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      if (plan.refs.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Text(
                              context.t(
                                'Semua ayat di ${chapter.name} sudah hafal. Pilih surah lain untuk melanjutkan.',
                                'All verses in ${chapter.name} are memorized. Choose another surah to continue.',
                              ),
                            ),
                          ),
                        )
                      else ...[
                        Text(
                          context.t('Urutan latihan', 'Practice order'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        for (final ref in plan.refs)
                          Card(
                            child: ListTile(
                              key: ValueKey('daily-plan-verse-$ref'),
                              leading: Icon(
                                progress[ref] == 'done'
                                    ? Icons.check_circle
                                    : Icons.auto_stories_outlined,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              title: Text(
                                '${chapter.name} • ${context.t('Ayat', 'Verse')} ${ref.split(':')[1]}',
                              ),
                              subtitle: Text(
                                progress[ref] == 'done'
                                    ? context.t('Sudah hafal', 'Memorized')
                                    : progress[ref] == 'learning'
                                        ? context.t('Sedang dihafal', 'Learning')
                                        : context.t('Belum dihafal', 'Not memorized yet'),
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => Navigator.push<void>(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => SurahDetailPage(
                                    number: plan.surah,
                                    initialVerse: int.parse(ref.split(':')[1]),
                                    memorize: true,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
