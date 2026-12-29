import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paper_curl/paper_curl.dart';

/// Parmak takipli kitap sayfası çevirme fiziği ve eşik hesaplayıcı.
abstract final class BookPageTurnPhysics {
  static const double commitThreshold = 0.50;
  static const double flickVelocityThreshold = 520.0;
  static const double cancelFlickVelocity = 420.0;
  static const double minFlickProgress = 0.12;

  /// Sürükleme başlangıç ve mevcut X konumuna göre `[0.0, 1.0]` açılma oranı üretir.
  static double computeDragProgress({
    required bool forward,
    required double dragStartX,
    required double currentX,
    required double width,
  }) {
    if (width <= 0) return 0.0;
    if (forward) {
      final span = math.max(dragStartX, width * 0.55);
      return ((dragStartX - currentX) / span).clamp(0.0, 1.0);
    } else {
      final span = math.max(width - dragStartX, width * 0.55);
      return ((currentX - dragStartX) / span).clamp(0.0, 1.0);
    }
  }

  /// Bırakma anında ilerleme (`> 0.50`) ve yatay hıza göre sayfanın dönüp dönmeyeceğini belirler.
  static bool shouldCommitTurn({
    required bool forward,
    required double progress,
    required double velocityX,
  }) {
    if (forward) {
      if (velocityX > cancelFlickVelocity) return false;
      if (velocityX < -flickVelocityThreshold && progress >= minFlickProgress) {
        return true;
      }
      return progress > commitThreshold;
    } else {
      if (velocityX < -cancelFlickVelocity) return false;
      if (velocityX > flickVelocityThreshold && progress >= minFlickProgress) {
        return true;
      }
      return progress > commitThreshold;
    }
  }
}

/// [InteractiveBookPageView] sayfalarını kod üzerinden kontrol etmek için kullanılır.
class InteractiveBookPageController extends ChangeNotifier {
  InteractiveBookPageController({int initialPage = 0}) : _page = initialPage;

  _InteractiveBookPageViewState? _view;
  int _page;

  int get page => _view?._page ?? _page;
  bool get isTurning => _view?._turn != null;

  Future<void> nextPage() =>
      _view?._turnByCode(forward: true) ?? Future<void>.value();

  Future<void> previousPage() =>
      _view?._turnByCode(forward: false) ?? Future<void>.value();

  void jumpToPage(int page) {
    _page = page;
    _view?._jumpTo(page);
  }

  void _attach(_InteractiveBookPageViewState view) => _view = view;

  void _detach(_InteractiveBookPageViewState view) {
    if (identical(_view, view)) {
      _page = view._page;
      _view = null;
    }
  }

  void _changed() => notifyListeners();
}

class _ActiveTurn {
  _ActiveTurn({
    required this.forward,
    required this.pageIndex,
    required this.corner,
    required this.dragStartX,
    required this.progressAtDragStart,
    required this.fingerY,
    required this.progress,
    this.image,
  });

  final bool forward;
  final int pageIndex;
  final Offset corner;
  double dragStartX;
  double progressAtDragStart;
  double fingerY;
  double progress;
  ui.Image? image;
}

