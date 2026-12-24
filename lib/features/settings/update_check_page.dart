import 'package:flutter/material.dart';

import '../../l10n/app_strings.dart';
import '../../services/mushaf_update_service.dart';

/// An explicit, non-invasive update check. Never downloads or installs APKs.
class UpdateCheckPage extends StatefulWidget {
  const UpdateCheckPage({super.key, this.service});

  /// Test seam for deterministic offline/widget tests.
  final MushafUpdateService? service;

  @override
  State<UpdateCheckPage> createState() => _UpdateCheckPageState();
}

class _UpdateCheckPageState extends State<UpdateCheckPage> {
  late final MushafUpdateService _service;
  late final bool _ownsService;
  bool _checking = false;
  bool _opening = false;
  UpdateCheckResult? _result;

  @override
  void initState() {
    super.initState();
    _ownsService = widget.service == null;
    _service = widget.service ?? MushafUpdateService();
  }

  @override
  void dispose() {
    if (_ownsService) _service.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    if (_checking) return;
    setState(() => _checking = true);
    final result = await _service.check();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _result = result;
    });
  }

  Future<void> _open() async {
    if (_opening) return;
    setState(() => _opening = true);
    final opened = await MushafUpdateService.openOfficialReleasePage();
    if (!mounted) return;
    setState(() => _opening = false);
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(context.t(
          'Tidak bisa membuka browser. Salin alamat rilis resmi yang tertera.',
          'Could not open the browser. Copy the official release URL shown below.',
        )),
      ));
    }
  }

  String _message(BuildContext context, UpdateCheckStatus status) {
    switch (status) {
      case UpdateCheckStatus.available:
        return context.t(
          'Versi Mushaf yang lebih baru tersedia di GitHub Releases.',
          'A newer Mushaf version is available on GitHub Releases.',
        );
      case UpdateCheckStatus.upToDate:
        return context.t(
          'Belum ada APK rilis resmi yang lebih baru dari versi terpasang.',
          'No newer official APK release is available for this installed version.',
        );
      case UpdateCheckStatus.noRelease:
        return context.t(
          'Belum ada rilis resmi dengan berkas APK. Hasil build di GitHub Actions bukan rilis publik.',
          'No official release with an APK is published yet. GitHub Actions builds are not public releases.',
        );
      case UpdateCheckStatus.unavailable:
        return context.t(
          'Gagal memeriksa GitHub. Periksa internet, lalu coba lagi.',
          'Could not check GitHub. Check your connection and retry.',
        );
      case UpdateCheckStatus.unsupported:
        return context.t(
          'Pengecekan versi terpasang tersedia untuk aplikasi Android Mushaf.',
          'Checking the installed version is supported in Mushaf for Android.',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final result = _result;
    final current = result?.current;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('Pembaruan aplikasi', 'App updates')),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 660),
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Icon(Icons.system_update_alt_rounded,
                  size: 54, color: colors.primary),
              const SizedBox(height: 14),
              Text(
                context.t('Periksa versi Mushaf', 'Check the Mushaf version'),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                context.t(
                  'Mushaf hanya memeriksa rilis APK di GitHub resmi. Tidak ada pengunduhan maupun pemasangan otomatis.',
                  'Mushaf only checks APK releases from the official GitHub repository. Nothing is downloaded or installed automatically.',
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                key: const Key('mushaf-check-update'),
                onPressed: _checking ? null : _check,
                icon: _checking
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded),
                label: Text(context.t('Cek pembaruan', 'Check for updates')),
              ),
              if (result != null) ...[
                const SizedBox(height: 19),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(17),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _message(context, result.status),
                          key: const Key('mushaf-update-status'),
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        if (current != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            context.t('Versi terpasang: ', 'Installed version: ') +
                                current.name + ' (' + current.code.toString() + ')',
                            key: const Key('mushaf-installed-version'),
                          ),
                        ],
                        if (result.latest != null) ...[
                          const SizedBox(height: 5),
                          Text(
                            context.t('Versi rilis: ', 'Release version: ') +
                                result.latest!,
                          ),
                        ],
                        if (result.status == UpdateCheckStatus.available) ...[
                          const SizedBox(height: 14),
                          FilledButton.tonalIcon(
                            key: const Key('mushaf-open-release'),
                            onPressed: _opening ? null : _open,
                            icon: const Icon(Icons.open_in_new_rounded),
                            label: Text(context.t(
                                'Lihat rilis resmi', 'View official release')),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Text(
                context.t(
                  'Sebelum memasang APK baru, simpan cadangan melalui Pengaturan → Backup & pulihkan hafalan. APK hanya dapat memperbarui pemasangan lama jika identitas aplikasi dan tanda tangan digitalnya cocok.',
                  'Before installing a new APK, back up your data in Settings → Backup & restore. Android upgrades only work when the app ID and signing certificate match.',
                ),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              SelectableText(
                MushafUpdateService.officialReleasesPage,
                key: const Key('mushaf-official-release-url'),
                style: TextStyle(color: colors.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
