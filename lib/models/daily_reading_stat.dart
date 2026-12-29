import 'dart:math' as math;

/// Bir takvim gününe ait toplam okuma süresi ve okunan sayfa sayısı.
class DailyReadingStat {
  const DailyReadingStat({
    required this.dateKey,
    this.readingSeconds = 0,
    this.pagesRead = 0,
    required this.updatedAt,
  });

  /// Yerel tarih anahtarı (`YYYY-MM-DD`).
  final String dateKey;
  final int readingSeconds;
  final int pagesRead;
  final DateTime updatedAt;

  /// `DateTime` değerini `YYYY-MM-DD` anahtarına çevirir.
  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// `YYYY-MM-DD` anahtarını yerel `DateTime` gün başlangıcına çevirir.
  static DateTime parseDateKey(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return DateTime.now();
    final y = int.tryParse(parts[0]) ?? 1970;
    final m = int.tryParse(parts[1]) ?? 1;
    final d = int.tryParse(parts[2]) ?? 1;
    return DateTime(y, m, d);
  }

  /// Yaz saati değişimlerinden etkilenmeyen UTC takvim tarihi.
  DateTime get utcCalendarDate {
    final local = parseDateKey(dateKey);
    return DateTime.utc(local.year, local.month, local.day);
  }

  DateTime get date => parseDateKey(dateKey);

  int get readingMinutes => (readingSeconds / 60).round();

  double get readingMinutesExact => readingSeconds / 60.0;

  bool get hasActivity => pagesRead > 0 || readingSeconds >= 60;

  DailyReadingStat copyWith({
    String? dateKey,
    int? readingSeconds,
    int? pagesRead,
    DateTime? updatedAt,
  }) {
    return DailyReadingStat(
      dateKey: dateKey ?? this.dateKey,
      readingSeconds: readingSeconds ?? this.readingSeconds,
      pagesRead: pagesRead ?? this.pagesRead,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'date_key': dateKey,
      'reading_seconds': readingSeconds,
      'pages_read': pagesRead,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory DailyReadingStat.fromMap(Map<String, Object?> map) {
    final updatedMs = map['updated_at'] as int?;
    return DailyReadingStat(
      dateKey: (map['date_key'] as String?) ?? formatDateKey(DateTime.now()),
      readingSeconds: (map['reading_seconds'] as int?) ?? 0,
      pagesRead: (map['pages_read'] as int?) ?? 0,
      updatedAt: updatedMs != null
          ? DateTime.fromMillisecondsSinceEpoch(updatedMs)
          : DateTime.now(),
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is DailyReadingStat &&
            other.dateKey == dateKey &&
            other.readingSeconds == readingSeconds &&
            other.pagesRead == pagesRead &&
            other.updatedAt == updatedAt);
  }

  @override
  int get hashCode => Object.hash(dateKey, readingSeconds, pagesRead, updatedAt);
}

/// Ana Sayfa ve İstatistik ekranlarında gösterilen günlük hedef, seri ve grafik özeti.
class ReadingOverviewSummary {
  const ReadingOverviewSummary({
    required this.todayPages,
    required this.todaySeconds,
    required this.dailyPageGoal,
    required this.currentStreakDays,
    required this.longestStreakDays,
    required this.weeklySeconds,
    required this.weeklyPages,
    required this.last7Days,
    required this.last30Days,
  });

  final int todayPages;
  final int todaySeconds;
  final int dailyPageGoal;
  final int currentStreakDays;
  final int longestStreakDays;
  final int weeklySeconds;
  final int weeklyPages;
  final List<DailyReadingStat> last7Days;
  final List<DailyReadingStat> last30Days;

  double get goalProgress {
    if (dailyPageGoal <= 0) return 0.0;
    return (todayPages / dailyPageGoal).clamp(0.0, 1.0);
  }

  int get goalPercent => (goalProgress * 100).round();

  bool get isGoalCompleted => dailyPageGoal > 0 && todayPages >= dailyPageGoal;

  int get remainingPagesForGoal => math.max(0, dailyPageGoal - todayPages);

  double get weeklyAverageMinutes {
    if (last7Days.isEmpty) return 0.0;
    return (weeklySeconds / 60.0) / last7Days.length;
  }

  double get weeklyAveragePages {
    if (last7Days.isEmpty) return 0.0;
    return weeklyPages / last7Days.length;
  }
}
