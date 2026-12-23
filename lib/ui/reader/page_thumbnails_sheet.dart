import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../controllers/reader_controller.dart';
import '../../models/reader_settings.dart';
import '../../theme/reading_light_engine.dart';

/// Tüm PDF sayfalarını küçük resimler halinde gösteren hızlı gezinme ızgarası.
class PageThumbnailsSheet extends StatelessWidget {
  const PageThumbnailsSheet({
    super.key,
    required this.readerController,
    required this.colorMode,
    required this.onJumpToPage,
  });

  final ReaderController readerController;
  final ReadingColorMode colorMode;
  final ValueChanged<int> onJumpToPage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final cache = readerController.cache;

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.72,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colors.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Sayfalar (${readerController.totalPages})',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    'Aktif: ${readerController.currentPage}',
                    style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Expanded(
              child: cache == null
                  ? const Center(child: Text('Önizleme kullanılamıyor'))
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.68,
                      ),
                      itemCount: readerController.totalPages,
                      itemBuilder: (context, index) {
                        final pageNumber = index + 1;
                        final isCurrent = pageNumber == readerController.currentPage;
                        final isBookmarked =
                            readerController.bookmarkForPage(pageNumber) != null;

                        return _ThumbnailTile(
                          pageNumber: pageNumber,
                          isCurrent: isCurrent,
                          isBookmarked: isBookmarked,
                          colorMode: colorMode,
                          future: cache.getThumbnailBytes(pageNumber),
                          onTap: () {
                            Navigator.of(context).pop();
                            onJumpToPage(pageNumber);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThumbnailTile extends StatelessWidget {
  const _ThumbnailTile({
    required this.pageNumber,
    required this.isCurrent,
    required this.isBookmarked,
    required this.colorMode,
    required this.future,
    required this.onTap,
  });

  final int pageNumber;
  final bool isCurrent;
  final bool isBookmarked;
  final ReadingColorMode colorMode;
  final Future<Uint8List?> future;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final spec = ReadingLightEngine.specFor(colorMode);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Column(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: spec.pageBackground,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isCurrent ? colors.primary : colors.outlineVariant,
                  width: isCurrent ? 2.5 : 1,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  FutureBuilder<Uint8List?>(
                    future: future,
                    builder: (context, snapshot) {
                      final bytes = snapshot.data;
                      if (bytes == null) {
                        return Center(
                          child: snapshot.connectionState == ConnectionState.waiting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Icon(Icons.description_outlined, color: colors.onSurfaceVariant),
                        );
                      }
                      Widget img = Image.memory(bytes, fit: BoxFit.contain);
                      final matrix = spec.colorMatrix;
                      if (matrix != null) {
                        img = ColorFiltered(
                          colorFilter: ColorFilter.matrix(matrix),
                          child: img,
                        );
                      }
                      return img;
                    },
                  ),
                  if (isBookmarked)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Icon(
                        Icons.bookmark_rounded,
                        size: 18,
                        color: colors.primary,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$pageNumber',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w500,
                  color: isCurrent ? colors.primary : colors.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}
