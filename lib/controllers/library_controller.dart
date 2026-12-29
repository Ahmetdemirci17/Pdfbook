import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../data/book_storage_service.dart';
import '../data/database_helper.dart';
import '../models/book.dart';

enum LibraryFilter {
  all('Tümü'),
  reading('Okunuyor'),
  favorites('Favoriler'),
  finished('Bitenler');

  const LibraryFilter(this.label);
  final String label;
}

enum LibrarySort {
  lastOpened('Son Okunan'),
  addedAt('Yeni Eklenen'),
  title('A–Z'),
  progress('İlerleme');

  const LibrarySort(this.label);
  final String label;
}

/// Kütüphane durumunu, arama/filtre/sıralamayı ve PDF içe aktarmayı yönetir.
class LibraryController extends ChangeNotifier {
  LibraryController({
    DatabaseHelper? database,
    BookStorageService? storage,
    List<Book>? initialBooks,
  })  : _db = database ?? DatabaseHelper.instance,
        _storage = storage ?? BookStorageService(),
        _books = initialBooks != null ? List<Book>.from(initialBooks) : [];

  final DatabaseHelper _db;
  final BookStorageService _storage;

  List<Book> _books;
  String _searchQuery = '';
  LibraryFilter _filter = LibraryFilter.all;
  LibrarySort _sort = LibrarySort.lastOpened;
  bool _isGridView = true;
  bool _isLoading = false;
  bool _isImporting = false;

  List<Book> get allBooks => List.unmodifiable(_books);
  String get searchQuery => _searchQuery;
  LibraryFilter get filter => _filter;
  LibrarySort get sort => _sort;
  bool get isGridView => _isGridView;
  bool get isLoading => _isLoading;
  bool get isImporting => _isImporting;

  int get finishedCount => _books.where((b) => b.isFinished).length;
  int get totalReadingSeconds => _books.fold(0, (acc, b) => acc + b.readingSeconds);

  /// Ana sayfa rafı için en son etkileşime geçilen kitaplar (en fazla 8 adet).
  List<Book> get recentBooks {
    final sorted = List<Book>.from(_books)
      ..sort((a, b) {
        final ad = a.lastOpenedAt ?? a.addedAt;
        final bd = b.lastOpenedAt ?? b.addedAt;
        return bd.compareTo(ad);
      });
    return sorted.take(8).toList(growable: false);
  }

  /// İstatistik ekranında en çok okunan kitaplar listesi.
  List<Book> get topReadBooks {
    final sorted = _books.where((b) => b.readingSeconds > 0).toList()
      ..sort((a, b) => b.readingSeconds.compareTo(a.readingSeconds));
    return sorted;
  }

  /// Üstte öne çıkarılacak en son okunan kitap.
  Book? get continueReadingBook {
    final candidates = _books.where((b) => b.lastOpenedAt != null).toList();
    if (candidates.isEmpty) return null;
    candidates.sort((a, b) => b.lastOpenedAt!.compareTo(a.lastOpenedAt!));
    final unfinished = candidates.where((b) => !b.isFinished);
    return unfinished.isNotEmpty ? unfinished.first : candidates.first;
  }

  List<Book> filteredBooks({bool favoritesOnly = false}) {
    final q = _searchQuery.trim().toLowerCase();
    final result = _books.where((book) {
      if ((favoritesOnly || _filter == LibraryFilter.favorites) && !book.isFavorite) {
        return false;
      }
      if (_filter == LibraryFilter.reading && !book.isInProgress) return false;
      if (_filter == LibraryFilter.finished && !book.isFinished) return false;
      if (q.isNotEmpty) {
        final inTitle = book.title.toLowerCase().contains(q);
        final inAuthor = book.author.toLowerCase().contains(q);
        if (!inTitle && !inAuthor) return false;
      }
      return true;
    }).toList();

    result.sort((a, b) {
      switch (_sort) {
        case LibrarySort.lastOpened:
          final ad = a.lastOpenedAt ?? a.addedAt;
          final bd = b.lastOpenedAt ?? b.addedAt;
          return bd.compareTo(ad);
        case LibrarySort.addedAt:
          return b.addedAt.compareTo(a.addedAt);
        case LibrarySort.title:
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
        case LibrarySort.progress:
          return b.progress.compareTo(a.progress);
      }
    });
    return result;
  }

