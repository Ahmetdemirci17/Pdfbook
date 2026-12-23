import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_curl/paper_curl.dart';
import 'package:pdfbook/controllers/library_controller.dart';
import 'package:pdfbook/controllers/settings_controller.dart';
import 'package:pdfbook/main.dart';
import 'package:pdfbook/models/book.dart';
import 'package:pdfbook/models/reader_settings.dart';
import 'package:pdfbook/ui/reader/reader_appearance_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<SettingsController> createSettings() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    return SettingsController(prefs);
  }

  testWidgets('empty library renders Turkish welcome without sample book', (tester) async {
    final settings = await createSettings();
    final library = LibraryController(initialBooks: const []);

    await tester.pumpWidget(
      PdfbookApp(settingsController: settings, libraryController: library),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pdfbook'), findsOneWidget);
    expect(find.text('Kitaplığınız hazır'), findsOneWidget);
    expect(find.text('PDF Kitap Ekle'), findsOneWidget);
    expect(find.text('Hoş Geldiniz'), findsNothing);
  });

  testWidgets('library shows continue reading card, supports view toggle and search', (tester) async {
    final settings = await createSettings();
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
          lastOpenedAt: DateTime(2026, 12, 23),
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
      PdfbookApp(settingsController: settings, libraryController: library),
    );
    await tester.pumpAndSettle();

    expect(find.text('OKUMAYA DEVAM ET'), findsOneWidget);
    expect(find.text('Suç ve Ceza'), findsWidgets);
    expect(find.text('Simyacı'), findsWidgets);

    await tester.tap(find.byTooltip('Liste Görünümü'));
    await tester.pumpAndSettle();
    expect(library.isGridView, isFalse);

    await tester.tap(find.byTooltip('Ara'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Simyacı');
    await tester.pumpAndSettle();
    expect(find.text('Simyacı'), findsWidgets);
    expect(find.text('Suç ve Ceza'), findsNothing);
  });

  testWidgets('ReaderAppearanceSheet updates color mode, night light, and animation mode', (tester) async {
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

    await tester.tap(find.text('Okuma Işığı (Gece Işığı)'));
    // Switch doğrudan sağ tarafta olduğu için SwitchList/Switch üzerinden tetikle.
    final nightSwitch = find.byType(Switch).at(1);
    await tester.ensureVisible(nightSwitch);
    await tester.tap(nightSwitch);
    await tester.pumpAndSettle();
    expect(settings.settings.nightLightEnabled, isTrue);
  });

  testWidgets('PageCurlView renders cleanly in widget tree', (tester) async {
    final controller = PageCurlController(initialPage: 0);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PageCurlView(
            controller: controller,
            itemCount: 3,
            itemBuilder: (_, index) => Center(child: Text('Sayfa ${index + 1}')),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Sayfa 1'), findsOneWidget);
    controller.dispose();
  });
}
