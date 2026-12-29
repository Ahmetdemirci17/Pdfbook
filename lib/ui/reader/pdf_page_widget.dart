import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../data/pdf_page_cache.dart';
import '../../models/reader_settings.dart';
import '../../theme/reading_light_engine.dart';

/// Tek bir PDF sayfasını önbellekten yükler, renk matrisi uygular ve
/// tek parmak yatay sayfa çevirmeyi engellemeden 2 parmak / çift dokunma zoom sunar.
class PdfPageWidget extends StatefulWidget {
  const PdfPageWidget({
    super.key,
    required this.cache,
    required this.pageNumber,
    required this.colorMode,
    required this.onZoomChanged,
    this.enableZoom = true,
  });

  final PdfPageCache cache;
  final int pageNumber;
  final ReadingColorMode colorMode;
  final ValueChanged<bool> onZoomChanged;
  final bool enableZoom;

  @override
  State<PdfPageWidget> createState() => _PdfPageWidgetState();
}

class _PdfPageWidgetState extends State<PdfPageWidget>
    with SingleTickerProviderStateMixin {
  Uint8List? _bytes;
  bool _isLoading = true;
  bool _hasError = false;

  double _scale = 1.0;
  Offset _offset = Offset.zero;
  Size _viewportSize = Size.zero;
  bool _lastZoomed = false;

  final Map<int, Offset> _activePointers = <int, Offset>{};
  double? _pinchStartDist;
  double _pinchStartScale = 1.0;
  Offset _pinchStartOffset = Offset.zero;
  Offset _pinchStartFocal = Offset.zero;
  Offset _doubleTapLocalPosition = Offset.zero;

  late final AnimationController _zoomAnimController;
  double _animStartScale = 1.0;
  double _animEndScale = 1.0;
  Offset _animStartOffset = Offset.zero;
  Offset _animEndOffset = Offset.zero;

  @override
  void initState() {
    super.initState();
    _zoomAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addListener(_onZoomTick);

    _bytes = widget.cache.peekPage(widget.pageNumber);
    if (_bytes != null) {
      _isLoading = false;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_bytes == null && !_hasError) {
      _loadPage();
    }
  }

  @override
  void didUpdateWidget(covariant PdfPageWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pageNumber != widget.pageNumber ||
        oldWidget.cache != widget.cache) {
      _resetZoom();
      _bytes = widget.cache.peekPage(widget.pageNumber);
      _hasError = false;
      _isLoading = _bytes == null;
      if (_bytes == null) {
        _loadPage();
      }
    }
  }

  void _onZoomTick() {
    final t = Curves.easeOutCubic.transform(_zoomAnimController.value);
    final nextScale = _animStartScale + (_animEndScale - _animStartScale) * t;
    final nextOffset = Offset.lerp(_animStartOffset, _animEndOffset, t) ?? Offset.zero;
    setState(() {
      _scale = nextScale;
      _offset = _clampOffset(nextOffset, nextScale);
    });
    _setZoomedState(_scale > 1.02);
  }

  void _setZoomedState(bool zoomed) {
    if (_lastZoomed != zoomed) {
      _lastZoomed = zoomed;
      widget.onZoomChanged(zoomed);
    }
  }

  Offset _clampOffset(Offset raw, double scale) {
    if (scale <= 1.001 || _viewportSize.isEmpty) return Offset.zero;
    final minX = _viewportSize.width * (1.0 - scale);
    final minY = _viewportSize.height * (1.0 - scale);
    return Offset(
      raw.dx.clamp(minX, 0.0),
      raw.dy.clamp(minY, 0.0),
    );
  }

  void _resetZoom() {
    _zoomAnimController.stop();
    _scale = 1.0;
    _offset = Offset.zero;
    _activePointers.clear();
    _pinchStartDist = null;
    _setZoomedState(false);
  }

  void _handleDoubleTap() {
    if (!widget.enableZoom) return;
    _zoomAnimController.stop();
    _animStartScale = _scale;
    _animStartOffset = _offset;

    if (_scale > 1.1) {
      _animEndScale = 1.0;
      _animEndOffset = Offset.zero;
    } else {
      const targetScale = 2.2;
      final focal = _doubleTapLocalPosition;
      final scenePt = (focal - _offset) / _scale;
      _animEndScale = targetScale;
      _animEndOffset = _clampOffset(focal - scenePt * targetScale, targetScale);
    }
    _zoomAnimController.forward(from: 0);
  }

  void _onPointerDown(PointerDownEvent event) {
    if (!widget.enableZoom) return;
    _activePointers[event.pointer] = event.localPosition;
    if (_activePointers.length == 2) {
      _zoomAnimController.stop();
      final points = _activePointers.values.toList(growable: false);
      _pinchStartDist = (points[0] - points[1]).distance;
      _pinchStartScale = _scale;
      _pinchStartOffset = _offset;
      _pinchStartFocal = (points[0] + points[1]) / 2;
      _setZoomedState(true);
    }
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!widget.enableZoom || !_activePointers.containsKey(event.pointer)) return;
    _activePointers[event.pointer] = event.localPosition;
    if (_activePointers.length == 2 &&
        _pinchStartDist != null &&
        _pinchStartDist! > 2.0) {
      final points = _activePointers.values.toList(growable: false);
      final dist = (points[0] - points[1]).distance;
      final focal = (points[0] + points[1]) / 2;
      final newScale = (_pinchStartScale * (dist / _pinchStartDist!)).clamp(1.0, 3.5);
      final scenePt = (_pinchStartFocal - _pinchStartOffset) / _pinchStartScale;
      setState(() {
        _scale = newScale;
        _offset = _clampOffset(focal - scenePt * newScale, newScale);
      });
    }
  }

  void _onPointerUpOrCancel(PointerEvent event) {
    _activePointers.remove(event.pointer);
    if (_activePointers.length < 2) {
      _pinchStartDist = null;
    }
    if (_activePointers.isEmpty) {
      if (_scale <= 1.02) {
        if (_scale != 1.0 || _offset != Offset.zero) {
          setState(() {
            _scale = 1.0;
            _offset = Offset.zero;
          });
        }
        _setZoomedState(false);
      } else {
        _setZoomedState(true);
      }
    }
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_scale <= 1.02 || _activePointers.length >= 2) return;
    setState(() {
      _offset = _clampOffset(_offset + details.delta, _scale);
    });
  }

  Future<void> _loadPage() async {
    final mq = MediaQuery.of(context);
    final targetWidth = mq.size.width * mq.devicePixelRatio.clamp(1.5, 2.5);
    setState(() {
      _isLoading = true;
      _hasError = false;
    });
    try {
      final data = await widget.cache.getPageBytes(
        widget.pageNumber,
        targetWidthPx: targetWidth,
      );
      if (!mounted) return;
      setState(() {
        _bytes = data;
        _isLoading = false;
        _hasError = data == null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    }
  }

  @override
  void dispose() {
    _zoomAnimController.removeListener(_onZoomTick);
    _zoomAnimController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spec = ReadingLightEngine.specFor(widget.colorMode);
    final bytes = _bytes;

    if (_isLoading && bytes == null) {
      return ColoredBox(
        color: spec.pageBackground,
        child: Center(
          child: SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: spec.hudForeground.withValues(alpha: 0.45),
            ),
          ),
        ),
      );
    }

    if (_hasError || bytes == null) {
      return ColoredBox(
        color: spec.pageBackground,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.broken_image_outlined,
                size: 36,
                color: spec.hudForeground.withValues(alpha: 0.55),
              ),
              const SizedBox(height: 8),
              Text(
                'Sayfa ${widget.pageNumber} yüklenemedi',
                style: TextStyle(color: spec.hudForeground.withValues(alpha: 0.75)),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _loadPage,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Tekrar Dene'),
              ),
            ],
          ),
        ),
      );
    }

    Widget image = Image.memory(
      bytes,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
    );

    final matrix = spec.colorMatrix;
    if (matrix != null) {
      image = ColorFiltered(
        colorFilter: ColorFilter.matrix(matrix),
        child: image,
      );
    }

    final framed = ColoredBox(
      color: spec.pageBackground,
      child: Center(child: image),
    );

    if (!widget.enableZoom) return framed;

    final isZoomed = _scale > 1.02;

    return LayoutBuilder(
      builder: (context, constraints) {
        _viewportSize = constraints.biggest;
        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: _onPointerDown,
          onPointerMove: _onPointerMove,
          onPointerUp: _onPointerUpOrCancel,
          onPointerCancel: _onPointerUpOrCancel,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onDoubleTapDown: (details) =>
                _doubleTapLocalPosition = details.localPosition,
            onDoubleTap: _handleDoubleTap,
            // Zoom kapalıyken onPanUpdate = null tutulur; böylece Gesture Arena'da
            // tek parmak yatay sürüklemeler %100 üstteki sayfa çevirme motoruna gider.
            onPanUpdate: isZoomed ? _onPanUpdate : null,
            child: ClipRect(
              child: Transform(
                transform: Matrix4.identity()
                  ..translateByDouble(_offset.dx, _offset.dy, 0.0, 1.0)
                  ..scaleByDouble(_scale, _scale, 1.0, 1.0),
                child: framed,
              ),
            ),
          ),
        );
      },
    );
  }
}
