import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/daily_reading_stat.dart';
import '../../theme/app_theme.dart';
import 'formatters.dart';

/// 7 Gün / 30 Gün ve Süre (dk) / Sayfa geçişli etkileşimli okuma zamanı grafiği.
class ReadingTimeChartCard extends StatefulWidget {
  const ReadingTimeChartCard({
    super.key,
    required this.summary,
    this.compact = false,
    this.onSeeDetailsTap,
  });

  final ReadingOverviewSummary summary;
  final bool compact;
  final VoidCallback? onSeeDetailsTap;

  @override
  State<ReadingTimeChartCard> createState() => _ReadingTimeChartCardState();
}

class _ReadingTimeChartCardState extends State<ReadingTimeChartCard> {
  bool _is30Days = false;
  bool _showPages = false;
  int? _selectedIndex;

  List<DailyReadingStat> get _activeSeries =>
      _is30Days ? widget.summary.last30Days : widget.summary.last7Days;

  int get _effectiveSelectedIndex {
    final series = _activeSeries;
    if (series.isEmpty) return 0;
    final idx = _selectedIndex;
    if (idx == null || idx < 0 || idx >= series.length) {
      return series.length - 1;
    }
    return idx;
  }

  void _selectByPosition(double localX, double width) {
    final series = _activeSeries;
    if (series.isEmpty || width <= 0) return;
    final ratio = (localX / width).clamp(0.0, 0.9999);
    final idx = (ratio * series.length).floor();
    if (idx != _selectedIndex) {
      setState(() => _selectedIndex = idx);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final brightness = theme.brightness;
    final series = _activeSeries;
    final selectedIdx = _effectiveSelectedIndex;
    final selectedStat = series.isNotEmpty ? series[selectedIdx] : null;
    final isTodaySelected = series.isNotEmpty && selectedIdx == series.length - 1;

    final totalSeconds = series.fold<int>(0, (acc, s) => acc + s.readingSeconds);
    final totalPages = series.fold<int>(0, (acc, s) => acc + s.pagesRead);
    final avgValue = series.isEmpty
        ? 0.0
        : (_showPages
            ? totalPages / series.length
            : (totalSeconds / 60.0) / series.length);

    final trackColor = AppTheme.secondarySurface(brightness);
    final borderColor = AppTheme.subtleBorder(brightness);
    final goldColor = AppTheme.goldColor(brightness);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Okuma Zamanı Grafiği',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _showPages
                            ? 'Toplam $totalPages syf • Ort. ${avgValue.round()} syf/gün'
                            : 'Toplam ${formatMinutesShort(totalSeconds)} • Ort. ${avgValue.round()} dk/gün',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.compact && widget.onSeeDetailsTap != null)
                  TextButton(
                    onPressed: widget.onSeeDetailsTap,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text('Detay →'),
                  )
                else if (!widget.compact)
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: trackColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _RangeButton(
                          label: '7G',
                          selected: !_is30Days,
                          onTap: () => setState(() {
                            _is30Days = false;
                            _selectedIndex = null;
                          }),
                        ),
                        _RangeButton(
                          label: '30G',
                          selected: _is30Days,
                          onTap: () => setState(() {
                            _is30Days = true;
                            _selectedIndex = null;
                          }),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Seçili gün detayı & Süre/Sayfa geçişi
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: trackColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      selectedStat == null
                          ? 'Henüz okuma verisi yok'
                          : '${isTodaySelected ? 'Bugün' : (_is30Days ? formatTurkishShortDate(selectedStat.date) : fullTurkishWeekday(selectedStat.date))}: '
                              '${formatMinutesShort(selectedStat.readingSeconds)} · ${selectedStat.pagesRead} syf',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setState(() => _showPages = !_showPages),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: theme.cardTheme.color ?? colors.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: borderColor),
                      ),
                      child: Text(
                        _showPages ? 'Sayfa' : 'Süre',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Grafik çizim alanı
            SizedBox(
              height: widget.compact ? 148 : 180,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) =>
                        _selectByPosition(d.localPosition.dx, constraints.maxWidth),
                    onHorizontalDragUpdate: (d) =>
                        _selectByPosition(d.localPosition.dx, constraints.maxWidth),
                    child: CustomPaint(
                      size: Size(constraints.maxWidth, constraints.maxHeight),
                      painter: _BarChartPainter(
                        series: series,
                        selectedIndex: selectedIdx,
                        showPages: _showPages,
                        is30Days: _is30Days,
                        referenceValue:
                            _showPages ? widget.summary.dailyPageGoal.toDouble() : avgValue,
                        referenceLabel: _showPages
                            ? 'Hedef ${widget.summary.dailyPageGoal}'
                            : 'Ort.',
                        activeColor: colors.primary,
                        inactiveColor: colors.primaryContainer,
                        gridColor: borderColor,
                        referenceColor: goldColor,
                        labelColor: colors.onSurfaceVariant,
                      ),
                    ),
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

class _RangeButton extends StatelessWidget {
  const _RangeButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? (theme.cardTheme.color ?? colors.surface) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: selected ? colors.onSurface : colors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _BarChartPainter extends CustomPainter {
  const _BarChartPainter({
    required this.series,
    required this.selectedIndex,
    required this.showPages,
    required this.is30Days,
    required this.referenceValue,
    required this.referenceLabel,
    required this.activeColor,
    required this.inactiveColor,
    required this.gridColor,
    required this.referenceColor,
    required this.labelColor,
  });

  final List<DailyReadingStat> series;
  final int selectedIndex;
  final bool showPages;
  final bool is30Days;
  final double referenceValue;
  final String referenceLabel;
  final Color activeColor;
  final Color inactiveColor;
  final Color gridColor;
  final Color referenceColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (series.isEmpty) return;

    const topPad = 18.0;
    const bottomPad = 24.0;
    final chartHeight = size.height - topPad - bottomPad;
    final baseY = size.height - bottomPad;

    double valueOf(DailyReadingStat s) =>
        showPages ? s.pagesRead.toDouble() : s.readingMinutesExact;

    var maxVal = referenceValue;
    for (final s in series) {
      maxVal = math.max(maxVal, valueOf(s));
    }
    maxVal = math.max(maxVal * 1.15, showPages ? 10.0 : 15.0);

    // Yatay ince ızgara çizgileri
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.7)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, baseY), Offset(size.width, baseY), gridPaint);
    canvas.drawLine(
      Offset(0, topPad + chartHeight * 0.5),
      Offset(size.width, topPad + chartHeight * 0.5),
      gridPaint..color = gridColor.withValues(alpha: 0.45),
    );

