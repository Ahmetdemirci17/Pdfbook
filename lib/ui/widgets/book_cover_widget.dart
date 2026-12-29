import 'dart:io';

import 'package:material_ui/material_ui.dart';

class _MonochromeCoverPalette {
  const _MonochromeCoverPalette({
    required this.background,
    required this.foreground,
    required this.accent,
    required this.border,
  });

  final Color background;
  final Color foreground;
  final Color accent;
  final Color border;
}

/// 8 özgün İsviçre editoryal monokrom (siyah / grafit / mat gümüş-beyaz) cilt tasarımı.
const List<_MonochromeCoverPalette> _monochromePalettes = [
  _MonochromeCoverPalette(
    background: Color(0xFF0E0E12),
    foreground: Color(0xFFE2E2E8),
    accent: Color(0xFF9A9AA8),
    border: Color(0xFF32323C),
  ), // Mat Obsidyen
  _MonochromeCoverPalette(
    background: Color(0xFFE0E0E6),
    foreground: Color(0xFF101014),
    accent: Color(0xFF3A3A44),
    border: Color(0xFFB4B4C0),
  ), // Mat Galeri Kâğıdı
  _MonochromeCoverPalette(
    background: Color(0xFF1B1B21),
    foreground: Color(0xFFDFDFE6),
    accent: Color(0xFFA8A8B4),
    border: Color(0xFF3D3D48),
  ), // Grafit Keten
  _MonochromeCoverPalette(
    background: Color(0xFFD2D2DA),
    foreground: Color(0xFF0E0E12),
    accent: Color(0xFF2E2E36),
    border: Color(0xFFA4A4B0),
  ), // Gümüş Baskı
  _MonochromeCoverPalette(
    background: Color(0xFF25252D),
    foreground: Color(0xFFE4E4EA),
    accent: Color(0xFFB2B2BE),
    border: Color(0xFF474754),
  ), // Karbon Taş
  _MonochromeCoverPalette(
    background: Color(0xFF09090C),
    foreground: Color(0xFFDCDCE4),
    accent: Color(0xFF8C8C9A),
    border: Color(0xFF383844),
  ), // Saf Mürekkep
  _MonochromeCoverPalette(
    background: Color(0xFFC8C8D2),
    foreground: Color(0xFF101014),
    accent: Color(0xFF32323C),
    border: Color(0xFF9A9AA8),
  ), // Alüminyum Mat
  _MonochromeCoverPalette(
    background: Color(0xFF141419),
    foreground: Color(0xFFDDDDE4),
    accent: Color(0xFFA0A0AE),
    border: Color(0xFF343440),
  ), // Kömür Cilt
];

/// Gerçek PDF kapağı veya kitap adına göre deterministik monokrom editoryal cilt kapağı üretir.
class BookCoverWidget extends StatelessWidget {
  const BookCoverWidget({
    super.key,
    required this.title,
    this.author = '',
    this.coverPath,
    this.width,
    this.height,
    this.progress,
    this.borderRadius = 12,
  });

  final String title;
  final String author;
  final String? coverPath;
  final double? width;
  final double? height;
  final double? progress;
  final double borderRadius;

  static _MonochromeCoverPalette _paletteFor(String title) {
    var hash = 0;
    for (final unit in title.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return _monochromePalettes[hash % _monochromePalettes.length];
  }

  @override
  Widget build(BuildContext context) {
    final path = coverPath;
    final hasFile = path != null && path.isNotEmpty && File(path).existsSync();
    final palette = _paletteFor(title);
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: hasFile ? colors.outlineVariant : palette.border,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasFile)
            Image.file(
              File(path),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _MonochromeHardcover(
                title: title,
                author: author,
                palette: palette,
              ),
            )
          else
            _MonochromeHardcover(
              title: title,
              author: author,
              palette: palette,
            ),
          // Sol kenarda ince mimari kitap sırtı çizgisi
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 12,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.black.withValues(alpha: 0.30),
                    Colors.white.withValues(alpha: 0.10),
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
                height: 3.5,
                color: Colors.black.withValues(alpha: 0.28),
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: progress!.clamp(0.0, 1.0),
                  child: Container(
                    color: hasFile ? colors.primary : palette.foreground,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MonochromeHardcover extends StatelessWidget {
  const _MonochromeHardcover({
    required this.title,
    required this.author,
    required this.palette,
  });

  final String title;
  final String author;
  final _MonochromeCoverPalette palette;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(palette.background, Colors.white, 0.04)!,
            palette.background,
            Color.lerp(palette.background, Colors.black, 0.09)!,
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
                size: 20,
                color: palette.foreground.withValues(alpha: 0.9),
              ),
            );
          }

          return Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: showFrame
                  ? BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: palette.accent.withValues(alpha: 0.38),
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
                          width: 20,
                          height: 2,
                          color: palette.foreground.withValues(alpha: 0.85),
                        ),
                        const SizedBox(height: 8),
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.foreground,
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
                        color: palette.accent,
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
                        color: palette.accent.withValues(alpha: 0.8),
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
