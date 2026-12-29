import 'dart:io';

import 'package:material_ui/material_ui.dart';

class _HardcoverPalette {
  const _HardcoverPalette({
    required this.background,
    required this.accent,
  });

  final Color background;
  final Color accent;
}

const List<_HardcoverPalette> _literaryPalettes = [
  _HardcoverPalette(background: Color(0xFF2C4A3E), accent: Color(0xFFD8B476)), // Orman Yeşili
  _HardcoverPalette(background: Color(0xFF6E2E3A), accent: Color(0xFFF2C9A0)), // Bordo
  _HardcoverPalette(background: Color(0xFF263653), accent: Color(0xFFE5B887)), // Gece Laciverti
  _HardcoverPalette(background: Color(0xFF8D472B), accent: Color(0xFFF6DFC4)), // Terakota
  _HardcoverPalette(background: Color(0xFF244F5A), accent: Color(0xFFDDE3C2)), // Petrol Mavisi
  _HardcoverPalette(background: Color(0xFF7A5624), accent: Color(0xFFF3DAB0)), // Hardal Bronz
  _HardcoverPalette(background: Color(0xFF4A314D), accent: Color(0xFFE5C4D4)), // Mürdüm
  _HardcoverPalette(background: Color(0xFF465637), accent: Color(0xFFE8D7A7)), // Zeytin
];

/// Gerçek PDF kapağı veya kitap adına göre deterministik edebi cilt kapağı üretir.
class BookCoverWidget extends StatelessWidget {
  const BookCoverWidget({
    super.key,
    required this.title,
    this.author = '',
    this.coverPath,
    this.width,
    this.height,
    this.progress,
    this.borderRadius = 14,
  });

  final String title;
  final String author;
  final String? coverPath;
  final double? width;
  final double? height;
  final double? progress;
  final double borderRadius;

  static _HardcoverPalette _paletteFor(String title) {
    var hash = 0;
    for (final unit in title.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return _literaryPalettes[hash % _literaryPalettes.length];
  }

  @override
  Widget build(BuildContext context) {
    final path = coverPath;
    final hasFile = path != null && path.isNotEmpty && File(path).existsSync();
    final palette = _paletteFor(title);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasFile)
            Image.file(
              File(path),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _LiteraryHardcover(
                title: title,
                author: author,
                palette: palette,
              ),
            )
          else
            _LiteraryHardcover(
              title: title,
              author: author,
              palette: palette,
            ),
          // Sol kenarda gerçekçi kitap sırtı ışığı ve kıvrımı
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 14,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.black.withValues(alpha: 0.30),
                    Colors.white.withValues(alpha: 0.12),
                    Colors.black.withValues(alpha: 0.08),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.32, 0.62, 1.0],
                ),
              ),
            ),
          ),
          if (progress != null && progress! > 0)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                height: 4,
                color: Colors.black.withValues(alpha: 0.25),
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: progress!.clamp(0.0, 1.0),
                  child: Container(color: hasFile ? Theme.of(context).colorScheme.primary : palette.accent),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LiteraryHardcover extends StatelessWidget {
  const _LiteraryHardcover({
    required this.title,
    required this.author,
    required this.palette,
  });

  final String title;
  final String author;
  final _HardcoverPalette palette;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(palette.background, Colors.white, 0.08)!,
            palette.background,
            Color.lerp(palette.background, Colors.black, 0.16)!,
          ],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isTiny = constraints.maxHeight < 92 || constraints.maxWidth < 60;
          final showAuthor =
              author.trim().isNotEmpty && constraints.maxHeight >= 130 && constraints.maxWidth >= 88;
          final showFrame = constraints.maxHeight >= 80 && constraints.maxWidth >= 56;

          if (isTiny) {
            return Center(
              child: Icon(
                Icons.menu_book_rounded,
                size: 22,
                color: palette.accent.withValues(alpha: 0.92),
              ),
            );
          }

          return Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: showFrame
                  ? BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: palette.accent.withValues(alpha: 0.34),
                        width: 1,
                      ),
                    )
                  : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 22,
                          height: 2,
                          decoration: BoxDecoration(
                            color: palette.accent.withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFFAF6F0),
                              fontFamily: 'serif',
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              height: 1.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (showAuthor)
                    Text(
                      author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.accent.withValues(alpha: 0.88),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  else
                    Align(
                      alignment: Alignment.bottomRight,
                      child: Icon(
                        Icons.auto_stories_rounded,
                        size: 14,
                        color: palette.accent.withValues(alpha: 0.7),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
