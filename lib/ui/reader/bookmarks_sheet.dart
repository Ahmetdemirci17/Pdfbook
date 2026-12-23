import 'package:material_ui/material_ui.dart';

import '../../controllers/reader_controller.dart';

/// Yer imi ekleme, sayfa notu düzenleme ve kayıtlı yer imlerine atlama alt sayfası.
class BookmarksSheet extends StatefulWidget {
  const BookmarksSheet({
    super.key,
    required this.readerController,
    required this.onJumpToPage,
  });

  final ReaderController readerController;
  final ValueChanged<int> onJumpToPage;

  @override
  State<BookmarksSheet> createState() => _BookmarksSheetState();
}

class _BookmarksSheetState extends State<BookmarksSheet> {
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    final currentBm = widget.readerController.bookmarkForPage(
      widget.readerController.currentPage,
    );
    _noteController = TextEditingController(text: currentBm?.note ?? '');
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _saveCurrentNote() async {
    await widget.readerController.saveBookmarkNote(
      pageNumber: widget.readerController.currentPage,
      note: _noteController.text,
    );
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Sayfa ${widget.readerController.currentPage} için yer imi kaydedildi'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListenableBuilder(
      listenable: widget.readerController,
      builder: (context, _) {
        final bookmarks = widget.readerController.bookmarks;
        final currentPage = widget.readerController.currentPage;

        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 10,
              bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.72,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: colors.outlineVariant,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Text(
                    'Yer İmleri ve Notlar',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _noteController,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _saveCurrentNote(),
                          decoration: InputDecoration(
                            hintText: 'Sayfa $currentPage için kısa not…',
                            prefixIcon: const Icon(Icons.bookmark_add_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: _saveCurrentNote,
                        child: const Text('Kaydet'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (bookmarks.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(Icons.bookmarks_outlined, size: 38, color: colors.onSurfaceVariant),
                            const SizedBox(height: 10),
                            Text(
                              'Henüz yer imi eklenmemiş.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: bookmarks.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final bm = bookmarks[index];
                          final isCurrent = bm.pageNumber == currentPage;
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                            leading: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: isCurrent ? colors.primary : colors.primaryContainer,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${bm.pageNumber}',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: isCurrent ? colors.onPrimary : colors.onPrimaryContainer,
                                ),
                              ),
                            ),
                            title: Text(
                              bm.note.isNotEmpty ? bm.note : 'Sayfa ${bm.pageNumber}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: bm.note.isNotEmpty
                                ? Text('Sayfa ${bm.pageNumber}')
                                : null,
                            trailing: IconButton(
                              tooltip: 'Yer imini sil',
                              icon: const Icon(Icons.delete_outline_rounded),
                              onPressed: () => widget.readerController.removeBookmark(bm),
                            ),
                            onTap: () {
                              Navigator.of(context).pop();
                              widget.onJumpToPage(bm.pageNumber);
                            },
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
