import 'dart:async';

import '../models/daily_reading_stat.dart';

/// Bir sayfanın gerçekten okunmuş sayılması için ön plan aktif kalış süresini
/// ve gün içi tekil sayfa kümesini yöneten saf Dart takip motoru.
///
/// - Kısa süreli göz atma (`< minDwellSeconds`) veya yanlışlıkla çevirmeler sayılmaz.
/// - Uygulama arka plana alındığında ([pause]) geçen süre kalışa eklenmez.
/// - Aynı gün daha önce sayılmış sayfalar tekrar sayılmaz.
class PageReadTracker {
  PageReadTracker({
    required this.onPageQualified,
    int minDwellSeconds = 10,
    Set<int>? initialCountedPages,
    String? initialDateKey,
    DateTime Function()? clock,
    this.enableLiveTimer = true,
  })  : _minDwellSeconds = minDwellSeconds.clamp(5, 30),
        _clock = clock ?? DateTime.now,
        _countedDateKey = initialDateKey ??
            DailyReadingStat.formatDateKey((clock ?? DateTime.now)()),
        _countedPagesForDay = Set<int>.from(initialCountedPages ?? const <int>{});

  final void Function(int pageNumber, String dateKey) onPageQualified;
  final DateTime Function() _clock;
  final bool enableLiveTimer;

  int _minDwellSeconds;
  String _countedDateKey;
  final Set<int> _countedPagesForDay;
  final Map<int, int> _dwellMsByPage = <int, int>{};

  int? _activePage;
  DateTime? _activeEnteredAt;
  bool _isPaused = false;
  bool _isDisposed = false;
  Timer? _liveTimer;

  int get minDwellSeconds => _minDwellSeconds;
  int get minDwellMs => _minDwellSeconds * 1000;
  int? get activePage => _activePage;
  bool get isPaused => _isPaused;
  Set<int> get countedPagesToday => Set<int>.unmodifiable(_countedPagesForDay);

  /// SQLite'tan yüklenen günün sayılmış sayfalarını mevcut kümeye birleştirir.
  void seedCountedPages({
    required String dateKey,
    required Iterable<int> pages,
  }) {
    if (_isDisposed) return;
    _ensureCurrentDate();
    if (dateKey != _countedDateKey) return;
    _countedPagesForDay.addAll(pages);
    if (_activePage != null && _countedPagesForDay.contains(_activePage)) {
      _cancelTimer();
    }
  }

  /// Kullanıcı ayarlardan sayfa sayma hassasiyetini değiştirdiğinde canlı günceller.
  void updateMinDwellSeconds(int seconds) {
    final next = seconds.clamp(5, 30);
    if (next == _minDwellSeconds) return;
    _commitActiveElapsed();
    _minDwellSeconds = next;
    _evaluateActivePage();
    if (!_isPaused) {
      _scheduleTimerForActivePage();
    }
  }

  /// Belirtilen sayfada aktif kalış takibini başlatır.
  void enterPage(int pageNumber) {
    if (_isDisposed || pageNumber <= 0) return;
    _ensureCurrentDate();

    if (_activePage == pageNumber) {
      if (!_isPaused && _activeEnteredAt == null) {
        _activeEnteredAt = _clock();
        _scheduleTimerForActivePage();
      }
      return;
    }

    // Önceki sayfada biriken süreyi kaydet ve eşiği geçtiyse hemen işle.
    _commitActiveElapsed();
    _evaluateActivePage();
    _cancelTimer();

    _activePage = pageNumber;
    if (_isPaused) {
      _activeEnteredAt = null;
      return;
    }

    _activeEnteredAt = _clock();
    _evaluateActivePage();
    _scheduleTimerForActivePage();
  }

  /// Ekran kapanınca veya uygulama arka plana geçince aktif sayacı durdurur.
  void pause() {
    if (_isDisposed || _isPaused) return;
    _commitActiveElapsed();
    _evaluateActivePage();
    _cancelTimer();
    _activeEnteredAt = null;
    _isPaused = true;
  }

  /// Uygulama ön plana dönünce aktif sayfa için kalan süreyle devam eder.
  void resume() {
    if (_isDisposed || !_isPaused) return;
    _ensureCurrentDate();
    _isPaused = false;
    if (_activePage != null) {
      _activeEnteredAt = _clock();
      _evaluateActivePage();
      _scheduleTimerForActivePage();
    }
  }

  /// Mevcut zamana kadar biriken aktif kalışı kontrol edip eşiği geçen sayfayı işler.
  void tick() {
    if (_isDisposed || _isPaused) return;
    _ensureCurrentDate();
    _commitActiveElapsed();
    _evaluateActivePage();
    _scheduleTimerForActivePage();
  }

  /// Belirli bir sayfada bu oturumda biriken aktif kalış süresini (ms) döner.
  int accumulatedDwellMs(int pageNumber) {
    var total = _dwellMsByPage[pageNumber] ?? 0;
    if (!_isPaused && _activePage == pageNumber && _activeEnteredAt != null) {
      final delta = _clock().difference(_activeEnteredAt!).inMilliseconds;
      if (delta > 0) total += delta;
    }
    return total;
  }

  void _ensureCurrentDate() {
    final today = DailyReadingStat.formatDateKey(_clock());
    if (today != _countedDateKey) {
      _countedDateKey = today;
      _countedPagesForDay.clear();
      _dwellMsByPage.clear();
    }
  }

  void _commitActiveElapsed() {
    final page = _activePage;
    final enteredAt = _activeEnteredAt;
    if (page == null || enteredAt == null) return;
    final now = _clock();
    final elapsedMs = now.difference(enteredAt).inMilliseconds;
    if (elapsedMs > 0) {
      _dwellMsByPage[page] = (_dwellMsByPage[page] ?? 0) + elapsedMs;
    }
    _activeEnteredAt = _isPaused ? null : now;
  }

  void _evaluateActivePage() {
    final page = _activePage;
    if (page == null) return;
    _ensureCurrentDate();
    if (_countedPagesForDay.contains(page)) return;
    final dwell = _dwellMsByPage[page] ?? 0;
    if (dwell >= minDwellMs) {
      _countedPagesForDay.add(page);
      _cancelTimer();
      onPageQualified(page, _countedDateKey);
    }
  }

  void _scheduleTimerForActivePage() {
    _cancelTimer();
    if (_isDisposed || _isPaused || !enableLiveTimer) return;
    final page = _activePage;
    if (page == null || _countedPagesForDay.contains(page)) return;

    final alreadyMs = _dwellMsByPage[page] ?? 0;
    final remainingMs = minDwellMs - alreadyMs;
    if (remainingMs <= 0) {
      _evaluateActivePage();
      return;
    }
    _liveTimer = Timer(Duration(milliseconds: remainingMs), tick);
  }

  void _cancelTimer() {
    _liveTimer?.cancel();
    _liveTimer = null;
  }

  void dispose() {
    if (_isDisposed) return;
    if (!_isPaused) {
      _commitActiveElapsed();
      _evaluateActivePage();
    }
    _isDisposed = true;
    _cancelTimer();
    _activeEnteredAt = null;
  }
}