    // Kesikli ortalama veya hedef referans çizgisi
    if (referenceValue > 0.1) {
      final refY =
          (baseY - (referenceValue / maxVal) * chartHeight).clamp(topPad, baseY - 2);
      final dashPaint = Paint()
        ..color = referenceColor.withValues(alpha: 0.85)
        ..strokeWidth = 1.4;
      const dashW = 5.0;
      const gapW = 4.0;
      var x = 0.0;
      while (x < size.width) {
        canvas.drawLine(
          Offset(x, refY),
          Offset(math.min(x + dashW, size.width), refY),
          dashPaint,
        );
        x += dashW + gapW;
      }

      final refSpan = TextPainter(
        text: TextSpan(
          text: referenceLabel,
          style: TextStyle(
            color: referenceColor,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      refSpan.paint(
        canvas,
        Offset(size.width - refSpan.width, math.max(0, refY - refSpan.height - 2)),
      );
    }

    // Çubuklar
    final slotWidth = size.width / series.length;
    final barWidth = is30Days
        ? math.max(3.5, slotWidth * 0.62)
        : math.min(28.0, slotWidth * 0.56);

    for (var i = 0; i < series.length; i++) {
      final stat = series[i];
      final val = valueOf(stat);
      final isSelected = i == selectedIndex;
      final normalized = (val / maxVal).clamp(0.0, 1.0);
      final barHeight = val <= 0 ? 4.0 : math.max(8.0, normalized * chartHeight);
      final cx = slotWidth * i + slotWidth / 2;
      final left = cx - barWidth / 2;
      final top = baseY - barHeight;

      final rrect = RRect.fromRectAndCorners(
        Rect.fromLTWH(left, top, barWidth, barHeight),
        topLeft: Radius.circular(is30Days ? 3 : 8),
        topRight: Radius.circular(is30Days ? 3 : 8),
      );

      final paint = Paint()
        ..color = isSelected
            ? activeColor
            : (val <= 0 ? gridColor.withValues(alpha: 0.7) : inactiveColor);
      canvas.drawRRect(rrect, paint);

      // X ekseni etiketleri
      final bool drawLabel = is30Days
          ? (i == 0 || i == 7 || i == 14 || i == 21 || i == series.length - 1)
          : true;
      if (drawLabel) {
        final label = is30Days
            ? (i == series.length - 1 ? 'Bugün' : formatTurkishShortDate(stat.date))
            : (i == series.length - 1 ? 'Bugün' : shortTurkishWeekday(stat.date));
        final tp = TextPainter(
          text: TextSpan(
            text: label,
            style: TextStyle(
              color: isSelected ? activeColor : labelColor,
              fontSize: 10.5,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final labelX = (cx - tp.width / 2).clamp(0.0, size.width - tp.width);
        tp.paint(canvas, Offset(labelX, baseY + 6));
      }
    }
  }

  @override
  bool shouldRepaint(_BarChartPainter oldDelegate) {
    return oldDelegate.series != series ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.showPages != showPages ||
        oldDelegate.is30Days != is30Days ||
        oldDelegate.referenceValue != referenceValue ||
        oldDelegate.activeColor != activeColor;
  }
}
