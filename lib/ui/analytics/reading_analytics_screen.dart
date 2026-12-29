import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../controllers/library_controller.dart';
import '../../controllers/reading_stats_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../models/book.dart';
import '../../theme/app_theme.dart';
import '../widgets/book_cover_widget.dart';
import '../widgets/daily_goal_card.dart';
import '../widgets/daily_goal_sheet.dart';
import '../widgets/formatters.dart';
import '../widgets/reading_time_chart.dart';

/// Detaylı okuma istatistikleri, günlük hedef takibi, 7G/30G grafik ve en çok okunan kitaplar ekranı.
class ReadingAnalyticsScreen extends StatelessWidget {
  const ReadingAnalyticsScreen({
    super.key,
    required this.libraryController,
    required this.statsController,
    required this.settingsController,
    required this.onOpenBook,
  });

  final LibraryController libraryController;
  final ReadingStatsController statsController;
  final SettingsController settingsController;
  final ValueChanged<Book> onOpenBook;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListenableBuilder(
      listenable: Listenable.merge([
        libraryController,
        statsController,
        settingsController,
      ]),
      builder: (context, _) {
        final goal = settingsController.settings.dailyPageGoal;
        final summary = statsController.summary(dailyPageGoal: goal);
        final topBooks = libraryController.topReadBooks.take(5).toList();
        final maxBookSeconds = topBooks.isEmpty
            ? 1
            : math.max(1, topBooks.first.readingSeconds);

        return Scaffold(
          appBar: AppBar(
            title: Text(
              'Okuma İstatistikleri',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
            children: [
              DailyGoalCard(
                summary: summary,
                showWeeklyDots: true,
                onEditGoal: () => DailyGoalSheet.show(
                  context,
                  settingsController: settingsController,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.secondarySurface(theme.brightness),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppTheme.subtleBorder(theme.brightness),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.verified_outlined,
                      size: 16,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Akıllı sayım aktif: Yalnızca en az ${settingsController.settings.minPageReadSeconds} sn okunan benzersiz sayfalar sayılır.',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              ReadingTimeChartCard(
                summary: summary,
                compact: false,
              ),
              const SizedBox(height: 16),

              // 2x2 KPI Bento Kartları
              Row(
                children: [
                  Expanded(
                    child: _KpiCard(
                      icon: Icons.schedule_rounded,
                      label: 'Toplam Süre',
                      value: formatReadingDuration(
                        libraryController.totalReadingSeconds,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _KpiCard(
                      icon: Icons.auto_stories_rounded,
                      label: 'Bu Hafta',
                      value: '${summary.weeklyPages} sayfa',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _KpiCard(
                      icon: Icons.local_fire_department_rounded,
                      label: 'En Uzun Seri',
                      value: '${summary.longestStreakDays} gün',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _KpiCard(
                      icon: Icons.check_circle_outline_rounded,
                      label: 'Biten Kitaplar',
                      value: '${libraryController.finishedCount} kitap',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // En Çok Okunan Kitaplar
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'En Çok Okunan Kitaplar',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (topBooks.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: Text(
                              'Kitap okudukça süre dağılımınız burada görünecek.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      else
                        ...List.generate(topBooks.length, (i) {
                          final book = topBooks[i];
                          final share = (book.readingSeconds / maxBookSeconds)
                              .clamp(0.05, 1.0);
                          return Padding(
                            padding: EdgeInsets.only(
                              bottom: i == topBooks.length - 1 ? 0 : 14,
                            ),
                            child: InkWell(
                              onTap: () => onOpenBook(book),
                              borderRadius: BorderRadius.circular(12),
                              child: Row(
                                children: [
                                  BookCoverWidget(
                                    title: book.title,
                                    author: book.author,
                                    coverPath: book.coverPath,
                                    width: 40,
                                    height: 58,
                                    borderRadius: 8,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                book.title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme
                                                    .textTheme.bodyMedium
                                                    ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              formatReadingDuration(
                                                book.readingSeconds,
                                              ),
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                color: colors.primary,
                                                fontWeight: FontWeight.w700,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          child: LinearProgressIndicator(
                                            value: share,
                                            minHeight: 5,
                                            backgroundColor:
                                                AppTheme.secondarySurface(
                                              theme.brightness,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Sayfa ${book.clampedPage}/${book.totalPages} • %${book.progressPercent}',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: colors.onSurfaceVariant,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: colors.primary),
            const SizedBox(height: 10),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
