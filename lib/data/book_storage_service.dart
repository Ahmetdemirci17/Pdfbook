import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';

import '../models/book.dart';

/// İçe aktarılan bir PDF dosyasının yerel kopya ve meta veri sonucu.
class ImportedPdfData {
  const ImportedPdfData({
    required this.title,
    required this.filePath,
    required this.coverPath,
    required this.totalPages,
  });

  final String title;
  final String filePath;
  final String? coverPath;
  final int totalPages;
}

/// PDF dosyalarını uygulamanın kalıcı klasörüne kopyalar ve 1. sayfadan kapak üretir.
class BookStorageService {
  Future<Directory> _ensureSubDir(String name) async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, name));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Dosya adından kullanıcı dostu bir kitap başlığı türetir.
  static String deriveTitle(String rawFileName) {
    var name = p.basename(rawFileName);
    if (name.toLowerCase().endsWith('.pdf')) {
      name = name.substring(0, name.length - 4);
    }
    name = name.replaceAll(RegExp(r'[_]+'), ' ');
    name = name.replaceAll(RegExp(r'\s+-\s+'), ' – ');
    name = name.replaceAll(RegExp(r'\s+'), ' ').trim();
    return name.isEmpty ? 'Adsız Kitap' : name;
  }

  static String _sanitizeFileName(String rawName) {
    var clean = p.basename(rawName).replaceAll(RegExp(r'[^a-zA-Z0-9._\-]'), '_');
    if (clean.isEmpty) clean = 'kitap.pdf';
    if (!clean.toLowerCase().endsWith('.pdf')) clean = '$clean.pdf';
    return clean;
  }

  /// Yerel bir dosya yolundan PDF içe aktarır.
  Future<ImportedPdfData> importFromPath(String sourcePath, {String? displayName}) async {
    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) {
      throw const FileSystemException('PDF dosyası bulunamadı');
    }
    final booksDir = await _ensureSubDir('books');
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final safeName = _sanitizeFileName(displayName ?? p.basename(sourcePath));
    final destPath = p.join(booksDir.path, '${stamp}_$safeName');
    await sourceFile.copy(destPath);
    return _finalizeImport(destPath, displayName ?? p.basename(sourcePath), stamp);
  }

  /// Bayt akışından (Android `content://` URI vb.) PDF içe aktarır.
  Future<ImportedPdfData> importFromStream(Stream<Uint8List> stream, String displayName) async {
    final booksDir = await _ensureSubDir('books');
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final safeName = _sanitizeFileName(displayName);
    final destPath = p.join(booksDir.path, '${stamp}_$safeName');
    final destFile = File(destPath);
    final sink = destFile.openWrite();
    try {
      await sink.addStream(stream);
    } finally {
      await sink.close();
    }
    return _finalizeImport(destPath, displayName, stamp);
  }

  Future<ImportedPdfData> _finalizeImport(String destPath, String displayName, int stamp) async {
    PdfDocument? doc;
    PdfPage? firstPage;
    try {
      doc = await PdfDocument.openFile(destPath);
      final totalPages = doc.pagesCount;
      String? coverPath;
      if (totalPages > 0) {
        try {
          firstPage = await doc.getPage(1);
          final aspect = firstPage.height > 0 && firstPage.width > 0
              ? firstPage.height / firstPage.width
              : 1.414;
          const coverWidth = 360.0;
          final coverHeight = (coverWidth * aspect).clamp(240.0, 720.0);
          final image = await firstPage.render(
            width: coverWidth,
            height: coverHeight,
            format: PdfPageImageFormat.png,
            backgroundColor: '#FFFFFF',
          );
          if (image != null && image.bytes.isNotEmpty) {
            final coversDir = await _ensureSubDir('covers');
            final outCover = File(p.join(coversDir.path, '$stamp.png'));
            await outCover.writeAsBytes(image.bytes, flush: true);
            coverPath = outCover.path;
          }
        } catch (_) {
          // Kapak oluşturulamasa da kitap okunabilir olarak eklenir.
          coverPath = null;
        }
      }
      return ImportedPdfData(
        title: deriveTitle(displayName),
        filePath: destPath,
        coverPath: coverPath,
        totalPages: totalPages,
      );
    } catch (e) {
      // Bozuk veya şifreli PDF kopyasını geride bırakma.
      final destFile = File(destPath);
      if (await destFile.exists()) {
        await destFile.delete();
      }
      rethrow;
    } finally {
      await firstPage?.close();
      await doc?.close();
    }
  }

  /// Kitaba ait kopyalanmış PDF ve kapak dosyalarını güvenle siler.
  Future<void> deleteBookFiles(Book book) async {
    final pdfFile = File(book.filePath);
    if (await pdfFile.exists()) {
      await pdfFile.delete();
    }
    final cover = book.coverPath;
    if (cover != null && cover.isNotEmpty) {
      final coverFile = File(cover);
      if (await coverFile.exists()) {
        await coverFile.delete();
      }
    }
  }
}
