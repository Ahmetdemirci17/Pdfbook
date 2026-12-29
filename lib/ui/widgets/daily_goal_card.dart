import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/daily_reading_stat.dart';
import '../../theme/app_theme.dart';
import 'formatters.dart';

/// Günlük sayfa hedefini, animasyonlu ilerleme halkasını ve seriyi gösteren kart.
class DailyGoalCard extends StatelessWidget {
  const DailyGoalCard({
    super.key,
    required this.summary,
    required this.onEditGoal,
    this.showWeeklyDots = false,
  });

  final ReadingOverviewSummary summary;
  final VoidCallback onEditGoal;
  final bool showWeeklyDots;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final brightness = theme.brightness;
    final ringColor = colors.primary;
    final trackColor = AppTheme.secondarySurface(brightness);
    final borderColor = AppTheme.subtleBorder(brightness);
    final hasStreak = summary.currentStreakDays > 0;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'GÜNLÜK SAYFA HEDEFİ',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: hasStreak ? colors.primary : trackColor,
                    borderRadius: BorderRadius.circular(999),
                    border: hasStreak ? null : Border.all(color: borderColor, width: 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        hasStreak
                            ? Icons.local_fire_department_rounded
                            : Icons.bolt_outlined,
                        size: 14,
                        color: hasStreak
                            ? colors.onPrimary
                            : colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        hasStreak
                            ? '${summary.currentStreakDays} gün seri'
                            : 'Seri başlat',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: hasStreak
                              ? colors.onPrimary
                              : colors.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                SizedBox(
                  width: 88,
                  height: 88,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0.0, end: summary.goalProgress),
                    duration: const Duration(milliseconds: 520),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      return CustomPaint(
                        painter: _GoalRingPainter(
                          progress: value,
                          activeColor: ringColor,
                          trackColor: trackColor,
                        ),
                        child: Center(
                          child: summary.isGoalCompleted
                              ? Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: colors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.check_rounded,
                                    color: colors.onPrimary,
                                    size: 26,
                                  ),
                                )
                              : Text(
                                  '%${(value * 100).round()}',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: '${summary.todayPages}',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: colors.onSurface,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            TextSpan(
                              text: ' / ${summary.dailyPageGoal} sayfa',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        summary.isGoalCompleted
                            ? 'Harika! Günlük hedefine ulaştın.'
                            : 'Hedefe ${summary.remainingPagesForGoal} sayfa kaldı • Bugün ${formatMinutesShort(summary.todaySeconds)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: summary.isGoalCompleted
                              ? colors.onSurface
                              : colors.onSurfaceVariant,
                          fontWeight: summary.isGoalCompleted
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: onEditGoal,
                        icon: const Icon(Icons.edit_outlined, size: 15),
                        label: const Text('Hedefi Düzenle'),
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          side: BorderSide(color: borderColor),
                          textStyle: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (showWeeklyDots && summary.last7Days.isNotEmpty) ...[
              const SizedBox(height: 16),
              Divider(color: borderColor),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(summary.last7Days.length, (index) {
                  final stat = summary.last7Days[index];
                  final isToday = index == summary.last7Days.length - 1;
                  final met = summary.dailyPageGoal > 0 &&
                      stat.pagesRead >= summary.dailyPageGoal;
                  final partial = !met && stat.hasActivity;

                  return Column(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: met ? colors.primary : trackColor,
                          shape: BoxShape.circle,
                          border: met
                              ? null
                              : Border.all(
                                  color: isToday
                                      ? colors.primary
                                      : (partial ? colors.outline : borderColor),
                                  width: isToday ? 1.6 : 1,
                                ),
                        ),
                        child: Center(
                          child: met
                              ? Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: colors.onPrimary,
                                )
                              : Text(
                                  partial ? '${stat.pagesRead}' : '·',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: partial
                                        ? colors.onSurface
                                        : colors.onSurfaceVariant,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        isToday ? 'Bugün' : shortTurkishWeekday(stat.date),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isToday ? colors.onSurface : colors.onSurfaceVariant,
                          fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GoalRingPainter extends CustomPainter {
  const _GoalRingPainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
  });

  final double progress;
  final Color activeColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = 9.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - stroke) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    final clamped = progress.clamp(0.0, 1.0);
    if (clamped > 0.001) {
      final activePaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * clamped,
        false,
        activePaint,
      );
    }
  }

  @override
  bool shouldRepaint(_GoalRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.trackColor != trackColor;
  }
}
