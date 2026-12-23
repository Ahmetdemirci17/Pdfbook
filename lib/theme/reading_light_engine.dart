import 'package:material_ui/material_ui.dart';

import '../models/reader_settings.dart';

/// Bir [ReadingColorMode] için sayfa rengi, arka yüz tonu, HUD kontrastı ve renk matrisi.
class ReadingColorSpec {
  const ReadingColorSpec({
    required this.mode,
    required this.pageBackground,
    required this.pageBackColor,
    required this.swatchColor,
    required this.hudBackground,
    required this.hudForeground,
    required this.isDark,
    this.colorMatrix,
  });

  final ReadingColorMode mode;
  final Color pageBackground;
  final Color pageBackColor;
  final Color swatchColor;
  final Color hudBackground;
  final Color hudForeground;
  final bool isDark;

  /// PDF sayfasına uygulanan 5x4 (20 elemanlı) renk dönüşüm matrisi; `null` ise birim dönüşüm.
  final List<double>? colorMatrix;
}

/// PDF okuma renk modlarını, gece ışığı (mavi ışık filtresi) ve ekstra karartmayı yöneten motor.
abstract final class ReadingLightEngine {
  static const List<double> _warmPaperMatrix = [
    0.980, 0, 0, 0, 0,
    0, 0.953, 0, 0, 0,
    0, 0, 0.890, 0, 0,
    0, 0, 0, 1, 0,
  ];

  static const List<double> _sepiaMatrix = [
    0.937, 0, 0, 0, 2,
    0, 0.882, 0, 0, 2,
    0, 0, 0.769, 0, 2,
    0, 0, 0, 1, 0,
  ];

  /// Beyaz (255) -> yumuşak antrasit (27, 26, 24), Siyah (0) -> sıcak kırık beyaz (221, 217, 208).
  static const List<double> _darkMatrix = [
    -0.760, 0, 0, 0, 221,
    0, -0.750, 0, 0, 217,
    0, 0, -0.720, 0, 208,
    0, 0, 0, 1, 0,
  ];

  /// Beyaz (255) -> tam OLED siyah (0, 0, 0), Siyah (0) -> düşük parlamalı sıcak açık ton (207, 203, 194).
  static const List<double> _amoledMatrix = [
    -0.812, 0, 0, 0, 207,
    0, -0.796, 0, 0, 203,
    0, 0, -0.761, 0, 194,
    0, 0, 0, 1, 0,
  ];

  static ReadingColorSpec specFor(ReadingColorMode mode) {
    switch (mode) {
      case ReadingColorMode.day:
        return const ReadingColorSpec(
          mode: ReadingColorMode.day,
          pageBackground: Color(0xFFFFFFFF),
          pageBackColor: Color(0xFFF3EFE8),
          swatchColor: Color(0xFFFFFFFF),
          hudBackground: Color(0xEEFFFFFF),
          hudForeground: Color(0xFF1F1F22),
          isDark: false,
        );
      case ReadingColorMode.warmPaper:
        return const ReadingColorSpec(
          mode: ReadingColorMode.warmPaper,
          pageBackground: Color(0xFFFAF3E3),
          pageBackColor: Color(0xFFECE2CD),
          swatchColor: Color(0xFFFAF3E3),
          hudBackground: Color(0xF0F6EDDA),
          hudForeground: Color(0xFF2B2620),
          isDark: false,
          colorMatrix: _warmPaperMatrix,
        );
      case ReadingColorMode.sepia:
        return const ReadingColorSpec(
          mode: ReadingColorMode.sepia,
          pageBackground: Color(0xFFEFE1C4),
          pageBackColor: Color(0xFFDFCFAF),
          swatchColor: Color(0xFFEFE1C4),
          hudBackground: Color(0xF2E8D7B4),
          hudForeground: Color(0xFF332618),
          isDark: false,
          colorMatrix: _sepiaMatrix,
        );
      case ReadingColorMode.dark:
        return const ReadingColorSpec(
          mode: ReadingColorMode.dark,
          pageBackground: Color(0xFF1B1A18),
          pageBackColor: Color(0xFF262421),
          swatchColor: Color(0xFF1B1C20),
          hudBackground: Color(0xEB1E1F24),
          hudForeground: Color(0xFFE6E2DA),
          isDark: true,
          colorMatrix: _darkMatrix,
        );
      case ReadingColorMode.amoled:
        return const ReadingColorSpec(
          mode: ReadingColorMode.amoled,
          pageBackground: Color(0xFF000000),
          pageBackColor: Color(0xFF141414),
          swatchColor: Color(0xFF000000),
          hudBackground: Color(0xEC0B0B0D),
          hudForeground: Color(0xFFD9D5CC),
          isDark: true,
          colorMatrix: _amoledMatrix,
        );
    }
  }

  /// Mavi ışığı azaltıp OLED siyahı bozmadan (#000000 -> #000000) koruyan sıcak amber matrisi.
  static List<double> nightLightMatrix(double intensity) {
    final t = intensity.clamp(0.0, 1.0);
    final greenScale = 1.0 - (0.14 * t);
    final blueScale = 1.0 - (0.44 * t);
    return [
      1.0, 0, 0, 0, 0,
      0, greenScale, 0, 0, 0,
      0, 0, blueScale, 0, 0,
      0, 0, 0, 1.0, 0,
    ];
  }

  /// Bir 5x4 matrisi `(r, g, b)` 0..255 piksel değerine uygular (test ve doğrulama için).
  static (int r, int g, int b) applyMatrix(List<double> m, int r, int g, int b) {
    int clampByte(double v) => v.round().clamp(0, 255);
    final nr = m[0] * r + m[1] * g + m[2] * b + m[4];
    final ng = m[5] * r + m[6] * g + m[7] * b + m[9];
    final nb = m[10] * r + m[11] * g + m[12] * b + m[14];
    return (clampByte(nr), clampByte(ng), clampByte(nb));
  }
}

/// PDF içeriğine renk modu, gece ışığı (amber mavi ışık filtresi) ve ekstra karartma uygulayan sarmalayıcı.
class ReadingLightOverlay extends StatelessWidget {
  const ReadingLightOverlay({
    super.key,
    required this.colorMode,
    required this.nightLightIntensity,
    required this.extraDim,
    required this.child,
  });

  final ReadingColorMode colorMode;
  final double nightLightIntensity;
  final double extraDim;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final intensity = nightLightIntensity.clamp(0.0, 1.0);
    final dim = extraDim.clamp(0.0, 0.65);

    // Koyu ve AMOLED modlarda siyah arka planı grileştirmemek için doğrudan kanal ölçekleyen matris kullan.
    Widget content = child;
    if (intensity > 0.001) {
      content = ColorFiltered(
        colorFilter: ColorFilter.matrix(ReadingLightEngine.nightLightMatrix(intensity)),
        child: content,
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        content,
        if (intensity > 0.001 && !colorMode.isDark)
          IgnorePointer(
            child: ColoredBox(
              color: Color.fromRGBO(255, 166, 60, intensity * 0.12),
            ),
          ),
        if (dim > 0.001)
          IgnorePointer(
            child: ColoredBox(
              color: Colors.black.withValues(alpha: dim),
            ),
          ),
      ],
    );
  }
}
