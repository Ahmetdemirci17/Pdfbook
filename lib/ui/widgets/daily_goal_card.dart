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
    final successColor = AppTheme.successColor(brightness);
    final ringColor = summary.isGoalCompleted ? successColor : colors.primary;
    final trackColor = AppTheme.secondarySurface(brightness);
    final borderColor = AppTheme.subtleBorder(brightness);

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
                    color: colors.primary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: summary.currentStreakDays > 0
                        ? colors.primaryContainer
                        : trackColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        summary.currentStreakDays > 0
                            ? Icons.local_fire_department_rounded
                            : Icons.bolt_outlined,
                        size: 14,
                        color: summary.currentStreakDays > 0
                            ? colors.primary
                            : colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        summary.currentStreakDays > 0
                            ? '${summary.currentStreakDays} gün seri'
                            : 'Seri başlat',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: summary.currentStreakDays > 0
                              ? colors.primary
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
                              ? Icon(
                                  Icons.check_rounded,
                                  color: successColor,
                                  size: 32,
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
                              ? successColor
                              : colors.onSurfaceVariant,
                          fontWeight: summary.isGoalCompleted
                              ? FontWeight.w600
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
                          color: met
                              ? successColor
                              : (partial ? colors.primaryContainer : trackColor),
                          shape: BoxShape.circle,
                          border: isToday && !met
                              ? Border.all(color: colors.primary, width: 1.5)
                              : null,
                        ),
                        child: Center(
                          child: met
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: Colors.white,
                                )
                              : Text(
                                  partial ? '${stat.pagesRead}' : '·',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: partial
                                        ? colors.primary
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
                          color: isToday ? colors.primary : colors.onSurfaceVariant,
                          fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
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
