/// Uygulama geneli tema modu.
enum AppThemeMode {
  system('Sistem'),
  light('Açık'),
  dark('Siyah');

  const AppThemeMode(this.label);
  final String label;
}

/// PDF sayfa görünüm ve renk modları.
enum ReadingColorMode {
  day('Gündüz'),
  warmPaper('Krem'),
  sepia('Sepya'),
  dark('Karanlık'),
  amoled('AMOLED');

  const ReadingColorMode(this.label);
  final String label;

  bool get isDark => this == ReadingColorMode.dark || this == ReadingColorMode.amoled;
}

/// Sayfa çevirme geçiş animasyonları.
enum PageTurnMode {
  curl('3D Kıvrım'),
  slide('Kaydırma'),
  fade('Solma'),
  verticalScroll('Dikey');

  const PageTurnMode(this.label);
  final String label;
}

/// Kullanıcı tema, okuma ışığı ve animasyon tercihlerini tutar.
class ReaderSettings {
  const ReaderSettings({
    this.appThemeMode = AppThemeMode.dark,
    this.colorMode = ReadingColorMode.day,
    this.nightLightEnabled = false,
    this.nightLightIntensity = 0.45,
    this.autoNightLight = false,
    this.pageTurnMode = PageTurnMode.curl,
    this.pageTurnSoundEnabled = true,
    this.brightness = 0.65,
    this.useSystemBrightness = true,
    this.extraDim = 0.0,
    this.keepScreenOn = true,
    this.dailyPageGoal = 20,
    this.minPageReadSeconds = 10,
  });

  final AppThemeMode appThemeMode;
  final ReadingColorMode colorMode;
  final bool nightLightEnabled;
  final double nightLightIntensity;
  final bool autoNightLight;
  final PageTurnMode pageTurnMode;
  final bool pageTurnSoundEnabled;
  final double brightness;
  final bool useSystemBrightness;
  final double extraDim;
  final bool keepScreenOn;
  final int dailyPageGoal;
  final int minPageReadSeconds;

  /// Akşam 20:00 ile sabah 07:00 arası gece ışığı zaman aralığı.
  static bool isNightTime(DateTime now) {
    return now.hour >= 20 || now.hour < 7;
  }

  /// Manuel veya otomatik ayara göre gece ışığının aktif olup olmadığını döner.
  bool isNightLightActive(DateTime now) {
    return nightLightEnabled || (autoNightLight && isNightTime(now));
  }

  /// Aktif sıcak amber yoğunluğu (0.0 – 1.0).
  double effectiveNightLightIntensity(DateTime now) {
    if (!isNightLightActive(now)) return 0.0;
    return nightLightIntensity.clamp(0.0, 1.0);
  }

  ReaderSettings copyWith({
    AppThemeMode? appThemeMode,
    ReadingColorMode? colorMode,
    bool? nightLightEnabled,
    double? nightLightIntensity,
    bool? autoNightLight,
    PageTurnMode? pageTurnMode,
    bool? pageTurnSoundEnabled,
    double? brightness,
    bool? useSystemBrightness,
    double? extraDim,
    bool? keepScreenOn,
    int? dailyPageGoal,
    int? minPageReadSeconds,
  }) {
    return ReaderSettings(
      appThemeMode: appThemeMode ?? this.appThemeMode,
      colorMode: colorMode ?? this.colorMode,
      nightLightEnabled: nightLightEnabled ?? this.nightLightEnabled,
      nightLightIntensity: (nightLightIntensity ?? this.nightLightIntensity).clamp(0.0, 1.0),
      autoNightLight: autoNightLight ?? this.autoNightLight,
      pageTurnMode: pageTurnMode ?? this.pageTurnMode,
      pageTurnSoundEnabled: pageTurnSoundEnabled ?? this.pageTurnSoundEnabled,
      brightness: (brightness ?? this.brightness).clamp(0.05, 1.0),
      useSystemBrightness: useSystemBrightness ?? this.useSystemBrightness,
      extraDim: (extraDim ?? this.extraDim).clamp(0.0, 0.65),
      keepScreenOn: keepScreenOn ?? this.keepScreenOn,
      dailyPageGoal: (dailyPageGoal ?? this.dailyPageGoal).clamp(5, 200),
      minPageReadSeconds: (minPageReadSeconds ?? this.minPageReadSeconds).clamp(5, 30),
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is ReaderSettings &&
            other.appThemeMode == appThemeMode &&
            other.colorMode == colorMode &&
            other.nightLightEnabled == nightLightEnabled &&
            other.nightLightIntensity == nightLightIntensity &&
            other.autoNightLight == autoNightLight &&
            other.pageTurnMode == pageTurnMode &&
            other.pageTurnSoundEnabled == pageTurnSoundEnabled &&
            other.brightness == brightness &&
            other.useSystemBrightness == useSystemBrightness &&
            other.extraDim == extraDim &&
            other.keepScreenOn == keepScreenOn &&
            other.dailyPageGoal == dailyPageGoal &&
            other.minPageReadSeconds == minPageReadSeconds);
  }

  @override
  int get hashCode => Object.hash(
        appThemeMode,
        colorMode,
        nightLightEnabled,
        nightLightIntensity,
        autoNightLight,
        pageTurnMode,
        pageTurnSoundEnabled,
        brightness,
        useSystemBrightness,
        extraDim,
        keepScreenOn,
        dailyPageGoal,
        minPageReadSeconds,
      );
}
