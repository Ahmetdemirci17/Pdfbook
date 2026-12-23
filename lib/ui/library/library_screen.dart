import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../controllers/library_controller.dart';
import '../../models/book.dart';
import '../widgets/formatters.dart';
import 'book_detail_sheet.dart';

/// Google Play Kitaplar tarzı kitap rafı / liste ekranı.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({
    super.key,
    required this.libraryController,
    required this.favoritesOnly,
    required this.onImportTap,
    required this.onOpenBook,
  });

  final LibraryController libraryController;
  final bool favoritesOnly;
  final VoidCallback onImportTap;
  final ValueChanged<Book> onOpenBook;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _showSearch = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showDetails(Book book) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      builder: (_) => BookDetailSheet(
        book: book,
        libraryController: widget.libraryController,
        onOpenBook: () => widget.onOpenBook(book),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.libraryController;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final books = controller.filteredBooks(favoritesOnly: widget.favoritesOnly);
        final continueBook = widget.favoritesOnly ? null : controller.continueReadingBook;
        final isEmptyLibrary = controller.allBooks.isEmpty;

        return Scaffold(
          appBar: AppBar(
            title: _showSearch
                ? TextField(
                    controller: _searchController,
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'Kitap veya yazar ara…',
                      border: InputBorder.none,
                      filled: false,
                    ),
                    onChanged: controller.setSearchQuery,
                  )
                : Row(
                    children: [
                      Icon(
                        widget.favoritesOnly ? Icons.favorite_rounded : Icons.auto_stories_rounded,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        widget.favoritesOnly ? 'Favoriler' : 'Pdfbook',
                        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
            actions: [
              if (!isEmptyLibrary) ...[
                IconButton(
                  tooltip: _showSearch ? 'Aramayı Kapat' : 'Ara',
                  icon: Icon(_showSearch ? Icons.close_rounded : Icons.search_rounded),
                  onPressed: () {
                    setState(() {
                      _showSearch = !_showSearch;
                      if (!_showSearch) {
                        _searchController.clear();
                        controller.setSearchQuery('');
                      }
                    });
                  },
                ),
                PopupMenuButton<LibrarySort>(
                  tooltip: 'Sırala',
                  icon: const Icon(Icons.sort_rounded),
                  initialValue: controller.sort,
                  onSelected: controller.setSort,
                  itemBuilder: (context) => LibrarySort.values
                      .map(
                        (s) => PopupMenuItem(
                          value: s,
                          child: Row(
                            children: [
                              if (controller.sort == s)
                                Icon(Icons.check_rounded, size: 18, color: colors.primary)
                              else
                                const SizedBox(width: 18),
                              const SizedBox(width: 8),
                              Text(s.label),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
                IconButton(
                  tooltip: controller.isGridView ? 'Liste Görünümü' : 'Raf Görünümü',
                  icon: Icon(
                    controller.isGridView ? Icons.view_list_rounded : Icons.grid_view_rounded,
                  ),
                  onPressed: controller.toggleViewMode,
                ),
              ],
            ],
          ),
          body: controller.isLoading
              ? const Center(child: CircularProgressIndicator())
              : isEmptyLibrary
                  ? _EmptyLibraryState(
                      favoritesOnly: widget.favoritesOnly,
                      onImportTap: widget.onImportTap,
                    )
                  : CustomScrollView(
                      slivers: [
                        if (controller.isImporting)
                          const SliverToBoxAdapter(
                            child: LinearProgressIndicator(minHeight: 3),
                          ),
                        if (continueBook != null && controller.searchQuery.isEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                              child: _ContinueReadingCard(
                                book: continueBook,
                                onTap: () => widget.onOpenBook(continueBook),
                              ),
                            ),
                          ),
                        SliverToBoxAdapter(
                          child: SizedBox(
                            height: 46,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              children: LibraryFilter.values.map((f) {
                                final selected = controller.filter == f;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: FilterChip(
                                    label: Text(f.label),
                                    selected: selected,
                                    onSelected: (_) => controller.setFilter(f),
                                    showCheckmark: false,
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 8)),
                        if (books.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: _NoResultsState(favoritesOnly: widget.favoritesOnly),
                          )
                        else if (controller.isGridView)
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                            sliver: SliverGrid(
                              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 185,
                                mainAxisSpacing: 16,
                                crossAxisSpacing: 14,
                                childAspectRatio: 0.62,
                              ),
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final book = books[index];
                                  return _BookGridCard(
                                    book: book,
                                    onTap: () => widget.onOpenBook(book),
                                    onMoreTap: () => _showDetails(book),
                                  );
                                },
                                childCount: books.length,
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                            sliver: SliverList.separated(
                              itemCount: books.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final book = books[index];
                                return _BookListTile(
                                  book: book,
                                  onTap: () => widget.onOpenBook(book),
                                  onMoreTap: () => _showDetails(book),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
        );
      },
    );
  }
}

class _EmptyLibraryState extends StatelessWidget {
  const _EmptyLibraryState({
    required this.favoritesOnly,
    required this.onImportTap,
  });

  final bool favoritesOnly;
  final VoidCallback onImportTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: colors.primaryContainer.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Icon(
                favoritesOnly ? Icons.favorite_border_rounded : Icons.menu_book_rounded,
                size: 46,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              favoritesOnly ? 'Henüz favori kitap yok' : 'Kitaplığınız hazır',
              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              favoritesOnly
                  ? 'Sevdiğiniz kitapları menüden favorilere ekleyerek burada hızlıca bulabilirsiniz.'
                  : 'Cihazınıza indirdiğiniz PDF kitapları ekleyin; 3D sayfa kıvrımı, karanlık tema ve sıcak okuma ışığıyla rahatça okuyun.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
                height: 1.45,
              ),
              textAlign: TextAlign.center,
            ),
            if (!favoritesOnly) ...[
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onImportTap,
                icon: const Icon(Icons.add_rounded),
                label: const Text('PDF Kitap Ekle'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NoResultsState extends StatelessWidget {
  const _NoResultsState({required this.favoritesOnly});

  final bool favoritesOnly;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off_rounded, size: 42, color: colors.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(
              favoritesOnly
                  ? 'Bu filtreyle eşleşen favori kitap yok.'
                  : 'Aramanızla eşleşen kitap bulunamadı.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ContinueReadingCard extends StatelessWidget {
  const _ContinueReadingCard({
    required this.book,
    required this.onTap,
  });

  final Book book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final coverPath = book.coverPath;
    final hasCover = coverPath != null && File(coverPath).existsSync();

    return Material(
      color: colors.primaryContainer.withValues(alpha: 0.48),
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              _BookCoverImage(
                coverPath: hasCover ? coverPath : null,
                title: book.title,
                width: 68,
                height: 100,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.isFinished ? 'TEKRAR OKU' : 'OKUMAYA DEVAM ET',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      book.title,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      book.isFinished
                          ? 'Tamamlandı • ${book.totalPages} sayfa'
                          : 'Sayfa ${book.clampedPage}/${book.totalPages} • ${book.remainingPages} sayfa kaldı',
                      style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: book.progress,
                        minHeight: 6,
                        backgroundColor: colors.surface.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.play_circle_fill_rounded, color: colors.primary, size: 34),
            ],
          ),
        ),
      ),
    );
  }
}

class _BookGridCard extends StatelessWidget {
  const _BookGridCard({
    required this.book,
    required this.onTap,
    required this.onMoreTap,
  });

  final Book book;
  final VoidCallback onTap;
  final VoidCallback onMoreTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final coverPath = book.coverPath;
    final hasCover = coverPath != null && File(coverPath).existsSync();

    return InkWell(
      onTap: onTap,
      onLongPress: onMoreTap,
      borderRadius: BorderRadius.circular(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                _BookCoverImage(
                  coverPath: hasCover ? coverPath : null,
                  title: book.title,
                  progress: book.progress,
                ),
                if (book.isFavorite)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.52),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 13),
                    ),
                  ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: Material(
                    color: Colors.black.withValues(alpha: 0.42),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onMoreTap,
                      child: const Padding(
                        padding: EdgeInsets.all(5),
                        child: Icon(Icons.more_vert_rounded, color: Colors.white, size: 16),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            book.title,
            style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            book.author.isNotEmpty
                ? book.author
                : (book.totalPages > 0 ? '%${book.progressPercent} • ${book.totalPages} syf.' : 'PDF'),
            style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _BookListTile extends StatelessWidget {
  const _BookListTile({
    required this.book,
    required this.onTap,
    required this.onMoreTap,
  });

  final Book book;
  final VoidCallback onTap;
  final VoidCallback onMoreTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final coverPath = book.coverPath;
    final hasCover = coverPath != null && File(coverPath).existsSync();

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        onLongPress: onMoreTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _BookCoverImage(
                coverPath: hasCover ? coverPath : null,
                title: book.title,
                width: 52,
                height: 76,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            book.title,
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (book.isFavorite)
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Icon(Icons.favorite_rounded, size: 15, color: colors.primary),
                          ),
                      ],
                    ),
                    if (book.author.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        book.author,
                        style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: book.progress,
                        minHeight: 4,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Sayfa ${book.clampedPage}/${book.totalPages} • %${book.progressPercent} • ${formatReadingDuration(book.readingSeconds)}',
                      style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.more_vert_rounded),
                onPressed: onMoreTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BookCoverImage extends StatelessWidget {
  const _BookCoverImage({
    required this.coverPath,
    required this.title,
    this.width,
    this.height,
    this.progress,
  });

  final String? coverPath;
  final String title;
  final double? width;
  final double? height;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final path = coverPath;

    final cover = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (path != null)
            Image.file(
              File(path),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _PlaceholderCover(title: title),
            )
          else
            _PlaceholderCover(title: title),
          // Sol kenarda hafif kitap sırtı derinliği
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 8,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.black.withValues(alpha: 0.22),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          if (progress != null && progress! > 0)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 4,
                backgroundColor: Colors.black.withValues(alpha: 0.25),
              ),
            ),
        ],
      ),
    );
    return cover;
  }
}

class _PlaceholderCover extends StatelessWidget {
  const _PlaceholderCover({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 92 || constraints.maxWidth < 60;
        final showTitle = constraints.maxHeight >= 104 && constraints.maxWidth >= 68;
        return Container(
          padding: EdgeInsets.all(compact ? 6 : 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                colors.primaryContainer,
                colors.secondaryContainer,
              ],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.menu_book_rounded,
                color: colors.onPrimaryContainer,
                size: compact ? 22 : 28,
              ),
              if (showTitle) ...[
                const SizedBox(height: 6),
                Flexible(
                  child: Text(
                    title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: colors.onPrimaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
