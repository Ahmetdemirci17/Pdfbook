import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../data/pdf_page_cache.dart';
import '../../models/reader_settings.dart';
import '../../theme/reading_light_engine.dart';

/// Tek bir PDF sayfasını önbellekten yükler, renk matrisi uygular ve yakınlaştırmayı destekler.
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

class _PdfPageWidgetState extends State<PdfPageWidget> {
  final TransformationController _transformController = TransformationController();
  Uint8List? _bytes;
  bool _isLoading = true;
  bool _hasError = false;
  bool _lastZoomed = false;
  Offset _doubleTapLocalPosition = Offset.zero;

  @override
  void initState() {
    super.initState();
    _transformController.addListener(_onTransformChanged);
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
    if (oldWidget.pageNumber != widget.pageNumber || oldWidget.cache != widget.cache) {
      _resetZoom();
      _bytes = widget.cache.peekPage(widget.pageNumber);
      _hasError = false;
      _isLoading = _bytes == null;
      if (_bytes == null) {
        _loadPage();
      }
    }
  }

  void _onTransformChanged() {
    final scale = _transformController.value.getMaxScaleOnAxis();
    final isZoomed = scale > 1.02;
    if (isZoomed != _lastZoomed) {
      _lastZoomed = isZoomed;
      widget.onZoomChanged(isZoomed);
    }
  }

  void _resetZoom() {
    _transformController.value = Matrix4.identity();
    if (_lastZoomed) {
      _lastZoomed = false;
      widget.onZoomChanged(false);
    }
  }

  void _handleDoubleTap() {
    if (!widget.enableZoom) return;
    final currentScale = _transformController.value.getMaxScaleOnAxis();
    if (currentScale > 1.1) {
      _transformController.value = Matrix4.identity();
    } else {
      const targetScale = 2.2;
      final x = -_doubleTapLocalPosition.dx * (targetScale - 1);
      final y = -_doubleTapLocalPosition.dy * (targetScale - 1);
      _transformController.value = Matrix4.identity()
        ..translateByDouble(x, y, 0.0, 1.0)
        ..scaleByDouble(targetScale, targetScale, 1.0, 1.0);
    }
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
    _transformController.removeListener(_onTransformChanged);
    _transformController.dispose();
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
              Icon(Icons.broken_image_outlined, size: 36, color: spec.hudForeground.withValues(alpha: 0.55)),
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

    return GestureDetector(
      onDoubleTapDown: (details) => _doubleTapLocalPosition = details.localPosition,
      onDoubleTap: _handleDoubleTap,
      child: InteractiveViewer(
        transformationController: _transformController,
        minScale: 1.0,
        maxScale: 3.5,
        panEnabled: _lastZoomed,
        child: framed,
      ),
    );
  }
}
