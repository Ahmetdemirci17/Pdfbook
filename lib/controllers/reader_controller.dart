import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:pdfx/pdfx.dart';

import '../data/database_helper.dart';
import '../data/pdf_page_cache.dart';
import '../models/book.dart';
import '../models/bookmark.dart';
import '../models/daily_reading_stat.dart';
import 'library_controller.dart';
import 'page_read_tracker.dart';
import 'reading_stats_controller.dart';

/// Açık kitabın PDF belgesini, sayfa geçişlerini, yer imlerini, okuma süresini ve
/// aktif kalış süresine dayalı gerçek sayfa sayımını yönetir.
class ReaderController extends ChangeNotifier {
  ReaderController({
    required this.book,
    required this.libraryController,
    this.statsController,
    DatabaseHelper? database,
    int minPageReadSeconds = 10,
    DateTime Function()? clock,
  })  : _db = database ?? DatabaseHelper.instance,
        _clock = clock ?? DateTime.now,
        _currentPage = book.clampedPage {
    _pageReadTracker = PageReadTracker(
      minDwellSeconds: minPageReadSeconds,
      clock: _clock,
      onPageQualified: _handlePageQualified,
    );
  }

  final Book book;
  final LibraryController libraryController;
  final ReadingStatsController? statsController;
  final DatabaseHelper _db;
  final DateTime Function() _clock;
  late final PageReadTracker _pageReadTracker;

  PdfPageCache? _cache;
  int _totalPages = 0;
  int _currentPage;
  int? _previousJumpPage;
  List<Bookmark> _bookmarks = const [];
  bool _isLoading = true;
  String? _errorMessage;

  final Stopwatch _sessionTimer = Stopwatch();
  int _unflushedSeconds = 0;
  Timer? _autoFlushTimer;
  bool _isDisposed = false;

  PdfPageCache? get cache => _cache;
  int get totalPages => _totalPages > 0 ? _totalPages : book.totalPages;
  int get currentPage => _currentPage;
  int? get previousJumpPage => _previousJumpPage;
  List<Bookmark> get bookmarks => _bookmarks;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get minPageReadSeconds => _pageReadTracker.minDwellSeconds;

  double get progress {
    if (totalPages <= 0) return 0.0;
    return (_currentPage / totalPages).clamp(0.0, 1.0);
  }

  int get progressPercent => (progress * 100).round();

  bool get isCurrentPageBookmarked =>
      _bookmarks.any((bm) => bm.pageNumber == _currentPage);

  Bookmark? bookmarkForPage(int pageNumber) {
    for (final bm in _bookmarks) {
      if (bm.pageNumber == pageNumber) return bm;
    }
    return null;
  }

  void updateMinPageReadSeconds(int seconds) {
    _pageReadTracker.updateMinDwellSeconds(seconds);
  }

  void _handlePageQualified(int pageNumber, String dateKey) {
    final stats = statsController;
    if (stats == null) return;
    final bookId = book.id;
    if (bookId != null) {
      unawaited(
        stats.recordQualifiedPage(
          bookId: bookId,
          pageNumber: pageNumber,
          at: _clock(),
        ),
      );
    } else {
      unawaited(stats.recordReading(addedPages: 1, at: _clock()));
    }
  }

