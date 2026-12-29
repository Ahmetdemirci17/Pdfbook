import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../data/database_helper.dart';
import '../models/daily_reading_stat.dart';

/// Günlük okuma süresi, okunan sayfa sayısı, seri (streak) ve grafik verilerini yönetir.
class ReadingStatsController extends ChangeNotifier {
  ReadingStatsController({
    DatabaseHelper? database,
    List<DailyReadingStat>? initialStats,
    DateTime Function()? clock,
  })  : _db = database ?? DatabaseHelper.instance,
        _clock = clock ?? DateTime.now,
        _persistToDb = initialStats == null || database != null {
    if (initialStats != null) {
      for (final stat in initialStats) {
        _statsByDate[stat.dateKey] = stat;
      }
    }
  }

  final DatabaseHelper _db;
  final DateTime Function() _clock;
  final bool _persistToDb;

  final Map<String, DailyReadingStat> _statsByDate = <String, DailyReadingStat>{};
  final Map<String, Set<int>> _countedPagesByDateBook = <String, Set<int>>{};
  bool _isLoading = false;

  bool get isLoading => _isLoading;

  String _dateBookKey(String dateKey, int bookId) => '$dateKey::$bookId';

  List<DailyReadingStat> get allStats {
    final items = _statsByDate.values.toList()
      ..sort((a, b) => a.dateKey.compareTo(b.dateKey));
    return List.unmodifiable(items);
  }

  DailyReadingStat statForDate(DateTime date) {
    final key = DailyReadingStat.formatDateKey(date);
    return _statsByDate[key] ??
        DailyReadingStat(dateKey: key, updatedAt: date);
  }