/// Parmağı 1:1 takip eden, sürükleme yönüne göre ileri/geri çevrilen ve
/// yarıdan fazla (`> %50`) gidildiğinde sayfayı çeviren kitap sayfası görüntüleyici.
///
/// Impeller'da `paper_curl` GPU shader'ı ile canlı 3D silindirik kıvrım uygular;
/// shader bulunamadığında ise gerçekçi katlanma/gölge çizen saf Flutter yedeğini kullanır.
class InteractiveBookPageView extends StatefulWidget {
  const InteractiveBookPageView({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.controller,
    this.initialPage = 0,
    this.onPageChanged,
    this.onTurnCommitted,
    this.onTurnCancelled,
    this.pageColor,
    this.backColor,
    this.ink = 0.14,
    this.shadow = 0.9,
    this.maxRadius = 56,
    this.duration = const Duration(milliseconds: 420),
    this.enableGestures = true,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final InteractiveBookPageController? controller;
  final int initialPage;
  final ValueChanged<int>? onPageChanged;
  final ValueChanged<bool>? onTurnCommitted;
  final VoidCallback? onTurnCancelled;
  final Color? pageColor;
  final Color? backColor;
  final double ink;
  final double shadow;
  final double maxRadius;
  final Duration duration;
  final bool enableGestures;

  /// Testlerde shader'ı devre dışı bırakıp saf Flutter katlanma motorunu doğrulamak için.
  @visibleForTesting
  static bool debugDisableShader = false;

  @override
  State<InteractiveBookPageView> createState() => _InteractiveBookPageViewState();
}

class _InteractiveBookPageViewState extends State<InteractiveBookPageView>
    with SingleTickerProviderStateMixin {
  static Future<ui.FragmentProgram>? _loadingProgram;
  static ui.FragmentProgram? _cachedProgram;
  static final ui.ImageFilter _identityFilter =
      ui.ImageFilter.matrix(Matrix4.identity().storage);

  late int _page = widget.controller?._page.clamp(0, _maxPageIndex) ??
      widget.initialPage.clamp(0, _maxPageIndex);
  final Map<int, GlobalKey> _pageKeys = <int, GlobalKey>{};
  ui.FragmentShader? _shader;
  _ActiveTurn? _turn;
  late final AnimationController _settleController =
      AnimationController(vsync: this);
  Size _size = Size.zero;

  double? _pendingDragStartX;
  double _pendingFingerY = 0;

  int get _maxPageIndex => math.max(0, widget.itemCount - 1);
  bool get _hasNext => _page < widget.itemCount - 1;
  bool get _hasPrevious => _page > 0;
  bool get _isLiveShader => ui.ImageFilter.isShaderFilterSupported;

  @override
  void initState() {
    super.initState();
    widget.controller?._attach(this);
    if (InteractiveBookPageView.debugDisableShader) return;
    final cached = _cachedProgram;
    if (cached != null) {
      _shader = cached.fragmentShader();
      return;
    }
    (_loadingProgram ??= _loadShaderProgram()).then(
      (program) {
        _cachedProgram = program;
        if (mounted) {
          setState(() => _shader ??= program.fragmentShader());
        }
      },
      onError: (Object _) {
        _loadingProgram = null;
      },
    );
  }

  static Future<ui.FragmentProgram> _loadShaderProgram() async {
    try {
      return await ui.FragmentProgram.fromAsset(
        'packages/paper_curl/shaders/page_curl.frag',
      );
    } on Object {
      return ui.FragmentProgram.fromAsset('shaders/page_curl.frag');
    }
  }

  @override
  void didUpdateWidget(covariant InteractiveBookPageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._detach(this);
      widget.controller?._attach(this);
    }
    if (_page >= widget.itemCount) {
      _page = _maxPageIndex;
    }
    if (!widget.enableGestures && _turn != null && !_settleController.isAnimating) {
      unawaited(_settleTurn(_turn!, commit: false));
    }
  }

  @override
  void dispose() {
    widget.controller?._detach(this);
    _settleController.dispose();
    _turn?.image?.dispose();
    _shader?.dispose();
    super.dispose();
  }

  GlobalKey _keyFor(int index) => _pageKeys.putIfAbsent(index, GlobalKey.new);

  Offset _cornerFor(double y) {
    final h = _size.height;
    if (y < h * 0.25) return Offset(_size.width, 0);
    if (y > h * 0.75) return Offset(_size.width, h);
    return Offset(_size.width, y.clamp(0.0, h));
  }

  ui.Image? _captureSnapshot(int index) {
    final boundary = _keyFor(index).currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary || !boundary.hasSize) return null;
    try {
      return boundary.toImageSync(
        pixelRatio: MediaQuery.devicePixelRatioOf(context).clamp(1.0, 2.0),
      );
    } on Object {
      return null;
    }
  }

  void _beginTurn({
    required bool forward,
    required double dragStartX,
    required double fingerY,
    double initialProgress = 0.0,
  }) {
    if (_size.isEmpty) return;
    if (forward ? !_hasNext : !_hasPrevious) return;

    final index = forward ? _page : _page - 1;
    final ui.Image? snapshot =
        (_shader != null && !_isLiveShader) ? _captureSnapshot(index) : null;

    setState(() {
      _turn = _ActiveTurn(
        forward: forward,
        pageIndex: index,
        corner: _cornerFor(fingerY),
        dragStartX: dragStartX,
        progressAtDragStart: initialProgress,
        fingerY: fingerY.clamp(0.0, _size.height),
        progress: initialProgress,
        image: snapshot,
      );
    });
    widget.controller?._changed();
  }