  void _startAutoFlushTimer() {
    _autoFlushTimer?.cancel();
    _autoFlushTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!_isDisposed && _sessionTimer.isRunning) {
        unawaited(flushProgress());
      }
    });
  }

  void _stopAutoFlushTimer() {
    _autoFlushTimer?.cancel();
    _autoFlushTimer = null;
  }

  Future<void> open() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final document = await PdfDocument.openFile(book.filePath);
      if (_isDisposed) {
        await document.close();
        return;
      }
      _totalPages = document.pagesCount;
      _cache = PdfPageCache(document: document);
      if (_totalPages > 0) {
        _currentPage = _currentPage.clamp(1, _totalPages);
      }
      if (book.id != null) {
        _bookmarks = await _db.getBookmarks(book.id!);
        if (statsController != null) {
          final now = _clock();
          final todayKey = DailyReadingStat.formatDateKey(now);
          final countedToday = await statsController!.getCountedPagesForBook(
            bookId: book.id!,
            at: now,
          );
          _pageReadTracker.seedCountedPages(
            dateKey: todayKey,
            pages: countedToday,
          );
        }
      }
      if (_isDisposed) return;
      _sessionTimer.start();
      _startAutoFlushTimer();
      _pageReadTracker.enterPage(_currentPage);
      await libraryController.markBookOpened(book);
    } catch (e) {
      _errorMessage = 'PDF açılamadı. Dosya silinmiş, bozuk veya şifreli olabilir.';
    } finally {
      if (!_isDisposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  void setCurrentPage(int page, {bool recordJumpHistory = false, double prefetchWidth = 1080}) {
    if (totalPages <= 0) return;
    final target = page.clamp(1, totalPages);
    if (target == _currentPage) return;

    final previous = _currentPage;
    if (recordJumpHistory && (target - previous).abs() > 1) {
      _previousJumpPage = previous;
    }
    _currentPage = target;
    // Yalnızca aktif kalış süresini başlat; anında okunan sayfa artışı yapma.
    _pageReadTracker.enterPage(target);
    _cache?.prefetchAround(target, targetWidthPx: prefetchWidth);
    notifyListeners();
    unawaited(flushProgress());
  }

  void clearJumpHistory() {
    if (_previousJumpPage == null) return;
    _previousJumpPage = null;
    notifyListeners();
  }

  void pauseSession() {
    _stopAutoFlushTimer();
    _pageReadTracker.pause();
    if (_sessionTimer.isRunning) {
      _sessionTimer.stop();
      _unflushedSeconds += _sessionTimer.elapsed.inSeconds;
      _sessionTimer.reset();
    }
    unawaited(flushProgress());
  }

  void resumeSession() {
    if (!_isDisposed && !_isLoading && _errorMessage == null && !_sessionTimer.isRunning) {
      _sessionTimer.start();
      _startAutoFlushTimer();
      _pageReadTracker.resume();
    }
  }

  Future<void> flushProgress() async {
    final bookId = book.id;

    var addedSeconds = _unflushedSeconds;
    _unflushedSeconds = 0;

    if (_sessionTimer.isRunning) {
      final elapsed = _sessionTimer.elapsed.inSeconds;
      if (elapsed > 0) {
        addedSeconds += elapsed;
        _sessionTimer.reset();
        _sessionTimer.start();
      }
    }

    if (statsController != null && addedSeconds > 0) {
      unawaited(
        statsController!.recordReading(
          addedSeconds: addedSeconds,
          at: _clock(),
        ),
      );
    }

    if (bookId == null) return;
    await libraryController.updateBookProgress(
      bookId: bookId,
      currentPage: _currentPage,
      addedReadingSeconds: addedSeconds,
    );
  }

  Future<void> toggleBookmarkOnCurrentPage() async {
    final bookId = book.id;
    if (bookId == null) return;
    final existing = bookmarkForPage(_currentPage);
    if (existing != null) {
      await _db.deleteBookmarkByPage(bookId, _currentPage);
      _bookmarks = _bookmarks.where((b) => b.pageNumber != _currentPage).toList();
    } else {
      final saved = await _db.upsertBookmark(
        Bookmark(
          bookId: bookId,
          pageNumber: _currentPage,
          createdAt: DateTime.now(),
        ),
      );
      _bookmarks = [..._bookmarks, saved]..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
    }
    notifyListeners();
  }

  Future<void> saveBookmarkNote({required int pageNumber, required String note}) async {
    final bookId = book.id;
    if (bookId == null) return;
    final saved = await _db.upsertBookmark(
      Bookmark(
        bookId: bookId,
        pageNumber: pageNumber,
        note: note.trim(),
        createdAt: DateTime.now(),
      ),
    );
    final filtered = _bookmarks.where((b) => b.pageNumber != pageNumber).toList();
    _bookmarks = [...filtered, saved]..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
    notifyListeners();
  }

  Future<void> removeBookmark(Bookmark bookmark) async {
    if (bookmark.id != null) {
      await _db.deleteBookmark(bookmark.id!);
    } else if (book.id != null) {
      await _db.deleteBookmarkByPage(book.id!, bookmark.pageNumber);
    }
    _bookmarks = _bookmarks.where((b) => b.pageNumber != bookmark.pageNumber).toList();
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _stopAutoFlushTimer();
    _pageReadTracker.dispose();
    _sessionTimer.stop();
    _unflushedSeconds += _sessionTimer.elapsed.inSeconds;
    _sessionTimer.reset();
    unawaited(flushProgress());
    unawaited(_cache?.dispose());
    super.dispose();
  }
}
