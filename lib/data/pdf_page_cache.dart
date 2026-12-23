import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';

import 'package:pdfx/pdfx.dart';

/// Android `PdfRenderer` tek-thread kısıtlamasına uyarak sıralı render ve LRU önbellek sağlar.
class PdfPageCache {
  PdfPageCache({
    required this.document,
    this.maxPages = 7,
    this.maxThumbnails = 24,
  });

  final PdfDocument document;
  final int maxPages;
  final int maxThumbnails;

  final LinkedHashMap<int, Uint8List> _pageCache = LinkedHashMap<int, Uint8List>();
  final LinkedHashMap<int, Uint8List> _thumbCache = LinkedHashMap<int, Uint8List>();
  final Map<int, Future<Uint8List?>> _inFlightPages = {};
  final Map<int, Future<Uint8List?>> _inFlightThumbs = {};

  Future<void> _renderQueue = Future<void>.value();
  bool _isDisposed = false;

  bool get isDisposed => _isDisposed;
  int get pagesCount => document.pagesCount;

  /// Önbellekte varsa anında döner (senkron erişim için).
  Uint8List? peekPage(int pageNumber) {
    final bytes = _pageCache.remove(pageNumber);
    if (bytes != null) {
      _pageCache[pageNumber] = bytes;
    }
    return bytes;
  }

  /// Tam çözünürlüklü sayfa görüntüsünü LRU önbellekten veya sıralı render kuyruğundan döner.
  Future<Uint8List?> getPageBytes(
    int pageNumber, {
    required double targetWidthPx,
  }) {
    if (_isDisposed || pageNumber < 1 || pageNumber > document.pagesCount) {
      return Future<Uint8List?>.value(null);
    }
    final cached = peekPage(pageNumber);
    if (cached != null) return Future<Uint8List?>.value(cached);

    final pending = _inFlightPages[pageNumber];
    if (pending != null) return pending;

    final clampedWidth = targetWidthPx.clamp(480.0, 1440.0);
    final future = _enqueueRender(
      pageNumber: pageNumber,
      targetWidth: clampedWidth,
      quality: 100,
      cache: _pageCache,
      maxEntries: maxPages,
    ).whenComplete(() {
      _inFlightPages.remove(pageNumber);
    });
    _inFlightPages[pageNumber] = future;
    return future;
  }

  /// Küçük resim ızgarası için düşük çözünürlüklü sayfa görüntüsü döner.
  Future<Uint8List?> getThumbnailBytes(int pageNumber) {
    if (_isDisposed || pageNumber < 1 || pageNumber > document.pagesCount) {
      return Future<Uint8List?>.value(null);
    }
    final cached = _thumbCache.remove(pageNumber);
    if (cached != null) {
      _thumbCache[pageNumber] = cached;
      return Future<Uint8List?>.value(cached);
    }

    final pending = _inFlightThumbs[pageNumber];
    if (pending != null) return pending;

    final future = _enqueueRender(
      pageNumber: pageNumber,
      targetWidth: 200.0,
      quality: 80,
      cache: _thumbCache,
      maxEntries: maxThumbnails,
    ).whenComplete(() {
      _inFlightThumbs.remove(pageNumber);
    });
    _inFlightThumbs[pageNumber] = future;
    return future;
  }

  /// Aktif sayfanın komşu sayfalarını arka planda önceden render eder.
  void prefetchAround(int currentPage, {required double targetWidthPx}) {
    if (_isDisposed) return;
    final candidates = [currentPage + 1, currentPage - 1];
    for (final page in candidates) {
      if (page >= 1 && page <= document.pagesCount && !_pageCache.containsKey(page)) {
        unawaited(getPageBytes(page, targetWidthPx: targetWidthPx));
      }
    }
  }

  Future<Uint8List?> _enqueueRender({
    required int pageNumber,
    required double targetWidth,
    required int quality,
    required LinkedHashMap<int, Uint8List> cache,
    required int maxEntries,
  }) {
    final completer = Completer<Uint8List?>();
    _renderQueue = _renderQueue.then((_) async {
      if (_isDisposed) {
        completer.complete(null);
        return;
      }
      PdfPage? page;
      try {
        page = await document.getPage(pageNumber);
        if (_isDisposed) {
          completer.complete(null);
          return;
        }
        final ratio = (page.width > 0 && page.height > 0) ? (page.height / page.width) : 1.414;
        final renderHeight = (targetWidth * ratio).clamp(160.0, 2600.0);
        final rendered = await page.render(
          width: targetWidth,
          height: renderHeight,
          format: PdfPageImageFormat.png,
          backgroundColor: '#FFFFFF',
          quality: quality,
        );
        final bytes = rendered?.bytes;
        if (bytes != null && bytes.isNotEmpty && !_isDisposed) {
          cache.remove(pageNumber);
          cache[pageNumber] = bytes;
          while (cache.length > maxEntries) {
            cache.remove(cache.keys.first);
          }
          completer.complete(bytes);
        } else {
          completer.complete(null);
        }
      } catch (e) {
        if (!completer.isCompleted) {
          completer.completeError(e);
        }
      } finally {
        try {
          await page?.close();
        } catch (_) {
          // Kapanış hatalarını yoksay.
        }
      }
    }).catchError((_) {
      // Kuyruğun sonraki render işlemleri için canlı kalmasını sağla.
    });
    return completer.future;
  }

  Future<void> dispose() async {
    _isDisposed = true;
    _pageCache.clear();
    _thumbCache.clear();
    _inFlightPages.clear();
    _inFlightThumbs.clear();
    await _renderQueue;
    try {
      await document.close();
    } catch (_) {
      // Belge zaten kapalı olabilir.
    }
  }
}