  void _onDragStart(DragStartDetails details) {
    final turn = _turn;
    if (turn != null) {
      // Hareket halindeki sayfayı havada yakala.
      _settleController.stop();
      turn
        ..dragStartX = details.localPosition.dx
        ..progressAtDragStart = turn.progress
        ..fingerY = details.localPosition.dy.clamp(0.0, _size.height);
      _pendingDragStartX = null;
      return;
    }
    _pendingDragStartX = details.localPosition.dx;
    _pendingFingerY = details.localPosition.dy;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_size.isEmpty || _settleController.isAnimating) return;

    var turn = _turn;
    if (turn == null) {
      final startX = _pendingDragStartX;
      if (startX == null) return;
      final dx = details.localPosition.dx - startX;
      if (dx.abs() < 3.0) return;

      final forward = dx < 0;
      if (forward ? !_hasNext : !_hasPrevious) return;
      _beginTurn(
        forward: forward,
        dragStartX: startX,
        fingerY: _pendingFingerY,
      );
      _pendingDragStartX = null;
      turn = _turn;
      if (turn == null) return;
    }

    final deltaProgress = BookPageTurnPhysics.computeDragProgress(
      forward: turn.forward,
      dragStartX: turn.dragStartX,
      currentX: details.localPosition.dx,
      width: _size.width,
    );
    // Mid-turn catch desteği: ters yöne sürükleme de ilerlemeyi azaltır.
    final signedDelta = turn.forward
        ? (turn.dragStartX - details.localPosition.dx)
        : (details.localPosition.dx - turn.dragStartX);
    final nextProgress = signedDelta >= 0
        ? (turn.progressAtDragStart + deltaProgress).clamp(0.0, 1.0)
        : (turn.progressAtDragStart -
                BookPageTurnPhysics.computeDragProgress(
                  forward: !turn.forward,
                  dragStartX: turn.dragStartX,
                  currentX: details.localPosition.dx,
                  width: _size.width,
                ))
            .clamp(0.0, 1.0);

