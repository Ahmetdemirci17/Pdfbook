import 'package:flutter_test/flutter_test.dart';
import 'package:pdfbook/models/reader_settings.dart';
import 'package:pdfbook/theme/reading_light_engine.dart';

void main() {
  group('ReadingLightEngine', () {
    test('all color modes return valid 20-element finite matrices when defined', () {
      for (final mode in ReadingColorMode.values) {
        final spec = ReadingLightEngine.specFor(mode);
        expect(spec.mode, mode);
        final matrix = spec.colorMatrix;
        if (mode == ReadingColorMode.day) {
          expect(matrix, isNull);
        } else {
          expect(matrix, isNotNull);
          expect(matrix!.length, 20);
          for (final value in matrix) {
            expect(value.isFinite, isTrue);
          }
        }
      }
    });

    test('dark mode maps white to soft charcoal and black to warm off-white', () {
      final matrix = ReadingLightEngine.specFor(ReadingColorMode.dark).colorMatrix!;
      final bg = ReadingLightEngine.applyMatrix(matrix, 255, 255, 255);
      final fg = ReadingLightEngine.applyMatrix(matrix, 0, 0, 0);

      expect(bg.$1, inInclusiveRange(20, 35));
      expect(bg.$2, inInclusiveRange(20, 35));
      expect(bg.$3, inInclusiveRange(20, 35));
      expect(fg.$1, greaterThan(200));
      expect(fg.$2, greaterThan(200));
      expect(fg.$3, greaterThan(190));
    });

    test('amoled mode maps white to true black OLED background', () {
      final matrix = ReadingLightEngine.specFor(ReadingColorMode.amoled).colorMatrix!;
      final bg = ReadingLightEngine.applyMatrix(matrix, 255, 255, 255);
      final fg = ReadingLightEngine.applyMatrix(matrix, 0, 0, 0);

      expect(bg, (0, 0, 0));
      expect(fg.$1, inInclusiveRange(190, 220));
      expect(fg.$2, inInclusiveRange(190, 220));
      expect(fg.$3, inInclusiveRange(180, 210));
    });

    test('nightLightMatrix attenuates blue channel while preserving pure black', () {
      final matrix = ReadingLightEngine.nightLightMatrix(1.0);
      expect(matrix.length, 20);

      final black = ReadingLightEngine.applyMatrix(matrix, 0, 0, 0);
      expect(black, (0, 0, 0));

      final white = ReadingLightEngine.applyMatrix(matrix, 255, 255, 255);
      expect(white.$1, 255);
      expect(white.$2, lessThan(white.$1));
      expect(white.$3, lessThan(white.$2));
    });

    test('isNightTime respects 20:00-07:00 schedule boundaries', () {
      expect(ReaderSettings.isNightTime(DateTime(2026, 12, 23, 19, 59)), isFalse);
      expect(ReaderSettings.isNightTime(DateTime(2026, 12, 23, 20, 0)), isTrue);
      expect(ReaderSettings.isNightTime(DateTime(2026, 12, 23, 2, 30)), isTrue);
      expect(ReaderSettings.isNightTime(DateTime(2026, 12, 23, 6, 59)), isTrue);
      expect(ReaderSettings.isNightTime(DateTime(2026, 12, 23, 7, 0)), isFalse);
    });
  });
}
