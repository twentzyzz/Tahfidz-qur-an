import 'package:flutter/material.dart';

import '../../app/session.dart';
import '../../core/constants/app_colors.dart';
import '../../l10n/app_strings.dart';
import '../../services/memorization_achievements.dart';

class AchievementBadgesPage extends StatelessWidget {
  const AchievementBadgesPage({super.key});

  IconData _icon(String id) => switch (id) {
    'first-ayah' => Icons.auto_awesome_rounded,
    'ten-ayahs' => Icons.menu_book_rounded,
    'fifty-ayahs' => Icons.workspace_premium_rounded,
    'hundred-ayahs' => Icons.military_tech_rounded,
    'one-surah' => Icons.auto_stories_rounded,
    'three-surahs' => Icons.collections_bookmark_rounded,
    'three-day-streak' => Icons.local_fire_department_rounded,
    'seven-day-streak' => Icons.emoji_events_rounded,
    _ => Icons.stars_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final session = Session.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('Pencapaian Hafalan', 'Memorization achievements')),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListenableBuilder(
              listenable: session.store,
              builder: (context, _) {
                final summary = MemorizationAchievements(
                  session.store, session.quran.chapters,
                );
                final colors = Theme.of(context).colorScheme;
                return ListView(
                  key: const PageStorageKey('achievement-list'),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.emoji_events_rounded,
                                  color: AppColors.gold,
                                  size: 32,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        context.t(
                                          'Badge yang terbuka',
                                          'Unlocked badges',
                                        ),
                                        style: Theme.of(context).textTheme.titleMedium,
                                      ),
                                      Text(
                                        '${summary.unlockedCount} / ${summary.badges.length}',
                                        key: const Key('achievement-count'),
                                        style: Theme.of(context).textTheme.headlineSmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            LinearProgressIndicator(
                              value: summary.unlockedCount / summary.badges.length,
                              minHeight: 8,
                              color: AppColors.gold,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              context.t(
                                'Badge ayat dan surah mengikuti status hafalan saat ini, sehingga bisa terkunci lagi jika ayat di-reset. Badge konsistensi memakai catatan hari aktif terbaik dan tetap terbuka setelah jeda. Semua berdasarkan penanda hafalan manual, bukan penilaian tajwid.',
                                'Verse and chapter badges reflect current memorization status and may lock after a reset. Consistency badges use your best historical active-day run and remain unlocked after a break. All are based on manual marking, not tajwid assessment.',
                              ),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (final badge in summary.badges)
                      Card(
                        key: ValueKey('badge-${badge.id}'),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                radius: 23,
                                backgroundColor: badge.unlocked
                                    ? AppColors.gold.withValues(alpha: .18)
                                    : colors.surfaceContainerHighest,
                                child: Icon(
                                  _icon(badge.id),
                                  color: badge.unlocked
                                      ? AppColors.gold
                                      : colors.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      context.t(badge.titleId, badge.titleEn),
                                      style: Theme.of(context).textTheme.titleMedium,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      context.t(
                                        badge.descriptionId,
                                        badge.descriptionEn,
                                      ),
                                      style: Theme.of(context).textTheme.bodyMedium,
                                    ),
                                    const SizedBox(height: 10),
                                    LinearProgressIndicator(
                                      value: badge.fraction,
                                      minHeight: 6,
                                      color: badge.unlocked
                                          ? AppColors.gold
                                          : colors.primary,
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      '${badge.current.clamp(0, badge.target)} / ${badge.target} • ${badge.unlocked ? context.t('Terbuka', 'Unlocked') : context.t('Belum tercapai', 'Not earned yet')}',
                                      key: ValueKey('badge-status-${badge.id}'),
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              if (badge.unlocked)
                                const Padding(
                                  padding: EdgeInsets.only(left: 6),
                                  child: Icon(
                                    Icons.check_circle_rounded,
                                    color: AppColors.gold,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