    setState(() {
      turn!.fingerY = details.localPosition.dy.clamp(0.0, _size.height);
      turn.progress = nextProgress;
    });
  }

  void _onDragEnd(DragEndDetails details) {
    _pendingDragStartX = null;
    final turn = _turn;
    if (turn == null) return;

    final vx = details.velocity.pixelsPerSecond.dx;
    final commit = BookPageTurnPhysics.shouldCommitTurn(
      forward: turn.forward,
      progress: turn.progress,
      velocityX: vx,
    );
    unawaited(_settleTurn(turn, commit: commit));
  }

  void _onDragCancel() {
    _pendingDragStartX = null;
    final turn = _turn;
    if (turn != null && !_settleController.isAnimating) {
      unawaited(_settleTurn(turn, commit: false));
    }
  }

  Future<void> _settleTurn(_ActiveTurn turn, {required bool commit}) async {
    final startP = turn.progress;
    final targetP = commit ? 1.0 : 0.0;
    final distance = (targetP - startP).abs();

    if (commit) {
      widget.onTurnCommitted?.call(turn.forward);
    } else if (startP > 0.04) {
      widget.onTurnCancelled?.call();
    }

    if (distance < 0.005) {
      _finishTurn(turn, commit: commit);
      return;
    }

    _settleController
      ..duration = widget.duration * distance.clamp(0.22, 1.0)
      ..value = 0;

    void tick() {
      final t = Curves.easeOutCubic.transform(_settleController.value);
      setState(() {
        turn.progress = startP + (targetP - startP) * t;
      });
    }

    _settleController.addListener(tick);
    try {
      await _settleController.forward().orCancel;
    } on TickerCanceled {
      return;
    } finally {
      _settleController.removeListener(tick);
    }
    if (!identical(_turn, turn)) return;
    _finishTurn(turn, commit: commit);
  }

  void _finishTurn(_ActiveTurn turn, {required bool commit}) {
    final previousPage = _page;
    setState(() {
      if (commit) {
        _page = (turn.forward ? _page + 1 : _page - 1).clamp(0, _maxPageIndex);
      }
      _turn = null;
    });
    if (turn.image != null) {
      final img = turn.image;
      SchedulerBinding.instance.addPostFrameCallback((_) => img?.dispose());
    }
    widget.controller?._changed();
    if (commit && _page != previousPage) {
      widget.onPageChanged?.call(_page);
    }
  }

  Future<void> _turnByCode({required bool forward}) async {
    if (_turn != null) return;
    if (forward ? !_hasNext : !_hasPrevious) return;
    _beginTurn(
      forward: forward,
      dragStartX: forward ? _size.width * 0.85 : _size.width * 0.15,
      fingerY: _size.height * 0.72,
      initialProgress: 0.01,
    );
    final turn = _turn;
    if (turn != null) {
      await _settleTurn(turn, commit: true);
    }
  }

  void _jumpTo(int page) {
    _settleController.stop();
    final oldTurn = _turn;
    setState(() {
      _page = page.clamp(0, _maxPageIndex);
      _turn = null;
    });
    if (oldTurn?.image != null) {
      final img = oldTurn!.image;
      SchedulerBinding.instance.addPostFrameCallback((_) => img?.dispose());
    }
    widget.controller?._changed();
  }

  Color get _effectiveBackColor {
    if (widget.backColor != null) return widget.backColor!;
    final base = widget.pageColor ?? Theme.of(context).colorScheme.surface;
    return Color.lerp(base, const Color(0xFFE9DFC9), 0.35)!;
  }

  Widget _pageSlot(int index, {bool visible = true, ui.ImageFilter? curlFilter}) {
    final color = widget.pageColor ?? Theme.of(context).colorScheme.surface;
    return Positioned.fill(
      key: ValueKey<int>(index),
      child: ImageFiltered(
        enabled: curlFilter != null,
        imageFilter: curlFilter ?? _identityFilter,
        child: Visibility(
          visible: visible,
          maintainState: true,
          maintainAnimation: true,
          maintainSize: true,
          child: RepaintBoundary(
            key: _keyFor(index),
            child: ColoredBox(
              color: color,
              child: widget.itemBuilder(context, index),
            ),
          ),
        ),
      ),
    );
  }

  ({CurlGeometry geometry, double shadow, double open}) _computeShape(
    _ActiveTurn turn,
  ) {
    final open = (turn.forward ? turn.progress : (1.0 - turn.progress))
        .clamp(0.0, 1.0);
    final touchX = _size.width * (1.0 - 2.0 * open);
    final yPull = (turn.fingerY - turn.corner.dy) * 0.25 * math.sin(math.pi * open);
    final touch = Offset(touchX, (turn.corner.dy + yPull).clamp(0.0, _size.height));
    final geometry = CurlGeometry.fromCorner(
      size: _size,
      corner: turn.corner,
      touch: touch,
      maxRadius: widget.maxRadius,
    );
    final startFade = (open / 0.06).clamp(0.0, 1.0);
    final endFade = ((1.0 - open) / 0.18).clamp(0.0, 1.0);
    return (
      geometry: geometry,
      shadow: widget.shadow * math.min(startFade, endFade),
      open: open,
    );
  }

  Widget _buildFallbackPeelOverlay(_ActiveTurn turn, double open) {
    final foldX = _size.width * (1.0 - open);
    final shadowFade = math.min(
      (open / 0.06).clamp(0.0, 1.0),
      ((1.0 - open) / 0.18).clamp(0.0, 1.0),
    );
    final shadowWidth = 34.0 + 30.0 * math.sin(math.pi * open);
    final flapWidth = math.min(_size.width * 0.45, (_size.width - foldX) * 0.62);
    final backColor = _effectiveBackColor;
    final pageColor = widget.pageColor ?? Theme.of(context).colorScheme.surface;

    return Positioned.fill(
      key: const ValueKey<String>('fallback_peel'),
      child: IgnorePointer(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Alttaki sayfaya düşen kıvrım gölgesi
            Positioned(
              left: foldX,
              top: 0,
              bottom: 0,
              width: shadowWidth,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withValues(alpha: 0.36 * shadowFade * widget.shadow),
                      Colors.black.withValues(alpha: 0.10 * shadowFade * widget.shadow),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            // Kıvrılan yaprağın arkadaki görünen düz bölümü
            if (foldX > 0.5)
              Positioned.fill(
                child: ClipRect(
                  clipper: _HorizontalSliceClipper(maxWidth: foldX),
                  child: _pageSlotContentOnly(turn.pageIndex),
                ),
              ),
            // Ön yüzün silindirik gölge geçişi
            if (foldX > 2)
              Positioned(
                left: math.max(0, foldX - 28),
                top: 0,
                bottom: 0,
                width: math.min(28, foldX),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.20 * shadowFade * widget.shadow),
                      ],
                    ),
                  ),
                ),
              ),
            // Çevrilen sayfanın arka yüzü ve sol gölgesi
            if (flapWidth > 2) ...[
              Positioned(
                left: foldX - flapWidth - 18,
                top: 0,
                bottom: 0,
                width: 18,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.22 * shadowFade * widget.shadow),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: foldX - flapWidth,
                top: 0,
                bottom: 0,
                width: flapWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        backColor,
                        Color.lerp(backColor, pageColor, 0.55)!,
                        backColor,
                        Color.lerp(backColor, Colors.black, 0.16)!,
                      ],
                      stops: const [0.0, 0.62, 0.88, 1.0],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _pageSlotContentOnly(int index) {
    final color = widget.pageColor ?? Theme.of(context).colorScheme.surface;
    return ColoredBox(
      color: color,
      child: widget.itemBuilder(context, index),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.itemCount == 0) return const SizedBox.expand();

    return LayoutBuilder(
      builder: (context, constraints) {
        _size = constraints.biggest;
        final turn = _turn;
        final shader = _shader;
        final children = <Widget>[];

        if (turn == null) {
          if (_hasPrevious) children.add(_pageSlot(_page - 1));
          if (_hasNext) children.add(_pageSlot(_page + 1));
          children.add(_pageSlot(_page));
        } else {
          final shape = _computeShape(turn);
          final underIndex = turn.forward ? _page + 1 : _page;
          final otherIndex = turn.forward ? _page - 1 : _page + 1;

          if (shader != null && _isLiveShader) {
            configureCurlShader(
              shader,
              size: _size,
              geometry: shape.geometry,
              backColor: _effectiveBackColor,
              ink: widget.ink,
              shadow: shape.shadow,
              liveInput: true,
            );
            final filter = ui.ImageFilter.shader(shader);
            if (otherIndex >= 0 && otherIndex < widget.itemCount) {
              children.add(_pageSlot(otherIndex, visible: false));
            }
            children
              ..add(_pageSlot(underIndex))
              ..add(_pageSlot(turn.pageIndex, curlFilter: filter));
          } else if (shader != null && turn.image != null) {
            if (otherIndex >= 0 && otherIndex < widget.itemCount) {
              children.add(_pageSlot(otherIndex, visible: false));
            }
            children
              ..add(_pageSlot(underIndex))
              ..add(_pageSlot(turn.pageIndex, visible: false))
              ..add(
                Positioned.fill(
                  key: const ValueKey<String>('shader_curl'),
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: PageCurlPainter(
                        shader: shader,
                        image: turn.image!,
                        geometry: shape.geometry,
                        backColor: _effectiveBackColor,
                        ink: widget.ink,
                        shadow: shape.shadow,
                      ),
                    ),
                  ),
                ),
              );
          } else {
            if (otherIndex >= 0 && otherIndex < widget.itemCount) {
              children.add(_pageSlot(otherIndex, visible: false));
            }
            children
              ..add(_pageSlot(underIndex))
              ..add(_pageSlot(turn.pageIndex, visible: false))
              ..add(_buildFallbackPeelOverlay(turn, shape.open));
          }
        }

        final stack = ClipRect(child: Stack(children: children));
        if (!widget.enableGestures) return stack;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: _onDragStart,
          onHorizontalDragUpdate: _onDragUpdate,
          onHorizontalDragEnd: _onDragEnd,
          onHorizontalDragCancel: _onDragCancel,
          child: stack,
        );
      },
    );
  }
}

class _HorizontalSliceClipper extends CustomClipper<Rect> {
  const _HorizontalSliceClipper({required this.maxWidth});

  final double maxWidth;

  @override
  Rect getClip(Size size) {
    return Rect.fromLTWH(0, 0, maxWidth.clamp(0.0, size.width), size.height);
  }

  @override
  bool shouldReclip(_HorizontalSliceClipper oldClipper) {
    return oldClipper.maxWidth != maxWidth;
  }
}
