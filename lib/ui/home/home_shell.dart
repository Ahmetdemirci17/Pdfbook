import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../controllers/library_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../models/book.dart';
import '../library/library_screen.dart';
import '../reader/reader_screen.dart';
import '../settings/settings_screen.dart';

/// Kitaplık, Favoriler ve Ayarlar sekmelerini ve Android "Birlikte Aç" kanalını barındıran ana kabuk.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.libraryController,
    required this.settingsController,
  });

  final LibraryController libraryController;
  final SettingsController settingsController;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const MethodChannel _openPdfChannel =
      MethodChannel('com.ahmetdemirci.pdfbook/open_pdf');

  int _currentTab = 0;

  @override
  void initState() {
    super.initState();
    _setupExternalPdfHandler();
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
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      LibraryScreen(
        libraryController: widget.libraryController,
        favoritesOnly: false,
        onImportTap: _handleImportPdf,
        onOpenBook: _openBook,
      ),
      LibraryScreen(
        libraryController: widget.libraryController,
        favoritesOnly: true,
        onImportTap: _handleImportPdf,
        onOpenBook: _openBook,
      ),
      SettingsScreen(
        settingsController: widget.settingsController,
        libraryController: widget.libraryController,
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentTab,
        children: pages,
      ),
      floatingActionButton: _currentTab == 2
          ? null
          : ListenableBuilder(
              listenable: widget.libraryController,
              builder: (context, _) {
                final importing = widget.libraryController.isImporting;
                return FloatingActionButton.extended(
                  onPressed: importing ? null : _handleImportPdf,
                  icon: importing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_rounded),
                  label: Text(importing ? 'Ekleniyor…' : 'PDF Ekle'),
                );
              },
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentTab,
        onDestinationSelected: (index) => setState(() => _currentTab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.auto_stories_outlined),
            selectedIcon: Icon(Icons.auto_stories_rounded),
            label: 'Kitaplık',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border_rounded),
            selectedIcon: Icon(Icons.favorite_rounded),
            label: 'Favoriler',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Ayarlar',
          ),
        ],
      ),
    );
  }
}
