import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdfbook/controllers/settings_controller.dart';
import 'package:pdfbook/models/reader_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('SettingsController persists all reader preferences in SharedPreferences', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final controller = SettingsController(prefs);

    expect(controller.themeMode, ThemeMode.system);
    expect(controller.settings.pageTurnMode, PageTurnMode.curl);
    expect(controller.settings.pageTurnSoundEnabled, isTrue);
    expect(controller.settings.colorMode, ReadingColorMode.day);
    expect(controller.settings.dailyPageGoal, 20);

    await controller.setAppThemeMode(AppThemeMode.dark);
    await controller.setColorMode(ReadingColorMode.amoled);
    await controller.setNightLightEnabled(true);
    await controller.setNightLightIntensity(0.75);
    await controller.setAutoNightLight(true);
    await controller.setPageTurnMode(PageTurnMode.slide);
    await controller.setPageTurnSoundEnabled(false);
    await controller.setBrightness(0.35);
    await controller.setExtraDim(0.2);
    await controller.setKeepScreenOn(false);
    await controller.setDailyPageGoal(35);

    final reloaded = SettingsController(prefs);
    expect(reloaded.themeMode, ThemeMode.dark);
    expect(reloaded.settings.colorMode, ReadingColorMode.amoled);
    expect(reloaded.settings.nightLightEnabled, isTrue);
    expect(reloaded.settings.nightLightIntensity, closeTo(0.75, 0.001));
    expect(reloaded.settings.autoNightLight, isTrue);
    expect(reloaded.settings.pageTurnMode, PageTurnMode.slide);
    expect(reloaded.settings.pageTurnSoundEnabled, isFalse);
    expect(reloaded.settings.useSystemBrightness, isFalse);
    expect(reloaded.settings.brightness, closeTo(0.35, 0.001));
    expect(reloaded.settings.extraDim, closeTo(0.2, 0.001));
    expect(reloaded.settings.keepScreenOn, isFalse);
    expect(reloaded.settings.dailyPageGoal, 35);

    await reloaded.setDailyPageGoal(1);
    expect(reloaded.settings.dailyPageGoal, 5);
    await reloaded.setDailyPageGoal(500);
    expect(reloaded.settings.dailyPageGoal, 200);
  });
}
