import 'package:material_ui/material_ui.dart';

import '../../controllers/library_controller.dart';
import '../../controllers/reading_stats_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../models/reader_settings.dart';
import '../widgets/daily_goal_sheet.dart';
import '../widgets/formatters.dart';

/// Uygulama teması, varsayılan okuma ayarları, günlük hedef ve okuma istatistikleri ekranı.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.settingsController,
    required this.libraryController,
    this.statsController,
  });

  final SettingsController settingsController;
  final LibraryController libraryController;
  final ReadingStatsController? statsController;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final listenables = <Listenable>[
      settingsController,
      libraryController,
      ?statsController,
    ];

    return ListenableBuilder(
      listenable: Listenable.merge(listenables),
      builder: (context, _) {
        final s = settingsController.settings;
        final totalBooks = libraryController.allBooks.length;
        final finishedBooks = libraryController.finishedCount;
        final totalDuration = formatReadingDuration(libraryController.totalReadingSeconds);

        return Scaffold(
          appBar: AppBar(
            title: Text(
              'Ayarlar',
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              // Okuma istatistikleri özeti
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Okuma Özeti',
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _StatTile(
                              icon: Icons.library_books_outlined,
                              value: '$totalBooks',
                              label: 'Kitap',
                            ),
                          ),
                          Expanded(
                            child: _StatTile(
                              icon: Icons.check_circle_outline_rounded,
                              value: '$finishedBooks',
                              label: 'Biten',
                            ),
                          ),
                          Expanded(
                            child: _StatTile(
                              icon: Icons.schedule_rounded,
                              value: totalDuration,
                              label: 'Toplam Süre',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              _SectionHeader('Görünüm'),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Uygulama Teması', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<AppThemeMode>(
                          segments: AppThemeMode.values
                              .map((m) => ButtonSegment(value: m, label: Text(m.label)))
                              .toList(),
                          selected: {s.appThemeMode},
                          onSelectionChanged: (set) => settingsController.setAppThemeMode(set.first),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              _SectionHeader('Varsayılan Okuma Tercihleri'),
              Card(
                margin: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.flag_outlined),
                      title: const Text('Günlük Sayfa Hedefi'),
                      subtitle: const Text('Her gün hedeflenen sayfa sayısı'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${s.dailyPageGoal} sayfa',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.chevron_right_rounded),
                        ],
                      ),
                      onTap: () => DailyGoalSheet.show(
                        context,
                        settingsController: settingsController,
                      ),
                    ),
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.timer_outlined, size: 22),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Sayfa Sayma Hassasiyeti',
                                      style: theme.textTheme.bodyLarge,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Bir sayfada bu süre aktif kalınca sayılır; göz atma ve yanlış çevirmeler sayılmaz',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<int>(
                              showSelectedIcon: false,
                              segments: const [
                                ButtonSegment(value: 6, label: Text('Hızlı · 6 sn')),
                                ButtonSegment(value: 10, label: Text('Dengeli · 10 sn')),
                                ButtonSegment(value: 15, label: Text('Derin · 15 sn')),
                              ],
                              selected: {
                                const [6, 10, 15].contains(s.minPageReadSeconds)
                                    ? s.minPageReadSeconds
                                    : 10,
                              },
                              onSelectionChanged: (selection) =>
                                  settingsController.setMinPageReadSeconds(selection.first),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.palette_outlined),
                      title: const Text('Varsayılan Sayfa Rengi'),
                      subtitle: Text(s.colorMode.label),
                      trailing: DropdownButton<ReadingColorMode>(
                        value: s.colorMode,
                        underline: const SizedBox.shrink(),
                        onChanged: (v) {
                          if (v != null) settingsController.setColorMode(v);
                        },
                        items: ReadingColorMode.values
                            .map((m) => DropdownMenuItem(value: m, child: Text(m.label)))
                            .toList(),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.auto_stories_outlined),
                      title: const Text('Sayfa Çevirme Animasyonu'),
                      subtitle: Text(s.pageTurnMode.label),
                      trailing: DropdownButton<PageTurnMode>(
                        value: s.pageTurnMode,
                        underline: const SizedBox.shrink(),
                        onChanged: (v) {
                          if (v != null) settingsController.setPageTurnMode(v);
                        },
                        items: PageTurnMode.values
                            .map((m) => DropdownMenuItem(value: m, child: Text(m.label)))
                            .toList(),
                      ),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: Icon(
                        s.pageTurnSoundEnabled
                            ? Icons.volume_up_rounded
                            : Icons.volume_off_rounded,
                      ),
                      title: const Text('Sayfa Çevirme Sesi'),
                      subtitle: const Text('Sayfa çevirirken yaprak sesi oynat'),
                      value: s.pageTurnSoundEnabled,
                      onChanged: settingsController.setPageTurnSoundEnabled,
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: const Icon(Icons.wb_twilight_rounded),
                      title: const Text('Otomatik Gece Işığı'),
                      subtitle: const Text('20:00 – 07:00 arası sıcak amber filtre'),
                      value: s.autoNightLight,
                      onChanged: settingsController.setAutoNightLight,
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: const Icon(Icons.screen_lock_portrait_rounded),
                      title: const Text('Okurken Ekranı Açık Tut'),
                      value: s.keepScreenOn,
                      onChanged: settingsController.setKeepScreenOn,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              _SectionHeader('Hakkında'),
              Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  leading: Icon(Icons.menu_book_rounded, color: colors.primary),
                  title: const Text('Pdfbook'),
                  subtitle: const Text('Sürüm 2.2.0 • Tamamen çevrimdışı PDF kitap okuyucu'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
            ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      children: [
        Icon(icon, color: colors.primary, size: 22),
        const SizedBox(height: 6),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          textAlign: TextAlign.center,
        ),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
        ),
      ],
    );
  }
}
