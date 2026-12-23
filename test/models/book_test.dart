import 'package:flutter_test/flutter_test.dart';
import 'package:pdfbook/models/book.dart';
import 'package:pdfbook/models/bookmark.dart';

void main() {
  group('Book model', () {
    test('toMap and fromMap round-trip accurately', () {
      final added = DateTime(2026, 12, 23, 14, 30);
      final opened = DateTime(2026, 12, 23, 18, 45);
      final book = Book(
        id: 42,
        title: 'Kürk Mantolu Madonna',
        author: 'Sabahattin Ali',
        filePath: '/data/books/madonna.pdf',
        coverPath: '/data/covers/madonna.png',
        totalPages: 160,
        currentPage: 40,
        isFavorite: true,
        readingSeconds: 1850,
        addedAt: added,
        lastOpenedAt: opened,
      );

      final restored = Book.fromMap(book.toMap());
      expect(restored, equals(book));
      expect(restored.progress, closeTo(0.25, 0.0001));
      expect(restored.progressPercent, 25);
      expect(restored.remainingPages, 120);
      expect(restored.isInProgress, isTrue);
      expect(restored.isFinished, isFalse);
    });

    test('handles zero pages and unopened book safely', () {
      final book = Book(
        title: 'Yeni Kitap',
        filePath: '/data/books/yeni.pdf',
        totalPages: 0,
        currentPage: 5,
        addedAt: DateTime(2026, 12, 23),
      );

      expect(book.clampedPage, 1);
      expect(book.progress, 0.0);
      expect(book.progressPercent, 0);
      expect(book.remainingPages, 0);
      expect(book.isFinished, isFalse);
      expect(book.isInProgress, isFalse);
    });

    test('clamps page and detects finished state', () {
      final book = Book(
        title: 'Tamamlanan Kitap',
        filePath: '/data/books/done.pdf',
        totalPages: 120,
        currentPage: 200,
        addedAt: DateTime(2026, 12, 23),
        lastOpenedAt: DateTime(2026, 12, 23),
      );

      expect(book.clampedPage, 120);
      expect(book.progress, 1.0);
      expect(book.progressPercent, 100);
      expect(book.remainingPages, 0);
      expect(book.isFinished, isTrue);
    });

    test('Bookmark toMap and fromMap round-trip accurately', () {
      final created = DateTime(2026, 12, 23, 21, 0);
      final bookmark = Bookmark(
        id: 7,
        bookId: 42,
        pageNumber: 88,
        note: 'Önemli pasaj',
        createdAt: created,
      );

      final restored = Bookmark.fromMap(bookmark.toMap());
      expect(restored, equals(bookmark));
    });
  });
}
