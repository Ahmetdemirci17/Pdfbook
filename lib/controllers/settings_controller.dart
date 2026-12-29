import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/reader_settings.dart';

/// Uygulama teması, okuma ışığı ve animasyon tercihlerini kalıcı tutan kontrolcü.
class SettingsController extends ChangeNotifier {
  SettingsController(this._prefs) : _settings = _loadFromPrefs(_prefs);

  static const _kAppTheme = 'app_theme_mode';
  static const _kColorMode = 'reading_color_mode';
  static const _kNightLightEnabled = 'night_light_enabled';
  static const _kNightLightIntensity = 'night_light_intensity';
  static const _kAutoNightLight = 'auto_night_light';
  static const _kPageTurnMode = 'page_turn_mode';
  static const _kPageTurnSoundEnabled = 'page_turn_sound_enabled';
  static const _kBrightness = 'reader_brightness';
  static const _kUseSystemBrightness = 'use_system_brightness';
  static const _kExtraDim = 'extra_dim';
  static const _kKeepScreenOn = 'keep_screen_on';
  static const _kDailyPageGoal = 'daily_page_goal';
  static const _kMinPageReadSeconds = 'min_page_read_seconds';

  final SharedPreferences _prefs;
  ReaderSettings _settings;

  ReaderSettings get settings => _settings;

  ThemeMode get themeMode {
    switch (_settings.appThemeMode) {
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
      case AppThemeMode.system:
        return ThemeMode.system;
    }
  }

  static ReaderSettings _loadFromPrefs(SharedPreferences prefs) {
    T readEnum<T extends Enum>(List<T> values, String key, T fallback) {
      final name = prefs.getString(key);
      if (name == null) return fallback;
      for (final value in values) {
        if (value.name == name) return value;
      }
      return fallback;
    }

    return ReaderSettings(
      appThemeMode: readEnum(AppThemeMode.values, _kAppTheme, AppThemeMode.dark),
      colorMode: readEnum(ReadingColorMode.values, _kColorMode, ReadingColorMode.day),
      nightLightEnabled: prefs.getBool(_kNightLightEnabled) ?? false,
      nightLightIntensity: (prefs.getDouble(_kNightLightIntensity) ?? 0.45).clamp(0.0, 1.0),
      autoNightLight: prefs.getBool(_kAutoNightLight) ?? false,
      pageTurnMode: readEnum(PageTurnMode.values, _kPageTurnMode, PageTurnMode.curl),
      pageTurnSoundEnabled: prefs.getBool(_kPageTurnSoundEnabled) ?? true,
      brightness: (prefs.getDouble(_kBrightness) ?? 0.65).clamp(0.05, 1.0),
      useSystemBrightness: prefs.getBool(_kUseSystemBrightness) ?? true,
      extraDim: (prefs.getDouble(_kExtraDim) ?? 0.0).clamp(0.0, 0.65),
      keepScreenOn: prefs.getBool(_kKeepScreenOn) ?? true,
      dailyPageGoal: (prefs.getInt(_kDailyPageGoal) ?? 20).clamp(5, 200),
      minPageReadSeconds: (prefs.getInt(_kMinPageReadSeconds) ?? 10).clamp(5, 30),
    );
  }

  Future<void> setAppThemeMode(AppThemeMode mode) async {
    _settings = _settings.copyWith(appThemeMode: mode);
    notifyListeners();
    await _prefs.setString(_kAppTheme, mode.name);
  }

  Future<void> setColorMode(ReadingColorMode mode) async {
    _settings = _settings.copyWith(colorMode: mode);
    notifyListeners();
    await _prefs.setString(_kColorMode, mode.name);
  }

  Future<void> setNightLightEnabled(bool enabled) async {
    _settings = _settings.copyWith(nightLightEnabled: enabled);
    notifyListeners();
    await _prefs.setBool(_kNightLightEnabled, enabled);
  }

  Future<void> setNightLightIntensity(double intensity) async {
    final clamped = intensity.clamp(0.0, 1.0);
    _settings = _settings.copyWith(nightLightIntensity: clamped);
    notifyListeners();
    await _prefs.setDouble(_kNightLightIntensity, clamped);
  }

  Future<void> setAutoNightLight(bool enabled) async {
    _settings = _settings.copyWith(autoNightLight: enabled);
    notifyListeners();
    await _prefs.setBool(_kAutoNightLight, enabled);
  }

  Future<void> setPageTurnMode(PageTurnMode mode) async {
    _settings = _settings.copyWith(pageTurnMode: mode);
    notifyListeners();
    await _prefs.setString(_kPageTurnMode, mode.name);
  }

  Future<void> setPageTurnSoundEnabled(bool enabled) async {
    _settings = _settings.copyWith(pageTurnSoundEnabled: enabled);
    notifyListeners();
    await _prefs.setBool(_kPageTurnSoundEnabled, enabled);
  }

  Future<void> setBrightness(double brightness) async {
    final clamped = brightness.clamp(0.05, 1.0);
    _settings = _settings.copyWith(brightness: clamped, useSystemBrightness: false);
    notifyListeners();
    await _prefs.setDouble(_kBrightness, clamped);
    await _prefs.setBool(_kUseSystemBrightness, false);
  }

  Future<void> setUseSystemBrightness(bool useSystem) async {
    _settings = _settings.copyWith(useSystemBrightness: useSystem);
    notifyListeners();
    await _prefs.setBool(_kUseSystemBrightness, useSystem);
  }

  Future<void> setExtraDim(double dim) async {
    final clamped = dim.clamp(0.0, 0.65);
    _settings = _settings.copyWith(extraDim: clamped);
    notifyListeners();
    await _prefs.setDouble(_kExtraDim, clamped);
  }

  Future<void> setKeepScreenOn(bool enabled) async {
    _settings = _settings.copyWith(keepScreenOn: enabled);
    notifyListeners();
    await _prefs.setBool(_kKeepScreenOn, enabled);
  }

  Future<void> setDailyPageGoal(int pages) async {
    final clamped = pages.clamp(5, 200);
    _settings = _settings.copyWith(dailyPageGoal: clamped);
    notifyListeners();
    await _prefs.setInt(_kDailyPageGoal, clamped);
  }

  Future<void> setMinPageReadSeconds(int seconds) async {
    final clamped = seconds.clamp(5, 30);
    _settings = _settings.copyWith(minPageReadSeconds: clamped);
    notifyListeners();
    await _prefs.setInt(_kMinPageReadSeconds, clamped);
  }
}