  Future<void> loadStats() async {
    if (!_persistToDb) return;
    _isLoading = true;
    notifyListeners();
    try {
      final rows = await _db.getAllDailyStats();
      _statsByDate.clear();
      for (final row in rows) {
        _statsByDate[row.dateKey] = row;
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Belirtilen kitap için bugün (veya verilen günde) okunmuş sayılan tekil sayfaları döner.
  Future<Set<int>> getCountedPagesForBook({
    required int bookId,
    DateTime? at,
  }) async {
    final dateKey = DailyReadingStat.formatDateKey(at ?? _clock());
    final cacheKey = _dateBookKey(dateKey, bookId);
    final cached = _countedPagesByDateBook.putIfAbsent(cacheKey, () => <int>{});
    if (_persistToDb) {
      final persisted = await _db.getCountedPagesForBookOnDate(
        bookId: bookId,
        dateKey: dateKey,
      );
      cached.addAll(persisted);
    }
    return Set<int>.unmodifiable(cached);
  }

  /// Kalış süresi eşiğini aşan bir sayfayı aynı gün ve kitap için yalnızca 1 kez kaydeder.
  Future<bool> recordQualifiedPage({
    required int bookId,
    required int pageNumber,
    DateTime? at,
  }) async {
    if (pageNumber <= 0) return false;
    final now = at ?? _clock();
    final dateKey = DailyReadingStat.formatDateKey(now);
    final cacheKey = _dateBookKey(dateKey, bookId);
    final set = _countedPagesByDateBook.putIfAbsent(cacheKey, () => <int>{});
    if (set.contains(pageNumber)) return false;

    if (_persistToDb) {
      final inserted = await _db.recordQualifiedPageRead(
        dateKey: dateKey,
        bookId: bookId,
        pageNumber: pageNumber,
        timestamp: now,
      );
      set.add(pageNumber);
      if (!inserted) return false;
    } else {
      set.add(pageNumber);
    }

    final existing = _statsByDate[dateKey];
    _statsByDate[dateKey] = DailyReadingStat(
      dateKey: dateKey,
      readingSeconds: existing?.readingSeconds ?? 0,
      pagesRead: (existing?.pagesRead ?? 0) + 1,
      updatedAt: now,
    );
    notifyListeners();
    return true;
  }

  /// Belirtilen güne (varsayılan: bugün) okuma süresi ve benzersiz sayfa ekler.
  Future<void> recordReading({
    int addedSeconds = 0,
    int addedPages = 0,
    DateTime? at,
  }) async {
    final safeSeconds = addedSeconds > 0 ? addedSeconds : 0;
    final safePages = addedPages > 0 ? addedPages : 0;
    if (safeSeconds == 0 && safePages == 0) return;

    final now = at ?? _clock();
    final key = DailyReadingStat.formatDateKey(now);
    final existing = _statsByDate[key];
    final updated = DailyReadingStat(
      dateKey: key,
      readingSeconds: (existing?.readingSeconds ?? 0) + safeSeconds,
      pagesRead: (existing?.pagesRead ?? 0) + safePages,
      updatedAt: now,
    );
    _statsByDate[key] = updated;
    notifyListeners();

    if (_persistToDb) {
      await _db.recordDailyReading(
        dateKey: key,
        addedSeconds: safeSeconds,
        addedPages: safePages,
        timestamp: now,
      );
    }
  }

  /// Boşluksuz son 7 ve 30 günlük serileri, hedef oranını ve serileri hesaplar.
  ReadingOverviewSummary summary({required int dailyPageGoal}) {
    final now = _clock();
    final todayUtc = DateTime.utc(now.year, now.month, now.day);
    final todayKey = DailyReadingStat.formatDateKey(todayUtc);
    final todayStat = _statsByDate[todayKey];

    List<DailyReadingStat> buildSeries(int days) {
      final result = <DailyReadingStat>[];
      for (var i = days - 1; i >= 0; i--) {
        final d = todayUtc.subtract(Duration(days: i));
        final key = DailyReadingStat.formatDateKey(d);
        result.add(
          _statsByDate[key] ?? DailyReadingStat(dateKey: key, updatedAt: d),
        );
      }
      return result;
    }

    final last7 = buildSeries(7);
    final last30 = buildSeries(30);
    final weeklySeconds = last7.fold<int>(0, (acc, s) => acc + s.readingSeconds);
    final weeklyPages = last7.fold<int>(0, (acc, s) => acc + s.pagesRead);

    return ReadingOverviewSummary(
      todayPages: todayStat?.pagesRead ?? 0,
      todaySeconds: todayStat?.readingSeconds ?? 0,
      dailyPageGoal: dailyPageGoal,
      currentStreakDays: _calculateCurrentStreak(todayUtc),
      longestStreakDays: _calculateLongestStreak(),
      weeklySeconds: weeklySeconds,
      weeklyPages: weeklyPages,
      last7Days: last7,
      last30Days: last30,
    );
  }

  int _calculateCurrentStreak(DateTime todayUtc) {
    final todayKey = DailyReadingStat.formatDateKey(todayUtc);
    final yesterdayUtc = todayUtc.subtract(const Duration(days: 1));
    final yesterdayKey = DailyReadingStat.formatDateKey(yesterdayUtc);

    DateTime? cursor;
    if (_statsByDate[todayKey]?.hasActivity == true) {
      cursor = todayUtc;
    } else if (_statsByDate[yesterdayKey]?.hasActivity == true) {
      cursor = yesterdayUtc;
    } else {
      return 0;
    }

    var streak = 0;
    while (true) {
      final key = DailyReadingStat.formatDateKey(cursor!);
      if (_statsByDate[key]?.hasActivity == true) {
        streak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }

  int _calculateLongestStreak() {
    final activeDates = _statsByDate.values
        .where((s) => s.hasActivity)
        .map((s) => s.utcCalendarDate)
        .toSet()
        .toList()
      ..sort();

    if (activeDates.isEmpty) return 0;

    var longest = 1;
    var current = 1;
    for (var i = 1; i < activeDates.length; i++) {
      final diffDays = activeDates[i].difference(activeDates[i - 1]).inDays;
      if (diffDays == 1) {
        current++;
        longest = math.max(longest, current);
      } else if (diffDays > 1) {
        current = 1;
      }
    }
    return longest;
  }
}
