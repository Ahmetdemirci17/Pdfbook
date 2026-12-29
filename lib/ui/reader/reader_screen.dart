import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../controllers/library_controller.dart';
import '../../controllers/reader_controller.dart';
import '../../controllers/reading_stats_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../data/page_sound_service.dart';
import '../../models/book.dart';
import '../../models/reader_settings.dart';
import '../../theme/app_theme.dart';
import '../../theme/reading_light_engine.dart';
import 'bookmarks_sheet.dart';
import 'interactive_book_page_view.dart';
import 'page_thumbnails_sheet.dart';
import 'pdf_page_widget.dart';
import 'reader_appearance_sheet.dart';

/// Tam ekran, Google Play Kitaplar benzeri PDF okuyucu ekranı.
class ReaderScreen extends StatefulWidget {
  const ReaderScreen({
    super.key,
    required this.book,
    required this.libraryController,
    required this.settingsController,
    this.statsController,
  });

  final Book book;
  final LibraryController libraryController;
  final SettingsController settingsController;
  final ReadingStatsController? statsController;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> with WidgetsBindingObserver {
  late final ReaderController _readerController;
  late InteractiveBookPageController _curlController;
  late PageController _slideController;
  late ScrollController _verticalController;

  PageTurnMode? _lastTurnMode;
  bool _showHud = false;
  bool _isZoomed = false;
  bool _brightnessOverridden = false;
  double _sliderValue = 1;
  bool _isScrubbing = false;
  bool _suppressNextSlideSound = false;
  bool _goalCelebratedThisSession = false;
  bool _wasGoalCompletedOnOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _readerController = ReaderController(
      book: widget.book,
      libraryController: widget.libraryController,
      statsController: widget.statsController,
      minPageReadSeconds: widget.settingsController.settings.minPageReadSeconds,
    );
    _sliderValue = widget.book.clampedPage.toDouble();
    final initialIndex = (widget.book.clampedPage - 1).clamp(0, 999999);
    _curlController = InteractiveBookPageController(initialPage: initialIndex);
    _slideController = PageController(initialPage: initialIndex);
    _verticalController = ScrollController()..addListener(_onVerticalScroll);

    final stats = widget.statsController;
    if (stats != null) {
      _wasGoalCompletedOnOpen = stats
          .summary(dailyPageGoal: widget.settingsController.settings.dailyPageGoal)
          .isGoalCompleted;
      stats.addListener(_onStatsChanged);
    }

    _lastTurnMode = widget.settingsController.settings.pageTurnMode;
    widget.settingsController.addListener(_onSettingsChanged);
    _readerController.addListener(_onReaderChanged);

    unawaited(_applySystemUi());
    unawaited(_applyWakelock());
    unawaited(_applyBrightness());
    unawaited(_readerController.open());
  }

  void _onStatsChanged() {
    final stats = widget.statsController;
    if (stats == null || !mounted) return;
    final goal = widget.settingsController.settings.dailyPageGoal;
    final summary = stats.summary(dailyPageGoal: goal);
    if (!_wasGoalCompletedOnOpen &&
        !_goalCelebratedThisSession &&
        summary.isGoalCompleted) {
      _goalCelebratedThisSession = true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Harika! Günlük $goal sayfa hedefine ulaştın.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    setState(() {});
  }

  void _onSettingsChanged() {
    final s = widget.settingsController.settings;
    _readerController.updateMinPageReadSeconds(s.minPageReadSeconds);
    final mode = s.pageTurnMode;
    if (mode != _lastTurnMode) {
      _lastTurnMode = mode;
      final index = (_readerController.currentPage - 1).clamp(0, _maxIndex);
      if (mode == PageTurnMode.curl) {
        _curlController.dispose();
        _curlController = InteractiveBookPageController(initialPage: index);
      } else if (mode == PageTurnMode.slide) {
        _slideController.dispose();
        _slideController = PageController(initialPage: index);
      }
      _isZoomed = false;
      if (mounted) setState(() {});
    }
    unawaited(_applyWakelock());
    unawaited(_applyBrightness());
  }

  void _onReaderChanged() {
    if (!_isScrubbing) {
      _sliderValue = _readerController.currentPage.toDouble();
    }
    if (mounted) setState(() {});
  }

  void _onVerticalScroll() {
    if (widget.settingsController.settings.pageTurnMode != PageTurnMode.verticalScroll) return;
    if (!_verticalController.hasClients || _readerController.totalPages <= 0) return;
    final maxScroll = _verticalController.position.maxScrollExtent;
    if (maxScroll <= 0) return;
    final ratio = (_verticalController.offset / maxScroll).clamp(0.0, 1.0);
    final approxPage = (ratio * (_readerController.totalPages - 1)).round() + 1;
    if (approxPage != _readerController.currentPage) {
      _readerController.setCurrentPage(approxPage, prefetchWidth: _prefetchWidth);
    }
  }

  int get _maxIndex {
    final total = _readerController.totalPages;
    return total > 0 ? total - 1 : 0;
  }

  double get _prefetchWidth {
    if (!mounted) return 1080;
    final mq = MediaQuery.of(context);
    return mq.size.width * mq.devicePixelRatio.clamp(1.5, 2.5);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _readerController.pauseSession();
    } else if (state == AppLifecycleState.resumed) {
      _readerController.resumeSession();
      unawaited(_applySystemUi());
    }
  }

