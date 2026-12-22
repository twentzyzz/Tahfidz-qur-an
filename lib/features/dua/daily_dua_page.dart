import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/session.dart';
import '../../core/theme/app_typography.dart';
import '../../l10n/app_strings.dart';
import '../../services/daily_dua_catalog.dart';
import '../../services/daily_dua_updates.dart';
import '../../widgets/common.dart';

/// Bundled prayers work offline; reviewed supplements sync when online.
class DailyDuaPage extends StatefulWidget {
  const DailyDuaPage({super.key});

  @override
  State<DailyDuaPage> createState() => _DailyDuaPageState();
}

class _DailyDuaPageState extends State<DailyDuaPage> {
  final TextEditingController _search = TextEditingController();
  String _category = 'Semua';
  bool _favoritesOnly = false;
  String _query = '';
  DailyDuaUpdates? _updates;
  bool _syncing = false;
  bool _syncAttempted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_updates != null) return;
    _updates = DailyDuaUpdates(Session.of(context).store);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sync();
    });
  }

  Future<void> _sync() async {
    if (_syncing) return;
    setState(() => _syncing = true);
    final changed = await _updates!.refresh();
    if (!mounted) return;
    setState(() {
      _syncing = false;
      _syncAttempted = true;
    });
    if (changed) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(context.t(
          'Doa tambahan terbaru telah tersimpan untuk dibaca offline.',
          'New supplications saved for offline reading.',
        )),
      ));
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _updates?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = Session.of(context).store;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      key: const Key('daily-dua-page'),
      appBar: AppBar(title: Text(context.t('Doa Harian', 'Daily Duas'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Container(
                  decoration: BoxDecoration(
                    color: colors.primaryContainer.withValues(alpha: .52),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.menu_book_outlined, color: colors.primary, size: 30),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.t(
                                'Doa untuk kegiatan sehari-hari',
                                'Duas for everyday moments',
                              ),
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              context.t(
                                'Doa pilihan • Arab, latin, arti dan rujukan. Bisa dibaca offline.',
                                'Selected duas • Arabic, transliteration, meaning and sources. Available offline.',
                              ),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _syncing
                            ? context.t('Memeriksa doa terbaru…', 'Checking new prayers…')
                            : _syncAttempted
                                ? context.t('Doa tersimpan dapat dibaca offline', 'Saved prayers available offline')
                                : context.t('Memuat doa offline', 'Loading offline prayers'),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    TextButton.icon(
                      key: const Key('daily-dua-refresh'),
                      onPressed: _syncing ? null : _sync,
                      icon: const Icon(Icons.sync_rounded, size: 18),
                      label: Text(context.t('Perbarui', 'Refresh')),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: TextField(
                  key: const Key('daily-dua-search'),
                  controller: _search,
                  onChanged: (text) => setState(() => _query = text),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    labelText: context.t('Cari doa', 'Search duas'),
                    hintText: context.t(
                      'Cari judul, Arab, latin atau arti',
                      'Search title, Arabic, transliteration or meaning',
                    ),
                    border: const OutlineInputBorder(),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            tooltip: context.t('Hapus pencarian', 'Clear search'),
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close_rounded),
                          )
                        : null,
                  ),
                ),
              ),
              SizedBox(
                height: 54,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    for (final category in DailyDuaCatalog.categories)
                      Padding(
                        padding: const EdgeInsets.only(right: 7),
                        child: ChoiceChip(
                          key: ValueKey('dua-category-$category'),
                          label: Text(category == 'Semua'
                              ? context.t('Semua', 'All')
                              : category == 'Makan'
                                  ? context.t('Makan', 'Food')
                                  : category == 'Tidur'
                                      ? context.t('Tidur', 'Sleep')
                                      : category == 'Kebersihan'
                                          ? context.t('Kebersihan', 'Hygiene')
                                          : category == 'Aktivitas'
                                              ? context.t('Aktivitas', 'Daily life')
                                              : category == 'Keluarga'
                                                  ? context.t('Keluarga', 'Family')
                                                  : 'Quran'),
                          selected: _category == category,
                          onSelected: (_) => setState(() => _category = category),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: ListenableBuilder(
                  listenable: store,
                  builder: (context, _) {
                    final favorites = store.map('dailyDuaFavorites')
                        .entries
                        .where((entry) => entry.value == true)
                        .map((entry) => entry.key)
                        .toSet();
                    final filtered = DailyDuaCatalog.filter(
                      source: _updates?.available ?? DailyDuaCatalog.items,
                      query: _query,
                      category: _category,
                      favoritesOnly: _favoritesOnly,
                      favoriteIds: favorites,
                    );
                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${filtered.length} ${context.t('doa', 'duas')}',
                                  style: Theme.of(context).textTheme.labelLarge,
                                ),
                              ),
                              FilterChip(
                                key: const Key('daily-dua-favorites-filter'),
                                avatar: Icon(
                                  _favoritesOnly
                                      ? Icons.bookmark_rounded
                                      : Icons.bookmark_border_rounded,
                                  size: 18,
                                ),
                                label: Text(context.t('Favorit', 'Favorites')),
                                selected: _favoritesOnly,
                                onSelected: (value) =>
                                    setState(() => _favoritesOnly = value),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: filtered.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(24),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.search_off_rounded,
                                          size: 46,
                                          color: colors.onSurfaceVariant,
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          context.t(
                                            'Belum ada doa yang cocok.',
                                            'No matching duas found.',
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  key: const Key('daily-dua-results'),
                                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                                  itemCount: filtered.length,
                                  itemBuilder: (context, index) {
                                    final dua = filtered[index];
                                    final isFavorite = favorites.contains(dua.id);
                                    return Card(
                                      key: ValueKey('dua-card-${dua.id}'),
                                      margin: const EdgeInsets.only(bottom: 10),
                                      child: ListTile(
                                        contentPadding: const EdgeInsets.fromLTRB(
                                            16, 8, 8, 8),
                                        title: Text(
                                          context.t(dua.title, dua.titleEn),
                                          style: Theme.of(context).textTheme.titleMedium
                                              ?.copyWith(fontWeight: FontWeight.w700),
                                        ),
                                        subtitle: Padding(
                                          padding: const EdgeInsets.only(top: 7),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                dua.arabic,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                textDirection: TextDirection.rtl,
                                                style: AppTypography.arabic.copyWith(
                                                  fontSize: 22,
                                                  color: colors.onSurface,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(dua.source,
                                                  style: Theme.of(context)
                                                      .textTheme.labelSmall),
                                            ],
                                          ),
                                        ),
                                        trailing: IconButton(
                                          key: ValueKey('dua-favorite-${dua.id}'),
                                          tooltip: isFavorite
                                              ? context.t('Hapus favorit', 'Remove favorite')
                                              : context.t('Simpan favorit', 'Save favorite'),
                                          onPressed: () => perform(
                                            context,
                                            () => store.toggleDailyDuaFavorite(dua.id),
                                          ),
                                          icon: Icon(isFavorite
                                              ? Icons.bookmark_rounded
                                              : Icons.bookmark_border_rounded),
                                        ),
                                        onTap: () => Navigator.push(
                                          context,
                                          MaterialPageRoute<void>(
                                            builder: (_) => DailyDuaDetailPage(dua: dua),
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DailyDuaDetailPage extends StatelessWidget {
  const DailyDuaDetailPage({super.key, required this.dua});

  final DailyDua dua;

  Future<void> _copy(BuildContext context, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.t('Disalin ke clipboard', 'Copied to clipboard'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = Session.of(context).store;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      key: const Key('daily-dua-detail'),
      appBar: AppBar(
        title: Text(
          context.t(dua.title, dua.titleEn),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          ListenableBuilder(
            listenable: store,
            builder: (context, _) {
              final favorite = store.map('dailyDuaFavorites')[dua.id] == true;
              return IconButton(
                key: const Key('daily-dua-detail-favorite'),
                tooltip: favorite
                    ? context.t('Hapus favorit', 'Remove favorite')
                    : context.t('Simpan favorit', 'Save favorite'),
                onPressed: () => perform(
                  context,
                  () => store.toggleDailyDuaFavorite(dua.id),
                ),
                icon: Icon(
                  favorite ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                ),
              );
            },
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            key: const Key('daily-dua-detail-content'),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
            children: [
              Text(
                context.t(dua.title, dua.titleEn),
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                dua.category,
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: colors.primary),
              ),
              const SizedBox(height: 22),
              Container(
                decoration: BoxDecoration(
                  color: colors.primaryContainer.withValues(alpha: .34),
                  borderRadius: BorderRadius.circular(22),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                child: SelectableText(
                  dua.arabic,
                  key: const Key('daily-dua-arabic'),
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  style: AppTypography.arabic.copyWith(
                    fontSize: 32,
                    color: colors.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(context.t('Bacaan latin', 'Transliteration'),
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              SelectableText(
                dua.latin,
                key: const Key('daily-dua-latin'),
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 22),
              Text(context.t('Artinya', 'Meaning'),
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              SelectableText(
                context.t(dua.meaning, dua.meaningEn),
                key: const Key('daily-dua-meaning'),
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.t('Sumber bacaan', 'Source'),
                          style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 6),
                      SelectableText(dua.source),
                      const SizedBox(height: 6),
                      Text(
                        context.t(
                          'Bacaan latin merupakan panduan. Pelajari pelafalan Arab yang benar.',
                          'Transliteration is a guide. Learn the correct Arabic pronunciation.',
                        ),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      TextButton.icon(
                        key: const Key('daily-dua-copy-source'),
                        onPressed: () => _copy(context, dua.sourceUrl),
                        icon: const Icon(Icons.link_rounded),
                        label: Text(context.t(
                          'Salin tautan sumber',
                          'Copy source link',
                        )),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const Key('daily-dua-copy'),
                onPressed: () => _copy(
                  context,
                  '${dua.title}\n${dua.arabic}\n${dua.latin}\n${dua.meaning}\n${dua.source}\n${dua.sourceUrl}',
                ),
                icon: const Icon(Icons.copy_all_rounded),
                label: Text(context.t('Salin doa', 'Copy dua')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
