import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/book.dart';
import '../models/bookmark.dart';

/// Kitap ve yer imi verilerini SQLite üzerinde yöneten sınıf.
class DatabaseHelper {
  DatabaseHelper({Database? databaseOverride}) : _database = databaseOverride;

  static final DatabaseHelper instance = DatabaseHelper();
  static const String _dbName = 'pdfbook_library.db';
  static const int _dbVersion = 1;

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

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
