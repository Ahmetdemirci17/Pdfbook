import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'controllers/library_controller.dart';
import 'controllers/reading_stats_controller.dart';
import 'controllers/settings_controller.dart';
import 'theme/app_theme.dart';
import 'ui/home/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final settingsController = SettingsController(prefs);
  final libraryController = LibraryController();
  final statsController = ReadingStatsController();
  unawaited(libraryController.loadBooks());
  unawaited(statsController.loadStats());

  runApp(
    PdfbookApp(
      settingsController: settingsController,
      libraryController: libraryController,
      statsController: statsController,
    ),
  );
}

/// Pdfbook uygulamasının kök widget'ı.
class PdfbookApp extends StatelessWidget {
  const PdfbookApp({
    super.key,
    required this.settingsController,
    required this.libraryController,
    this.statsController,
  });

  final SettingsController settingsController;
  final LibraryController libraryController;
  final ReadingStatsController? statsController;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settingsController,
      builder: (context, _) {
        return MaterialApp(
          title: 'Pdfbook',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: settingsController.themeMode,
          home: HomeShell(
            libraryController: libraryController,
            settingsController: settingsController,
            statsController: statsController,
          ),
        );
      },
    );
  }
}
