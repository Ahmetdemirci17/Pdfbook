import 'package:flutter_test/flutter_test.dart';
import 'package:pdfbook/controllers/reading_stats_controller.dart';
import 'package:pdfbook/models/daily_reading_stat.dart';

void main() {
  group('ReadingStatsController', () {
    test('aggregates same-day reading and computes goal progress', () async {
      final now = DateTime(2026, 12, 29, 14, 0);
      final controller = ReadingStatsController(
        initialStats: const [],
        clock: () => now,
      );

      await controller.recordReading(addedSeconds: 300, addedPages: 6);
      await controller.recordReading(addedSeconds: 600, addedPages: 9);

      final summary = controller.summary(dailyPageGoal: 20);
      expect(summary.todaySeconds, 900);
      expect(summary.todayPages, 15);
      expect(summary.goalProgress, closeTo(0.75, 0.001));
      expect(summary.goalPercent, 75);
      expect(summary.remainingPagesForGoal, 5);
      expect(summary.isGoalCompleted, isFalse);

      await controller.recordReading(addedSeconds: 180, addedPages: 5);
      final completed = controller.summary(dailyPageGoal: 20);
      expect(completed.isGoalCompleted, isTrue);
      expect(completed.remainingPagesForGoal, 0);
      expect(completed.goalProgress, 1.0);
    });

    test('computes current and longest streaks and gap-filled 7/30-day series', () {
      final today = DateTime(2026, 12, 29, 18, 0);
      final controller = ReadingStatsController(
        clock: () => today,
        initialStats: [
          // Eski 4 günlük seri
          DailyReadingStat(dateKey: '2026-12-10', readingSeconds: 600, pagesRead: 10, updatedAt: today),
          DailyReadingStat(dateKey: '2026-12-11', readingSeconds: 900, pagesRead: 12, updatedAt: today),
          DailyReadingStat(dateKey: '2026-12-12', readingSeconds: 1200, pagesRead: 18, updatedAt: today),
          DailyReadingStat(dateKey: '2026-12-13', readingSeconds: 300, pagesRead: 5, updatedAt: today),
          // Aktif 2 günlük seri (dün ve önceki gün; bugün henüz boş)
          DailyReadingStat(dateKey: '2026-12-27', readingSeconds: 480, pagesRead: 8, updatedAt: today),
          DailyReadingStat(dateKey: '2026-12-28', readingSeconds: 720, pagesRead: 14, updatedAt: today),
        ],
      );

      final summary = controller.summary(dailyPageGoal: 20);
      expect(summary.currentStreakDays, 2);
      expect(summary.longestStreakDays, 4);
      expect(summary.last7Days.length, 7);
      expect(summary.last30Days.length, 30);
      expect(summary.last7Days.last.dateKey, '2026-12-29');
      expect(summary.weeklyPages, 22);
      expect(summary.weeklySeconds, 1200);
    });

    test('reports zero current streak when yesterday and today are inactive', () {
      final today = DateTime(2026, 12, 29, 12, 0);
      final controller = ReadingStatsController(
        clock: () => today,
        initialStats: [
          DailyReadingStat(dateKey: '2026-12-26', readingSeconds: 600, pagesRead: 10, updatedAt: today),
        ],
      );

      final summary = controller.summary(dailyPageGoal: 20);
      expect(summary.currentStreakDays, 0);
      expect(summary.longestStreakDays, 1);
    });

    test('DailyReadingStat toMap and fromMap round-trip accurately', () {
      final updated = DateTime(2026, 12, 29, 16, 30);
      final stat = DailyReadingStat(
        dateKey: '2026-12-29',
        readingSeconds: 1560,
        pagesRead: 22,
        updatedAt: updated,
      );
      final restored = DailyReadingStat.fromMap(stat.toMap());
      expect(restored, equals(stat));
      expect(restored.readingMinutes, 26);
      expect(restored.hasActivity, isTrue);
    });
  });
}
