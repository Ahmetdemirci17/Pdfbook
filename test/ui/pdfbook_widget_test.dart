import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfbook/controllers/library_controller.dart';
import 'package:pdfbook/controllers/reading_stats_controller.dart';
import 'package:pdfbook/controllers/settings_controller.dart';
import 'package:pdfbook/main.dart';
import 'package:pdfbook/models/book.dart';
import 'package:pdfbook/models/daily_reading_stat.dart';
import 'package:pdfbook/models/reader_settings.dart';
import 'package:pdfbook/ui/reader/reader_appearance_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<SettingsController> createSettings() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    return SettingsController(prefs);
  }

  testWidgets('empty dashboard renders welcome, daily goal card, and chart', (tester) async {
    final settings = await createSettings();
    final library = LibraryController(initialBooks: const []);
    final stats = ReadingStatsController(initialStats: const []);

    await tester.pumpWidget(
      PdfbookApp(
        settingsController: settings,
        libraryController: library,
        statsController: stats,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kitaplığınız hazır'), findsOneWidget);
    expect(find.text('PDF Kitap Ekle'), findsOneWidget);
    expect(find.text('GÜNLÜK SAYFA HEDEFİ'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Okuma Zamanı Grafiği'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Okuma Zamanı Grafiği'), findsOneWidget);
    expect(find.text('Ana Sayfa'), findsOneWidget);
    expect(find.text('Kitaplık'), findsOneWidget);
    expect(find.text('İstatistik'), findsOneWidget);
    expect(find.text('Ayarlar'), findsOneWidget);
  });

  testWidgets('4-tab flow: goal sheet, library filters/search, and analytics screen', (tester) async {
    final settings = await createSettings();
    final now = DateTime(2026, 12, 29, 15, 0);
    final stats = ReadingStatsController(
      clock: () => now,
      initialStats: [
        DailyReadingStat(
          dateKey: '2026-12-29',
          readingSeconds: 1560,
          pagesRead: 14,
          updatedAt: now,
        ),
      ],
    );
    final library = LibraryController(
      initialBooks: [
        Book(
          id: 1,
          title: 'Suç ve Ceza',
          author: 'Dostoyevski',
          filePath: '/tmp/suc.pdf',
          totalPages: 400,
          currentPage: 120,
          isFavorite: true,
          readingSeconds: 3600,
          addedAt: DateTime(2026, 12, 20),
          lastOpenedAt: DateTime(2026, 12, 28),
        ),
        Book(
          id: 2,
          title: 'Simyacı',
          author: 'Paulo Coelho',
          filePath: '/tmp/simyaci.pdf',
          totalPages: 180,
          currentPage: 1,
          addedAt: DateTime(2026, 12, 22),
        ),
      ],
    );

    await tester.pumpWidget(
      PdfbookApp(
        settingsController: settings,
        libraryController: library,
        statsController: stats,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('OKUMAYA DEVAM ET'), findsOneWidget);
    expect(find.text('Suç ve Ceza'), findsWidgets);

    // Günlük hedef düzenleme paneli
    await tester.tap(find.text('Hedefi Düzenle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('30 syf'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hedefi Kaydet'));
    await tester.pumpAndSettle();
    expect(settings.settings.dailyPageGoal, 30);

    // Kitaplık sekmesi: Favoriler filtresi, liste görünümü ve arama
    await tester.tap(find.text('Kitaplık'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Favoriler'));
    await tester.pumpAndSettle();
    expect(find.text('Suç ve Ceza'), findsWidgets);
    expect(find.text('Simyacı'), findsNothing);

    await tester.tap(find.text('Tümü'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Liste Görünümü'));
    await tester.pumpAndSettle();
    expect(library.isGridView, isFalse);

    await tester.tap(find.byTooltip('Ara'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Simyacı');
    await tester.pumpAndSettle();
    expect(find.text('Simyacı'), findsWidgets);
    expect(find.text('Suç ve Ceza'), findsNothing);

    // İstatistik sekmesi
    await tester.tap(find.text('İstatistik'));
    await tester.pumpAndSettle();
    expect(find.text('Okuma İstatistikleri'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('30G'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('30G'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('En Uzun Seri'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('En Uzun Seri'), findsOneWidget);

    // Ayarlar sekmesi: Sayfa Sayma Hassasiyeti & Sayfa Çevirme Sesi
    await tester.tap(find.text('Ayarlar'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -320));
    await tester.pumpAndSettle();

    final dwellOption = find.text('Derin · 15 sn');
    await tester.ensureVisible(dwellOption);
    await tester.pumpAndSettle();
    await tester.tap(dwellOption);
    await tester.pumpAndSettle();
    expect(settings.settings.minPageReadSeconds, 15);

    await tester.drag(find.byType(ListView).last, const Offset(0, -250));
    await tester.pumpAndSettle();
    final settingsSoundFinder = find.text('Sayfa Çevirme Sesi');
    await tester.ensureVisible(settingsSoundFinder);
    await tester.pumpAndSettle();
    expect(settings.settings.pageTurnSoundEnabled, isTrue);
    await tester.tap(settingsSoundFinder);
    await tester.pumpAndSettle();
    expect(settings.settings.pageTurnSoundEnabled, isFalse);
  });

  testWidgets('ReaderAppearanceSheet updates color mode, night light, sound, and animation mode', (tester) async {
    final settings = await createSettings();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReaderAppearanceSheet(
            settingsController: settings,
            onBrightnessChanged: settings.setBrightness,
            onUseSystemBrightnessChanged: settings.setUseSystemBrightness,
          ),
        ),
      ),
    );

    await tester.tap(find.text('AMOLED'));
    await tester.pumpAndSettle();
    expect(settings.settings.colorMode, ReadingColorMode.amoled);

    await tester.tap(find.text('Kaydırma'));
    await tester.pumpAndSettle();
    expect(settings.settings.pageTurnMode, PageTurnMode.slide);

    final nightSwitch = find.byType(Switch).at(1);
    await tester.ensureVisible(nightSwitch);
    await tester.tap(nightSwitch);
    await tester.pumpAndSettle();
    expect(settings.settings.nightLightEnabled, isTrue);

    expect(settings.settings.pageTurnSoundEnabled, isTrue);
    final soundSwitch = find.byType(Switch).at(3);
    await tester.ensureVisible(soundSwitch);
    await tester.tap(soundSwitch);
    await tester.pumpAndSettle();
    expect(settings.settings.pageTurnSoundEnabled, isFalse);
  });
}