  Future<void> _applySystemUi() async {
    try {
      await SystemChrome.setEnabledSystemUIMode(
        _showHud ? SystemUiMode.edgeToEdge : SystemUiMode.immersiveSticky,
      );
    } catch (_) {
      // Platform desteği olmayan test ortamlarında yoksay.
    }
  }

  Future<void> _applyWakelock() async {
    try {
      await WakelockPlus.toggle(enable: widget.settingsController.settings.keepScreenOn);
    } catch (_) {
      // Test ortamlarında yoksay.
    }
  }

  Future<void> _applyBrightness() async {
    final s = widget.settingsController.settings;
    try {
      if (s.useSystemBrightness) {
        if (_brightnessOverridden) {
          await ScreenBrightness.instance.resetApplicationScreenBrightness();
          _brightnessOverridden = false;
        }
      } else {
        await ScreenBrightness.instance.setApplicationScreenBrightness(s.brightness);
        _brightnessOverridden = true;
      }
    } catch (_) {
      // Test ortamlarında yoksay.
    }
  }

  void _toggleHud() {
    setState(() => _showHud = !_showHud);
    unawaited(_applySystemUi());
  }

  void _playTurnSound({required bool forward}) {
    if (!widget.settingsController.settings.pageTurnSoundEnabled) return;
    if (forward) {
      PageSoundService.playTurnForward();
    } else {
      PageSoundService.playTurnBackward();
    }
  }

  void _playCancelSound() {
    if (!widget.settingsController.settings.pageTurnSoundEnabled) return;
    PageSoundService.playTurnCancel();
  }

  void _goNextPage() {
    if (_readerController.currentPage >= _readerController.totalPages) return;
    final mode = widget.settingsController.settings.pageTurnMode;
    if (mode == PageTurnMode.curl) {
      unawaited(_curlController.nextPage());
    } else if (mode == PageTurnMode.slide && _slideController.hasClients) {
      unawaited(
        _slideController.nextPage(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        ),
      );
    } else if (mode == PageTurnMode.fade) {
      _playTurnSound(forward: true);
      _readerController.setCurrentPage(
        _readerController.currentPage + 1,
        prefetchWidth: _prefetchWidth,
      );
    }
  }

  void _goPreviousPage() {
    if (_readerController.currentPage <= 1) return;
    final mode = widget.settingsController.settings.pageTurnMode;
    if (mode == PageTurnMode.curl) {
      unawaited(_curlController.previousPage());
    } else if (mode == PageTurnMode.slide && _slideController.hasClients) {
      unawaited(
        _slideController.previousPage(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        ),
      );
    } else if (mode == PageTurnMode.fade) {
      _playTurnSound(forward: false);
      _readerController.setCurrentPage(
        _readerController.currentPage - 1,
        prefetchWidth: _prefetchWidth,
      );
    }
  }

