import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/book.dart';
import '../models/bookmark.dart';
import '../models/daily_reading_stat.dart';

/// Kitap, yer imi ve günlük okuma istatistiklerini SQLite üzerinde yöneten sınıf.
class DatabaseHelper {
  DatabaseHelper({Database? databaseOverride}) : _database = databaseOverride;

  static final DatabaseHelper instance = DatabaseHelper();
  static const String _dbName = 'pdfbook_library.db';
  static const int _dbVersion = 3;

  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null) return existing;
    final opened = await _openDatabase();
    _database = opened;
    return opened;
  }

  Future<Database> _openDatabase() async {
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, _dbName);
    return openDatabase(
      fullPath,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE books (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        author TEXT NOT NULL DEFAULT '',
        file_path TEXT NOT NULL,
        cover_path TEXT,
        total_pages INTEGER NOT NULL DEFAULT 0,
        current_page INTEGER NOT NULL DEFAULT 1,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        reading_seconds INTEGER NOT NULL DEFAULT 0,
        added_at INTEGER NOT NULL,
        last_opened_at INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE bookmarks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        book_id INTEGER NOT NULL,
        page_number INTEGER NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        created_at INTEGER NOT NULL,
        FOREIGN KEY (book_id) REFERENCES books(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE UNIQUE INDEX idx_bookmarks_book_page
      ON bookmarks(book_id, page_number)
    ''');

    await _createDailyStatsTable(db);
    await _createDailyReadPagesTable(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createDailyStatsTable(db);
    }
    if (oldVersion < 3) {
      await _createDailyReadPagesTable(db);
    }
  }

  Future<void> _createDailyStatsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS daily_reading_stats (
        date_key TEXT PRIMARY KEY,
        reading_seconds INTEGER NOT NULL DEFAULT 0,
        pages_read INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL
      )
    ''');
  }

  Future<void> _createDailyReadPagesTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS daily_read_pages (
        date_key TEXT NOT NULL,
        book_id INTEGER NOT NULL,
        page_number INTEGER NOT NULL,
        counted_at INTEGER NOT NULL,
        PRIMARY KEY (date_key, book_id, page_number),
        FOREIGN KEY (book_id) REFERENCES books(id) ON DELETE CASCADE
      )
    ''');
  }

  Future<List<Book>> getBooks() async {
    final db = await database;
    final rows = await db.query(
      'books',
      orderBy: 'COALESCE(last_opened_at, added_at) DESC',
    );
    return rows.map(Book.fromMap).toList();
  }

  Future<Book> insertBook(Book book) async {
    final db = await database;
    final id = await db.insert('books', book.toMap());
    return book.copyWith(id: id);
  }

  Future<int> updateBook(Book book) async {
    if (book.id == null) return 0;
    final db = await database;
    return db.update(
      'books',
      book.toMap(),
      where: 'id = ?',
      whereArgs: [book.id],
    );
  }

  Future<int> deleteBook(int id) async {
    final db = await database;
    return db.delete('books', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Bookmark>> getBookmarks(int bookId) async {
    final db = await database;
    final rows = await db.query(
      'bookmarks',
      where: 'book_id = ?',
      whereArgs: [bookId],
      orderBy: 'page_number ASC',
    );
    return rows.map(Bookmark.fromMap).toList();
  }

  Future<Bookmark> upsertBookmark(Bookmark bookmark) async {
    final db = await database;
    final existing = await db.query(
      'bookmarks',
      where: 'book_id = ? AND page_number = ?',
      whereArgs: [bookmark.bookId, bookmark.pageNumber],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      final id = existing.first['id'] as int;
      final updated = bookmark.copyWith(id: id);
      await db.update(
        'bookmarks',
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [id],
      );
      return updated;
    }
    final id = await db.insert('bookmarks', bookmark.toMap());
    return bookmark.copyWith(id: id);
  }

  Future<int> deleteBookmark(int id) async {
    final db = await database;
    return db.delete('bookmarks', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteBookmarkByPage(int bookId, int pageNumber) async {
    final db = await database;
    return db.delete(
      'bookmarks',
      where: 'book_id = ? AND page_number = ?',
      whereArgs: [bookId, pageNumber],
    );
  }

  /// Eski Android SQLite sürümleriyle uyumlu, transaction içi atomik günlük kayıt güncellemesi.
  Future<DailyReadingStat> recordDailyReading({
    required String dateKey,
    int addedSeconds = 0,
    int addedPages = 0,
    DateTime? timestamp,
  }) async {
    final db = await database;
    final now = timestamp ?? DateTime.now();
    final safeSeconds = addedSeconds > 0 ? addedSeconds : 0;
    final safePages = addedPages > 0 ? addedPages : 0;

    return db.transaction((txn) async {
      final existing = await txn.query(
        'daily_reading_stats',
        where: 'date_key = ?',
        whereArgs: [dateKey],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        final prev = DailyReadingStat.fromMap(existing.first);
        final updated = prev.copyWith(
          readingSeconds: prev.readingSeconds + safeSeconds,
          pagesRead: prev.pagesRead + safePages,
          updatedAt: now,
        );
        await txn.update(
          'daily_reading_stats',
          updated.toMap(),
          where: 'date_key = ?',
          whereArgs: [dateKey],
        );
        return updated;
      }
      final created = DailyReadingStat(
        dateKey: dateKey,
        readingSeconds: safeSeconds,
        pagesRead: safePages,
        updatedAt: now,
      );
      await txn.insert('daily_reading_stats', created.toMap());
      return created;
    });
  }

  Future<List<DailyReadingStat>> getDailyStats({
    required String fromDateKey,
    required String toDateKey,
  }) async {
    final db = await database;
    final rows = await db.query(
      'daily_reading_stats',
      where: 'date_key >= ? AND date_key <= ?',
      whereArgs: [fromDateKey, toDateKey],
      orderBy: 'date_key ASC',
    );
    return rows.map(DailyReadingStat.fromMap).toList();
  }

  Future<List<DailyReadingStat>> getAllDailyStats() async {
    final db = await database;
    final rows = await db.query(
      'daily_reading_stats',
      orderBy: 'date_key ASC',
    );
    return rows.map(DailyReadingStat.fromMap).toList();
  }

  /// Belirtilen kitap için belirli günde okunmuş sayılan tekil sayfa numaralarını döner.
  Future<Set<int>> getCountedPagesForBookOnDate({
    required int bookId,
    required String dateKey,
  }) async {
    final db = await database;
    final rows = await db.query(
      'daily_read_pages',
      columns: ['page_number'],
      where: 'date_key = ? AND book_id = ?',
      whereArgs: [dateKey, bookId],
    );
    return rows.map((row) => row['page_number'] as int).toSet();
  }

  /// Bir sayfa aktif kalış eşiğini geçtiğinde aynı gün içinde en fazla 1 kez kaydeder.
  /// Yeni sayfa eklendiyse `true`, bugün zaten sayıldıysa `false` döner.
  Future<bool> recordQualifiedPageRead({
    required String dateKey,
    required int bookId,
    required int pageNumber,
    DateTime? timestamp,
  }) async {
    final db = await database;
    final now = timestamp ?? DateTime.now();

    return db.transaction((txn) async {
      final already = await txn.query(
        'daily_read_pages',
        columns: ['page_number'],
        where: 'date_key = ? AND book_id = ? AND page_number = ?',
        whereArgs: [dateKey, bookId, pageNumber],
        limit: 1,
      );
      if (already.isNotEmpty) {
        return false;
      }

      await txn.insert(
        'daily_read_pages',
        <String, Object?>{
          'date_key': dateKey,
          'book_id': bookId,
          'page_number': pageNumber,
          'counted_at': now.millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );

      final existing = await txn.query(
        'daily_reading_stats',
        where: 'date_key = ?',
        whereArgs: [dateKey],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        final prev = DailyReadingStat.fromMap(existing.first);
        final updated = prev.copyWith(
          pagesRead: prev.pagesRead + 1,
          updatedAt: now,
        );
        await txn.update(
          'daily_reading_stats',
          updated.toMap(),
          where: 'date_key = ?',
          whereArgs: [dateKey],
        );
      } else {
        final created = DailyReadingStat(
          dateKey: dateKey,
          readingSeconds: 0,
          pagesRead: 1,
          updatedAt: now,
        );
        await txn.insert('daily_reading_stats', created.toMap());
      }
      return true;
    });
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
