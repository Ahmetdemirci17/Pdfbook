import 'package:material_ui/material_ui.dart';

import '../../controllers/library_controller.dart';
import '../../controllers/reading_stats_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../models/book.dart';
import '../widgets/book_cover_widget.dart';
import '../widgets/daily_goal_card.dart';
import '../widgets/daily_goal_sheet.dart';
import '../widgets/formatters.dart';
import '../widgets/reading_time_chart.dart';

/// Editoryal ana ekran: devam eden kitap, günlük sayfa hedefi, haftalık okuma grafiği ve son raf.
class HomeDashboardScreen extends StatelessWidget {
  const HomeDashboardScreen({
    super.key,
    required this.libraryController,
    required this.statsController,
    required this.settingsController,
    required this.onImportTap,
    required this.onOpenBook,
    required this.onGoToLibrary,
    required this.onGoToStats,
  });

  final LibraryController libraryController;
  final ReadingStatsController statsController;
  final SettingsController settingsController;
  final VoidCallback onImportTap;
  final ValueChanged<Book> onOpenBook;
  final VoidCallback onGoToLibrary;
  final VoidCallback onGoToStats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final now = DateTime.now();

    return ListenableBuilder(
      listenable: Listenable.merge([
        libraryController,
        statsController,
        settingsController,
      ]),
      builder: (context, _) {
        final goal = settingsController.settings.dailyPageGoal;
        final summary = statsController.summary(dailyPageGoal: goal);
        final continueBook = libraryController.continueReadingBook ??
            (libraryController.allBooks.isNotEmpty
                ? libraryController.recentBooks.first
                : null);
        final recentBooks = libraryController.recentBooks;

        return Scaffold(
          body: SafeArea(
            child: CustomScrollView(
              slivers: [
                if (libraryController.isImporting)
                  const SliverToBoxAdapter(
                    child: LinearProgressIndicator(minHeight: 3),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 98),
                  sliver: SliverList.list(
                    children: [
                      // Editoryal selamlama üst satırı
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  formatTurkishFullDate(now),
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: colors.onSurfaceVariant,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  timeOfDayGreeting(now),
                                  style: theme.textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Kitaplıkta Ara',
                            onPressed: onGoToLibrary,
                            style: IconButton.styleFrom(
                              backgroundColor: theme.cardTheme.color,
                              side: BorderSide(color: colors.outlineVariant, width: 1),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(Icons.search_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Hero: Okumaya Devam Et veya Boş Kitaplık Karşılaması
                      if (continueBook == null)
                        _WelcomeHeroCard(onImportTap: onImportTap)
                      else
                        _HeroContinueCard(
                          book: continueBook,
                          onTap: () => onOpenBook(continueBook),
                        ),
                      const SizedBox(height: 16),

                      // Günlük Sayfa Hedefi Kartı
                      DailyGoalCard(
                        summary: summary,
                        showWeeklyDots: false,
                        onEditGoal: () => DailyGoalSheet.show(
                          context,
                          settingsController: settingsController,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Kompakt Haftalık Okuma Zamanı Grafiği
                      ReadingTimeChartCard(
                        summary: summary,
                        compact: true,
                        onSeeDetailsTap: onGoToStats,
                      ),

                      if (recentBooks.isNotEmpty) ...[
                        const SizedBox(height: 22),
                        Row(
                          children: [
                            Text(
                              'Son Okunanlar',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: onGoToLibrary,
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                              ),
                              child: const Text('Kitaplık →'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 204,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: recentBooks.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 14),
                            itemBuilder: (context, index) {
                              final book = recentBooks[index];
                              return _RecentBookShelfItem(
                                book: book,
                                onTap: () => onOpenBook(book),
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _WelcomeHeroCard extends StatelessWidget {
  const _WelcomeHeroCard({required this.onImportTap});

  final VoidCallback onImportTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: colors.outlineVariant, width: 1),
              ),
              child: Icon(
                Icons.menu_book_rounded,
                size: 32,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Kitaplığınız hazır',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Cihazınızdaki PDF kitapları ekleyin; gerçekçi sayfa çevirme, gece ışığı ve okuma istatistikleriyle okuyun.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
                height: 1.45,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onImportTap,
              icon: const Icon(Icons.add_rounded),
              label: const Text('PDF Kitap Ekle'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroContinueCard extends StatelessWidget {
  const _HeroContinueCard({
    required this.book,
    required this.onTap,
  });

  final Book book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              BookCoverWidget(
                title: book.title,
                author: book.author,
                coverPath: book.coverPath,
                width: 82,
                height: 120,
                progress: book.progress,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.isFinished ? 'TEKRAR OKU' : 'OKUMAYA DEVAM ET',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      book.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (book.author.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        book.author,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      book.isFinished
                          ? 'Tamamlandı • ${book.totalPages} sayfa'
                          : 'Sayfa ${book.clampedPage}/${book.totalPages} • ${book.remainingPages} sayfa kaldı',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: book.progress,
                        minHeight: 5,
                        backgroundColor: colors.surfaceContainerHighest,
                      ),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: onTap,
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: Text(book.isFinished ? 'Tekrar Oku' : 'Devam Et'),
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentBookShelfItem extends StatelessWidget {
  const _RecentBookShelfItem({
    required this.book,
    required this.onTap,
  });

  final Book book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 108,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BookCoverWidget(
              title: book.title,
              author: book.author,
              coverPath: book.coverPath,
              width: 108,
              height: 152,
              progress: book.progress,
            ),
            const SizedBox(height: 8),
            Text(
              book.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              '%${book.progressPercent} • ${book.totalPages} syf',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
