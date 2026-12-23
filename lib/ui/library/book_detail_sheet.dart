import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../controllers/library_controller.dart';
import '../../models/book.dart';
import '../widgets/formatters.dart';

/// Kitap bilgilerini düzenleme, favoriye ekleme, istatistik görme ve silme alt sayfası.
class BookDetailSheet extends StatefulWidget {
  const BookDetailSheet({
    super.key,
    required this.book,
    required this.libraryController,
    required this.onOpenBook,
  });

  final Book book;
  final LibraryController libraryController;
  final VoidCallback onOpenBook;

  @override
  State<BookDetailSheet> createState() => _BookDetailSheetState();
}

class _BookDetailSheetState extends State<BookDetailSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _authorController;
  late bool _isFavorite;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.book.title);
    _authorController = TextEditingController(text: widget.book.author);
    _isFavorite = widget.book.isFavorite;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    super.dispose();
  }

  Future<void> _saveMeta() async {
    await widget.libraryController.updateBookMeta(
      widget.book,
      title: _titleController.text,
      author: _authorController.text,
    );
    if (!mounted) return;
    setState(() => _isEditing = false);
    Navigator.of(context).pop();
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kitabı Kütüphaneden Kaldır'),
        content: Text(
          '"${widget.book.title}" kitabı, yerel kopyası ve tüm yer imleriyle birlikte silinecek. Emin misiniz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.libraryController.deleteBook(widget.book);
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final coverPath = widget.book.coverPath;
    final hasCover = coverPath != null && File(coverPath).existsSync();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 12,
          bottom: 20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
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
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: 68,
                      height: 98,
                      child: hasCover
                          ? Image.file(File(coverPath), fit: BoxFit.cover)
                          : Container(
                              color: colors.primaryContainer,
                              child: Icon(Icons.menu_book_rounded, color: colors.onPrimaryContainer),
                            ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.book.title,
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (widget.book.author.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            widget.book.author,
                            style: theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _StatPill(
                              icon: Icons.auto_stories_outlined,
                              label: 'Sayfa ${widget.book.clampedPage}/${widget.book.totalPages}',
                            ),
                            _StatPill(
                              icon: Icons.pie_chart_outline_rounded,
                              label: '%${widget.book.progressPercent}',
                            ),
                            _StatPill(
                              icon: Icons.schedule_rounded,
                              label: formatReadingDuration(widget.book.readingSeconds),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (_isEditing) ...[
                TextField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Kitap Adı',
                    prefixIcon: Icon(Icons.title_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _authorController,
                  decoration: const InputDecoration(
                    labelText: 'Yazar (isteğe bağlı)',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _isEditing = false),
                        child: const Text('Vazgeç'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: _saveMeta,
                        child: const Text('Kaydet'),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onOpenBook();
                    },
                    icon: const Icon(Icons.menu_book_rounded),
                    label: Text(widget.book.isInProgress ? 'Okumaya Devam Et' : 'Kitabı Aç'),
                  ),
                ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: Icon(
                    _isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: _isFavorite ? colors.primary : null,
                  ),
                  title: Text(_isFavorite ? 'Favorilerden Çıkar' : 'Favorilere Ekle'),
                  onTap: () async {
                    setState(() => _isFavorite = !_isFavorite);
                    await widget.libraryController.toggleFavorite(widget.book);
                  },
                ),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: const Icon(Icons.edit_outlined),
                  title: const Text('Bilgileri Düzenle'),
                  onTap: () => setState(() => _isEditing = true),
                ),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: Icon(Icons.delete_outline_rounded, color: colors.error),
                  title: Text(
                    'Kütüphaneden Sil',
                    style: TextStyle(color: colors.error),
                  ),
                  onTap: _confirmDelete,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: colors.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
