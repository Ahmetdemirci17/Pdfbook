import 'package:flutter_test/flutter_test.dart';
import 'package:pdfbook/controllers/page_read_tracker.dart';
import 'package:pdfbook/controllers/reading_stats_controller.dart';

void main() {
  group('PageReadTracker', () {
    test('ignores quick peeks, accidental flips, and rapid skimming under dwell threshold', () {
      var now = DateTime(2026, 12, 29, 20, 0, 0);
      final counted = <(int, String)>[];

      final tracker = PageReadTracker(
        minDwellSeconds: 10,
        clock: () => now,
        enableLiveTimer: false,
        onPageQualified: (page, dateKey) => counted.add((page, dateKey)),
      );

      // Sayfa 10'da 2 saniye durup yanlışlıkla 11'e geç, 1.5 sn sonra 10'a dön
      tracker.enterPage(10);
      now = now.add(const Duration(seconds: 2));
      tracker.enterPage(11);
      now = now.add(const Duration(milliseconds: 1500));
      tracker.enterPage(10);
      now = now.add(const Duration(seconds: 2));

      // Hızlı tarama: 12 -> 13 -> 14 -> 15 (her biri 2 sn)
      for (final p in [12, 13, 14, 15]) {
        tracker.enterPage(p);
        now = now.add(const Duration(seconds: 2));
      }
      tracker.dispose();

      expect(counted, isEmpty);
    });

    test('counts page once after active dwell threshold and accumulates across short peek', () {
      var now = DateTime(2026, 12, 29, 20, 0, 0);
      final counted = <int>[];

      final tracker = PageReadTracker(
        minDwellSeconds: 10,
        clock: () => now,
        enableLiveTimer: false,
        onPageQualified: (page, _) => counted.add(page),
      );

      // Sayfa 10'da 6 sn oku
      tracker.enterPage(10);
      now = now.add(const Duration(seconds: 6));

      // Sayfa 11'e 2 sn göz at (sayılmamalı)
      tracker.enterPage(11);
      now = now.add(const Duration(seconds: 2));
      expect(counted, isEmpty);

      // Sayfa 10'a geri dönüp 4 sn daha oku -> toplam 10 sn -> sayılmalı!
      tracker.enterPage(10);
      now = now.add(const Duration(seconds: 4));
      tracker.tick();
      expect(counted, [10]);

      // Aynı sayfada 20 sn daha kalsa bile ikinci kez sayılmamalı
      now = now.add(const Duration(seconds: 20));
      tracker.tick();
      expect(counted, [10]);

      // Şimdi sayfa 11'e geçip kalan 8 sn'yi tamamla -> sayfa 11 sayılmalı
      tracker.enterPage(11);
      now = now.add(const Duration(seconds: 8));
      tracker.tick();
      expect(counted, [10, 11]);

      tracker.dispose();
    });

    test('does not count background time while paused', () {
      var now = DateTime(2026, 12, 29, 20, 0, 0);
      final counted = <int>[];

      final tracker = PageReadTracker(
        minDwellSeconds: 10,
        clock: () => now,
        enableLiveTimer: false,
        onPageQualified: (page, _) => counted.add(page),
      );

      tracker.enterPage(5);
      now = now.add(const Duration(seconds: 4));
      tracker.pause();

      // Arka planda 5 dakika bekle: sayılmamalı
      now = now.add(const Duration(minutes: 5));
      tracker.resume();
      tracker.tick();
      expect(counted, isEmpty);

      // Ön planda kalan 6 saniyeyi tamamlayınca sayılmalı
      now = now.add(const Duration(seconds: 6));
      tracker.tick();
      expect(counted, [5]);

      tracker.dispose();
    });

    test('respects seeded same-day pages and resets cleanly after midnight rollover', () {
      var now = DateTime(2026, 12, 29, 23, 59, 45);
      final counted = <(int, String)>[];

      final tracker = PageReadTracker(
        minDwellSeconds: 10,
        clock: () => now,
        enableLiveTimer: false,
        onPageQualified: (page, dateKey) => counted.add((page, dateKey)),
      );
      tracker.seedCountedPages(dateKey: '2026-12-29', pages: const {1, 2, 3});

      // Bugün zaten sayılmış olan sayfa 2'de 12 sn bekle -> tekrar sayılmamalı
      tracker.enterPage(2);
      now = now.add(const Duration(seconds: 12));
      tracker.tick();
      expect(counted, isEmpty);

      // Gece yarısı geçince (2026-12-30) yeni gün başlar
      now = DateTime(2026, 12, 30, 0, 0, 5);
      tracker.enterPage(3);
      now = now.add(const Duration(seconds: 10));
      tracker.tick();
      expect(counted, [(3, '2026-12-30')]);

      tracker.dispose();
    });
  });

  group('ReadingStatsController qualified page deduplication', () {
    test('counts each (date, book, page) at most once per day', () async {
      final now = DateTime(2026, 12, 29, 21, 0);
      final stats = ReadingStatsController(
        initialStats: const [],
        clock: () => now,
      );

      expect(await stats.recordQualifiedPage(bookId: 1, pageNumber: 12), isTrue);
      expect(await stats.recordQualifiedPage(bookId: 1, pageNumber: 12), isFalse);
      expect(await stats.recordQualifiedPage(bookId: 1, pageNumber: 13), isTrue);
      // Farklı kitapta aynı sayfa numarası ayrı sayılır
      expect(await stats.recordQualifiedPage(bookId: 2, pageNumber: 12), isTrue);

      final summary = stats.summary(dailyPageGoal: 20);
      expect(summary.todayPages, 3);
      expect(await stats.getCountedPagesForBook(bookId: 1), {12, 13});
    });
  });
}
