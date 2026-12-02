import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/session.dart';
import '../../core/constants/app_colors.dart';
import '../../l10n/app_strings.dart';
import '../../services/memorization_dashboard.dart';
import '../surah/surah_detail_page.dart';
import '../tahfidz/daily_memorization_plan_page.dart';
import 'detailed_stats_page.dart';

/// Pusat ringkasan hafalan. Semua angka dibaca dari catatan lokal yang ada.
class MemorizationDashboardPage extends StatelessWidget {
  const MemorizationDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = Session.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('Dashboard Hafalan', 'Memorization dashboard')),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: session.store,
          builder: (context, _) {
            final dashboard = MemorizationDashboard(
              session.store,
              session.quran.chapters,
            );
            final colors = Theme.of(context).colorScheme;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: ListView(
                  key: const PageStorageKey('memorization-dashboard-list'),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.darkEmerald, AppColors.emerald],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: AppColors.gold, width: 1.3),
                      ),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.auto_stories_rounded,
                            color: AppColors.goldLight,
                            size: 30,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            context.t('Perjalanan hafalanmu', 'Your memorization journey'),
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${dashboard.memorized} / ${dashboard.totalVerses} ${context.t('ayat sudah hafal', 'verses memorized')}',
                            key: const Key('dashboard-memorized'),
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 12),
                          LinearProgressIndicator(
                            value: dashboard.fraction,
                            minHeight: 9,
                            borderRadius: BorderRadius.circular(8),
                            backgroundColor: Colors.white24,
                            color: AppColors.goldLight,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${(dashboard.fraction * 100).toStringAsFixed(1)}%',
                            style: const TextStyle(
                              color: AppColors.goldLight,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final oneColumn =
                            constraints.maxWidth < 350 ||
                            MediaQuery.textScalerOf(context).scale(16) > 24;
                        final width = oneColumn
                            ? constraints.maxWidth
                            : (constraints.maxWidth - 12) / 2;
                        return Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            _Metric(
                              width: width,
                              icon: Icons.check_circle_outline_rounded,
                              label: context.t('Sudah hafal', 'Memorized'),
                              value: '${dashboard.memorized}',
                            ),
                            _Metric(
                              width: width,
                              icon: Icons.menu_book_outlined,
                              label: context.t('Sedang dihafal', 'Learning'),
                              value: '${dashboard.learning}',
                            ),
                            _Metric(
                              width: width,
                              icon: Icons.event_repeat_rounded,
                              label: context.t('Murajaah jatuh tempo', 'Due for review'),
                              value: '${dashboard.due}',
                            ),
                            _Metric(
                              width: width,
                              icon: Icons.workspace_premium_outlined,
                              label: context.t('Surah selesai', 'Chapters completed'),
                              value: '${dashboard.completedSurahs}',
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.t('Target hari ini', "Today's goal"),
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${dashboard.todayActivity} / ${dashboard.dailyGoal} ${context.t('ayat ditandai hafal', 'verses marked memorized')}',
                            ),
                            const SizedBox(height: 12),
                            LinearProgressIndicator(
                              value: dashboard.dailyFraction,
                              minHeight: 9,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              dashboard.remainingToday == 0
                                  ? context.t('Target hari ini tercapai!', "Today's goal reached!")
                                  : context.t(
                                      'Sisa ${dashboard.remainingToday} ayat untuk target hari ini.',
                                      '${dashboard.remainingToday} verses left for today.',
                                    ),
                              key: const Key('dashboard-daily-remaining'),
                              style: TextStyle(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                key: const Key('dashboard-open-daily-plan'),
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(
                                    builder: (_) => const DailyMemorizationPlanPage(),
                                  ),
                                ),
                                icon: const Icon(Icons.flag_outlined),
                                label: Text(
                                  context.t('Lihat rencana hafalan', 'View memorization plan'),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.t('Aktivitas 7 hari terakhir', 'Activity in the last 7 days'),
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              context.t(
                                '${dashboard.activeDays} hari aktif • ayat unik yang ditandai hafal',
                                '${dashboard.activeDays} active days • distinct verses marked memorized',
                              ),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 112,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  for (var i = 0; i < 7; i++)
                                    Expanded(
                                      child: _DayBar(
                                        index: i,
                                        count: dashboard.weeklyActivity[i],
                                        peak: math.max(
                                          1,
                                          dashboard.weeklyActivity.reduce(math.max),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              context.t(
                                'Grafik mencatat aktivitas penandaan, termasuk ayat yang kemudian di-reset. Bukan skor kualitas bacaan.',
                                'Chart counts marking activity, including verses later reset. It is not a recitation quality score.',
                              ),
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      context.t('Lanjutkan per surah', 'Continue by chapter'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    if (dashboard.surahProgress.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                context.t(
                                  'Belum ada hafalan tercatat. Mulai dari satu ayat, lalu tandai statusnya.',
                                  'No memorization recorded yet. Start with one verse and mark its status.',
                                ),
                              ),
                              if (session.quran.chapters.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                OutlinedButton.icon(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute<void>(
                                      builder: (_) => SurahDetailPage(
                                        number: session.quran.chapters.first.number,
                                        memorize: true,
                                      ),
                                    ),
                                  ),
                                  icon: const Icon(Icons.play_arrow_rounded),
                                  label: Text(
                                    context.t('Mulai menghafal', 'Start memorizing'),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      )
                    else
                      Card(
                        child: Column(
                          children: [
                            for (final item in dashboard.surahProgress.take(3))
                              ListTile(
                                key: ValueKey('dashboard-surah-${item.chapter.number}'),
                                contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                                title: Text(item.chapter.name),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 7),
                                    LinearProgressIndicator(
                                      value: item.fraction,
                                      minHeight: 6,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      '${item.memorized} / ${item.chapter.count} ${context.t('ayat hafal', 'verses memorized')}'
                                      ' • ${item.learning} ${context.t('dipelajari', 'learning')}',
                                    ),
                                  ],
                                ),
                                trailing: const Icon(Icons.chevron_right_rounded),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(
                                    builder: (_) => SurahDetailPage(
                                      number: item.chapter.number,
                                      memorize: true,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      key: const Key('dashboard-open-detailed-stats'),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const DetailedStatsPage(),
                        ),
                      ),
                      icon: const Icon(Icons.insights_outlined),
                      label: Text(context.t('Statistik lebih detail', 'More detailed statistics')),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      context.t(
                        'Ringkasan dihitung dari data lokal dan penanda hafalan manual; tidak menilai ketepatan tajwid atau bacaan.',
                        'Summary uses local records and manual memorization marks; it does not assess tajwid or recitation accuracy.',
                      ),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.width,
    required this.icon,
    required this.label,
    required this.value,
  });

  final double width;
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  )),
                  const SizedBox(height: 3),
                  Text(label, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _DayBar extends StatelessWidget {
  const _DayBar({required this.index, required this.count, required this.peak});

  final int index, count, peak;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, today.day - 6 + index);
    return Semantics(
      label: '${day.day}/${day.month}: $count ${context.t('ayat', 'verses')}',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('$count', style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: 6),
              Container(
                height: count == 0 ? 3.0 : 55.0 * count / peak,
                width: 16,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(5),
                  color: index == 6
                      ? Theme.of(context).colorScheme.primary
                      : AppColors.gold,
                ),
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${day.day}/${day.month}',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