  void _jumpToPage(int pageNumber, {bool recordJumpHistory = true}) {
    final total = _readerController.totalPages;
    if (total <= 0) return;
    final target = pageNumber.clamp(1, total);
    _readerController.setCurrentPage(
      target,
      recordJumpHistory: recordJumpHistory,
      prefetchWidth: _prefetchWidth,
    );
    final index = target - 1;
    final mode = widget.settingsController.settings.pageTurnMode;
    if (mode == PageTurnMode.curl) {
      _curlController.jumpToPage(index);
    } else if (mode == PageTurnMode.slide && _slideController.hasClients) {
      _suppressNextSlideSound = true;
      _slideController.jumpToPage(index);
    } else if (mode == PageTurnMode.verticalScroll && _verticalController.hasClients) {
      final maxScroll = _verticalController.position.maxScrollExtent;
      final ratio = total > 1 ? index / (total - 1) : 0.0;
      _verticalController.jumpTo(maxScroll * ratio);
    }
  }

  void _handleTapZone(TapUpDetails details, double width) {
    if (_isZoomed) {
      _toggleHud();
      return;
    }
    final mode = widget.settingsController.settings.pageTurnMode;
    if (mode == PageTurnMode.verticalScroll) {
      _toggleHud();
      return;
    }
    final dx = details.localPosition.dx;
    if (dx < width * 0.24) {
      _goPreviousPage();
    } else if (dx > width * 0.76) {
      _goNextPage();
    } else {
      _toggleHud();
    }
  }