  Future<void> loadBooks() async {
    _isLoading = true;
    notifyListeners();
    try {
      _books = await _db.getBooks();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void setFilter(LibraryFilter filter) {
    if (_filter == filter) return;
    _filter = filter;
    notifyListeners();
  }

  void setSort(LibrarySort sort) {
    if (_sort == sort) return;
    _sort = sort;
    notifyListeners();
  }

  void toggleViewMode() {
    _isGridView = !_isGridView;
    notifyListeners();
  }

  /// Dosya seçiciden tekli veya çoklu PDF içe aktarır. Eklenen kitapları döner.
  Future<List<Book>> importPdfFiles() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
      dialogTitle: 'PDF Kitap Seç',
    );
    if (files.isEmpty) return const [];

    _isImporting = true;
    notifyListeners();
    final imported = <Book>[];
    try {
      for (final file in files) {
        final localPath = file.path;
        final data = localPath != null
            ? await _storage.importFromPath(localPath, displayName: file.name)
            : await _storage.importFromStream(file.readAsByteStream(), file.name);
        final book = await _db.insertBook(
          Book(
            title: data.title,
            filePath: data.filePath,
            coverPath: data.coverPath,
            totalPages: data.totalPages,
            addedAt: DateTime.now(),
          ),
        );
        _books = [book, ..._books];
        imported.add(book);
      }
      return imported;
    } finally {
      _isImporting = false;
      notifyListeners();
    }
  }

  /// Android "Birlikte Aç" (ACTION_VIEW) ile gelen PDF dosyasını içe aktarır.
  Future<Book> importExternalPdf(String path, {String? displayName}) async {
    _isImporting = true;
    notifyListeners();
    try {
      final data = await _storage.importFromPath(path, displayName: displayName);
      final book = await _db.insertBook(
        Book(
          title: data.title,
          filePath: data.filePath,
          coverPath: data.coverPath,
          totalPages: data.totalPages,
          addedAt: DateTime.now(),
          lastOpenedAt: DateTime.now(),
        ),
      );
      _books = [book, ..._books];
      return book;
    } finally {
      _isImporting = false;
      notifyListeners();
    }
  }

  Future<void> markBookOpened(Book book) async {
    final updated = book.copyWith(lastOpenedAt: DateTime.now());
    _replaceLocal(updated);
    await _db.updateBook(updated);
  }

  Future<void> updateBookProgress({
    required int bookId,
    required int currentPage,
    required int addedReadingSeconds,
  }) async {
    final index = _books.indexWhere((b) => b.id == bookId);
    if (index == -1) return;
    final current = _books[index];
    final clampedPage = current.totalPages > 0
        ? currentPage.clamp(1, current.totalPages)
        : 1;
    final updated = current.copyWith(
      currentPage: clampedPage,
      readingSeconds: current.readingSeconds + (addedReadingSeconds > 0 ? addedReadingSeconds : 0),
      lastOpenedAt: DateTime.now(),
    );
    _replaceLocal(updated);
    await _db.updateBook(updated);
  }

  Future<void> toggleFavorite(Book book) async {
    final updated = book.copyWith(isFavorite: !book.isFavorite);
    _replaceLocal(updated);
    await _db.updateBook(updated);
  }

  Future<void> updateBookMeta(Book book, {required String title, required String author}) async {
    final cleanTitle = title.trim().isEmpty ? book.title : title.trim();
    final updated = book.copyWith(title: cleanTitle, author: author.trim());
    _replaceLocal(updated);
    await _db.updateBook(updated);
  }

  Future<void> deleteBook(Book book) async {
    final id = book.id;
    _books = _books.where((b) => b.id != id).toList();
    notifyListeners();
    if (id != null) {
      await _db.deleteBook(id);
    }
    try {
      await _storage.deleteBookFiles(book);
    } catch (_) {
      // Dosya önceden silinmiş olabilir.
    }
  }

  void _replaceLocal(Book updated) {
    final index = _books.indexWhere((b) => b.id == updated.id);
    if (index != -1) {
      final copy = List<Book>.from(_books);
      copy[index] = updated;
      _books = copy;
      notifyListeners();
    }
  }
}
