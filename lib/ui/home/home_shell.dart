import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../controllers/library_controller.dart';
import '../../controllers/reading_stats_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../models/book.dart';
import '../../theme/app_theme.dart';
import '../analytics/reading_analytics_screen.dart';
import '../library/library_screen.dart';
import '../reader/reader_screen.dart';
import '../settings/settings_screen.dart';
import 'home_dashboard_screen.dart';

/// Ana Sayfa, Kitaplık, İstatistik ve Ayarlar sekmelerini ve Android "Birlikte Aç" kanalını barındıran ana kabuk.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.libraryController,
    required this.settingsController,
    this.statsController,
  });

  final LibraryController libraryController;
  final SettingsController settingsController;
  final ReadingStatsController? statsController;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const MethodChannel _openPdfChannel =
      MethodChannel('com.ahmetdemirci.pdfbook/open_pdf');

  int _currentTab = 0;
  ReadingStatsController? _ownedStatsController;

  ReadingStatsController get _statsController =>
      widget.statsController ??
      (_ownedStatsController ??= ReadingStatsController(initialStats: const []));

  @override
  void initState() {
    super.initState();
    _setupExternalPdfHandler();
  }

  @override
  void dispose() {
    _ownedStatsController?.dispose();
    super.dispose();
  }

  void _setupExternalPdfHandler() {
    _openPdfChannel.setMethodCallHandler((call) async {
      if (call.method == 'onNewPdf') {
        final args = call.arguments;
        if (args is Map) {
          final path = args['path'] as String?;
          final name = args['name'] as String?;
          if (path != null && path.isNotEmpty) {
            await _importAndOpenExternalPdf(path, name);
          }
        }
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final initial = await _openPdfChannel.invokeMethod<Object?>('getInitialPdf');
        if (initial is Map) {
          final path = initial['path'] as String?;
          final name = initial['name'] as String?;
          if (path != null && path.isNotEmpty) {
            await _importAndOpenExternalPdf(path, name);
          }
        }
      } catch (_) {
        // Test ortamında veya kanal desteklenmiyorsa sessizce geç.
      }
    });
  }

  Future<void> _importAndOpenExternalPdf(String path, String? displayName) async {
    try {
      final book = await widget.libraryController.importExternalPdf(
        path,
        displayName: displayName,
      );
      if (!mounted) return;
      await _openBook(book);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PDF dosyası açılamadı. Dosya bozuk veya şifreli olabilir.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _handleImportPdf() async {
    try {
      final imported = await widget.libraryController.importPdfFiles();
      if (!mounted || imported.isEmpty) return;
      final message = imported.length == 1
          ? '"${imported.first.title}" kitaplığa eklendi'
          : '${imported.length} PDF kitaplığa eklendi';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          action: imported.length == 1
              ? SnackBarAction(
                  label: 'Aç',
                  onPressed: () => unawaited(_openBook(imported.first)),
                )
              : null,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PDF eklenemedi. Dosya bozuk veya şifreli olabilir.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openBook(Book book) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ReaderScreen(
          book: book,
          libraryController: widget.libraryController,
          settingsController: widget.settingsController,
          statsController: _statsController,
        ),
      ),
    );
  }

  void _selectTab(int index) {
    if (_currentTab == index) return;
    setState(() => _currentTab = index);
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = AppTheme.subtleBorder(Theme.of(context).brightness);
    final pages = [
      HomeDashboardScreen(
        libraryController: widget.libraryController,
        statsController: _statsController,
        settingsController: widget.settingsController,
        onImportTap: _handleImportPdf,
        onOpenBook: _openBook,
        onGoToLibrary: () => _selectTab(1),
        onGoToStats: () => _selectTab(2),
      ),
      LibraryScreen(
        libraryController: widget.libraryController,
        onImportTap: _handleImportPdf,
        onOpenBook: _openBook,
      ),
      ReadingAnalyticsScreen(
        libraryController: widget.libraryController,
        statsController: _statsController,
        settingsController: widget.settingsController,
        onOpenBook: _openBook,
      ),
      SettingsScreen(
        settingsController: widget.settingsController,
        libraryController: widget.libraryController,
        statsController: _statsController,
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentTab,
        children: pages,
      ),
      floatingActionButton: (_currentTab == 0 || _currentTab == 1)
          ? ListenableBuilder(
              listenable: widget.libraryController,
              builder: (context, _) {
                final importing = widget.libraryController.isImporting;
                final colors = Theme.of(context).colorScheme;
                return FloatingActionButton.extended(
                  onPressed: importing ? null : _handleImportPdf,
                  elevation: 1,
                  highlightElevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide.none,
                  ),
                  icon: importing
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colors.onPrimary,
                          ),
                        )
                      : const Icon(Icons.add_rounded),
                  label: Text(
                    importing ? 'Ekleniyor…' : 'PDF Ekle',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                );
              },
            )
          : null,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: borderColor, width: 1)),
        ),
        child: NavigationBar(
          selectedIndex: _currentTab,
          onDestinationSelected: _selectTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Ana Sayfa',
            ),
            NavigationDestination(
              icon: Icon(Icons.auto_stories_outlined),
              selectedIcon: Icon(Icons.auto_stories_rounded),
              label: 'Kitaplık',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart_rounded),
              label: 'İstatistik',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings_rounded),
              label: 'Ayarlar',
            ),
          ],
        ),
      ),
    );
  }
}