  void _openAppearanceSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ReaderAppearanceSheet(
        settingsController: widget.settingsController,
        onBrightnessChanged: (v) => unawaited(widget.settingsController.setBrightness(v)),
        onUseSystemBrightnessChanged: (v) =>
            unawaited(widget.settingsController.setUseSystemBrightness(v)),
      ),
    );
  }

  void _openBookmarksSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BookmarksSheet(
        readerController: _readerController,
        onJumpToPage: (page) => _jumpToPage(page),
      ),
    );
  }

  void _openThumbnailsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => PageThumbnailsSheet(
        readerController: _readerController,
        colorMode: widget.settingsController.settings.colorMode,
        onJumpToPage: (page) => _jumpToPage(page),
      ),
    );
  }

  Future<void> _showJumpToPageDialog() async {
    final total = _readerController.totalPages;
    if (total <= 0) return;
    final textController = TextEditingController(text: '${_readerController.currentPage}');
    final picked = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sayfaya Git'),
        content: TextField(
          controller: textController,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Sayfa numarası (1 – $total)',
          ),
          onSubmitted: (value) {
            final parsed = int.tryParse(value.trim());
            Navigator.of(context).pop(parsed);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = int.tryParse(textController.text.trim());
              Navigator.of(context).pop(parsed);
            },
            child: const Text('Git'),
          ),
        ],
      ),
    );
    textController.dispose();
    if (picked != null && picked >= 1 && picked <= total) {
      _jumpToPage(picked);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.settingsController.removeListener(_onSettingsChanged);
    widget.statsController?.removeListener(_onStatsChanged);
    _readerController.removeListener(_onReaderChanged);
    _readerController.dispose();
    _curlController.dispose();
    _slideController.dispose();
    _verticalController.dispose();
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    unawaited(WakelockPlus.disable().catchError((_) {}));
    if (_brightnessOverridden) {
      unawaited(
        ScreenBrightness.instance
            .resetApplicationScreenBrightness()
            .catchError((_) {}),
      );
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.settingsController.settings;
    final spec = ReadingLightEngine.specFor(settings.colorMode);
    final nightIntensity = settings.effectiveNightLightIntensity(DateTime.now());

    return Scaffold(
      backgroundColor: spec.pageBackground,
      body: ReadingLightOverlay(
        colorMode: settings.colorMode,
        nightLightIntensity: nightIntensity,
        extraDim: settings.extraDim,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _buildReaderBody(settings, spec),
            if (!_readerController.isLoading && _readerController.errorMessage == null) ...[
              _buildTopHud(spec),
              _buildBottomHud(spec),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildReaderBody(ReaderSettings settings, ReadingColorSpec spec) {
    if (_readerController.isLoading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: spec.hudForeground.withValues(alpha: 0.65)),
            const SizedBox(height: 14),
            Text(
              'Kitap açılıyor…',
              style: TextStyle(color: spec.hudForeground.withValues(alpha: 0.75)),
            ),
          ],
        ),
      );
    }

    final error = _readerController.errorMessage;
    if (error != null || _readerController.cache == null || _readerController.totalPages <= 0) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline_rounded, size: 46, color: spec.hudForeground.withValues(alpha: 0.7)),
              const SizedBox(height: 14),
              Text(
                error ?? 'Bu PDF boş görünüyor.',
                style: TextStyle(color: spec.hudForeground),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Kitaplığa Dön'),
              ),
            ],
          ),
        ),
      );
    }

    final cache = _readerController.cache!;
    final total = _readerController.totalPages;

    Widget buildPage(int index) {
      return PdfPageWidget(
        cache: cache,
        pageNumber: index + 1,
        colorMode: settings.colorMode,
        onZoomChanged: (zoomed) {
          if (_isZoomed != zoomed && mounted) {
            setState(() => _isZoomed = zoomed);
          }
        },
      );
    }

    Widget viewer;
    switch (settings.pageTurnMode) {
      case PageTurnMode.curl:
        viewer = InteractiveBookPageView(
          key: ValueKey('curl_${settings.colorMode.name}'),
          controller: _curlController,
          itemCount: total,
          pageColor: spec.pageBackground,
          backColor: spec.pageBackColor,
          ink: spec.isDark ? 0.08 : 0.14,
          shadow: spec.isDark ? 0.45 : 0.9,
          enableGestures: !_isZoomed,
          onTurnCommitted: (forward) => _playTurnSound(forward: forward),
          onTurnCancelled: _playCancelSound,
          onPageChanged: (index) {
            _readerController.setCurrentPage(index + 1, prefetchWidth: _prefetchWidth);
          },
          itemBuilder: (_, index) => buildPage(index),
        );
        break;
      case PageTurnMode.slide:
        viewer = PageView.builder(
          controller: _slideController,
          itemCount: total,
          physics: _isZoomed
              ? const NeverScrollableScrollPhysics()
              : const BouncingScrollPhysics(),
          onPageChanged: (index) {
            final previous = _readerController.currentPage;
            final next = index + 1;
            if (_suppressNextSlideSound) {
              _suppressNextSlideSound = false;
            } else if (next != previous) {
              _playTurnSound(forward: next > previous);
            }
            _readerController.setCurrentPage(next, prefetchWidth: _prefetchWidth);
          },
          itemBuilder: (_, index) => buildPage(index),
        );
        break;
      case PageTurnMode.fade:
        viewer = GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragEnd: _isZoomed
              ? null
              : (details) {
                  final v = details.primaryVelocity ?? 0;
                  if (v < -250) {
                    _goNextPage();
                  } else if (v > 250) {
                    _goPreviousPage();
                  }
                },
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: SizedBox.expand(
              key: ValueKey('fade_${_readerController.currentPage}'),
              child: buildPage(_readerController.currentPage - 1),
            ),
          ),
        );
        break;
      case PageTurnMode.verticalScroll:
        viewer = ListView.separated(
          controller: _verticalController,
          padding: const EdgeInsets.symmetric(vertical: 12),
          itemCount: total,
          separatorBuilder: (_, _) => Divider(
            height: 12,
            thickness: 1,
            color: spec.hudForeground.withValues(alpha: 0.08),
          ),
          itemBuilder: (context, index) {
            final pageWidth = MediaQuery.of(context).size.width;
            return SizedBox(
              width: pageWidth,
              height: pageWidth * 1.414,
              child: buildPage(index),
            );
          },
        );
        break;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTapUp: (details) => _handleTapZone(details, constraints.maxWidth),
          child: viewer,
        );
      },
    );
  }

  Widget _buildTopHud(ReadingColorSpec spec) {
    final isBookmarked = _readerController.isCurrentPageBookmarked;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: IgnorePointer(
        ignoring: !_showHud,
        child: AnimatedSlide(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          offset: _showHud ? Offset.zero : const Offset(0, -1),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: _showHud ? 1 : 0,
            child: Container(
              decoration: BoxDecoration(
                color: spec.hudBackground,
                border: Border(
                  bottom: BorderSide(
                    color: spec.hudForeground.withValues(alpha: 0.10),
                  ),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: SizedBox(
                  height: 58,
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Geri',
                        icon: Icon(Icons.arrow_back_rounded, color: spec.hudForeground),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      Expanded(
                        child: Text(
                          widget.book.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: spec.hudForeground,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Yer İmi',
                        icon: Icon(
                          isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                          color: spec.hudForeground,
                        ),
                        onPressed: () => unawaited(_readerController.toggleBookmarkOnCurrentPage()),
                      ),
                      IconButton(
                        tooltip: 'Sayfalar',
                        icon: Icon(Icons.grid_view_rounded, color: spec.hudForeground),
                        onPressed: _openThumbnailsSheet,
                      ),
                      IconButton(
                        tooltip: 'Görünüm ve Okuma Işığı',
                        icon: Text(
                          'Aa',
                          style: TextStyle(
                            color: spec.hudForeground,
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                          ),
                        ),
                        onPressed: _openAppearanceSheet,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomHud(ReadingColorSpec spec) {
    final total = _readerController.totalPages;
    final current = _readerController.currentPage;
    final jumpBackPage = _readerController.previousJumpPage;
    final nightActive = widget.settingsController.settings.isNightLightActive(DateTime.now());
    final goal = widget.settingsController.settings.dailyPageGoal;
    final statsSummary = widget.statsController?.summary(dailyPageGoal: goal);
    final successColor = AppTheme.successColor(
      spec.isDark ? Brightness.dark : Brightness.light,
    );

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: IgnorePointer(
        ignoring: !_showHud,
        child: AnimatedSlide(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          offset: _showHud ? Offset.zero : const Offset(0, 1),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: _showHud ? 1 : 0,
            child: Container(
              decoration: BoxDecoration(
                color: spec.hudBackground,
                border: Border(
                  top: BorderSide(
                    color: spec.hudForeground.withValues(alpha: 0.10),
                  ),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (jumpBackPage != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: ActionChip(
                            avatar: const Icon(Icons.undo_rounded, size: 16),
                            label: Text('Sayfa $jumpBackPage konumuna dön'),
                            onPressed: () {
                              final target = jumpBackPage;
                              _readerController.clearJumpHistory();
                              _jumpToPage(target, recordJumpHistory: false);
                            },
                          ),
                        ),
                      ),
                    Row(
                      children: [
                        InkWell(
                          onTap: _showJumpToPageDialog,
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                            child: Text(
                              '${_isScrubbing ? _sliderValue.round() : current} / $total',
                              style: TextStyle(
                                color: spec.hudForeground,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: total > 1
                              ? SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    activeTrackColor: spec.hudForeground,
                                    inactiveTrackColor:
                                        spec.hudForeground.withValues(alpha: 0.22),
                                    thumbColor: spec.hudForeground,
                                    overlayColor:
                                        spec.hudForeground.withValues(alpha: 0.14),
                                  ),
                                  child: Slider(
                                    value: _sliderValue.clamp(1.0, total.toDouble()),
                                    min: 1.0,
                                    max: total.toDouble(),
                                    divisions: total > 1 ? total - 1 : null,
                                    onChangeStart: (_) => setState(() => _isScrubbing = true),
                                    onChanged: (v) => setState(() => _sliderValue = v),
                                    onChangeEnd: (v) {
                                      setState(() => _isScrubbing = false);
                                      _jumpToPage(v.round());
                                    },
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                        Text(
                          '%${_readerController.progressPercent}',
                          style: TextStyle(
                            color: spec.hudForeground.withValues(alpha: 0.78),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        TextButton.icon(
                          onPressed: _openBookmarksSheet,
                          icon: Icon(Icons.bookmarks_outlined, size: 18, color: spec.hudForeground),
                          label: Text(
                            'Yer İmleri (${_readerController.bookmarks.length})',
                            style: TextStyle(color: spec.hudForeground, fontSize: 12),
                          ),
                        ),
                        const Spacer(),
                        if (statsSummary != null)
                          Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: (statsSummary.isGoalCompleted
                                      ? successColor
                                      : spec.hudForeground)
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  statsSummary.isGoalCompleted
                                      ? Icons.check_circle_rounded
                                      : Icons.flag_outlined,
                                  size: 13,
                                  color: statsSummary.isGoalCompleted
                                      ? successColor
                                      : spec.hudForeground.withValues(alpha: 0.8),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${statsSummary.todayPages}/$goal syf',
                                  style: TextStyle(
                                    color: statsSummary.isGoalCompleted
                                        ? successColor
                                        : spec.hudForeground.withValues(alpha: 0.85),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (nightActive)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Icon(
                              Icons.wb_twilight_rounded,
                              size: 16,
                              color: spec.hudForeground,
                            ),
                          ),
                        Text(
                          widget.settingsController.settings.pageTurnMode.label,
                          style: TextStyle(
                            color: spec.hudForeground.withValues(alpha: 0.7),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
