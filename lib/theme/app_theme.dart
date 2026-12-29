import 'package:material_ui/material_ui.dart';

/// Gözü yormayan mat beyaz ve saf OLED siyah temelli yüksek kontrastlı monokrom Material 3 teması.
abstract final class AppTheme {
  // Açık Mod — Mat Galeri Beyazı & Derin Mürekkep (parlama yapmayan yumuşak açık yüzeyler)
  static const Color lightBackground = Color(0xFFE5E5EA);
  static const Color lightSurface = Color(0xFFEEEEF2);
  static const Color lightSurfaceSecondary = Color(0xFFDADAE2);
  static const Color lightBorder = Color(0xFFC2C2CC);
  static const Color lightInk = Color(0xFF101014);
  static const Color lightMutedInk = Color(0xFF4A4A55);
  static const Color lightChartInactive = Color(0xFF9898A4);

  // Siyah Mod — OLED Saf Siyah & Mat Gümüş-Beyaz (parlama yapmayan yüksek kontrast)
  static const Color darkBackground = Color(0xFF000000);
  static const Color darkSurface = Color(0xFF0B0B0E);
  static const Color darkSurfaceSecondary = Color(0xFF16161B);
  static const Color darkBorder = Color(0xFF282830);
  static const Color darkInk = Color(0xFFDCDCE2);
  static const Color darkOnInk = Color(0xFF09090B);
  static const Color darkMutedInk = Color(0xFF9494A1);
  static const Color darkChartInactive = Color(0xFF484854);

  static Color successColor(Brightness brightness) =>
      brightness == Brightness.dark ? darkInk : lightInk;

  static Color goldColor(Brightness brightness) =>
      brightness == Brightness.dark ? const Color(0xFFB4B4C0) : const Color(0xFF3E3E48);

  static Color subtleBorder(Brightness brightness) =>
      brightness == Brightness.dark ? darkBorder : lightBorder;

  static Color secondarySurface(Brightness brightness) =>
      brightness == Brightness.dark ? darkSurfaceSecondary : lightSurfaceSecondary;

  static Color chartInactiveBar(Brightness brightness) =>
      brightness == Brightness.dark ? darkChartInactive : lightChartInactive;

  static ThemeData light() {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: lightInk,
      onPrimary: lightSurface,
      primaryContainer: Color(0xFFD6D6DF),
      onPrimaryContainer: lightInk,
      secondary: Color(0xFF2C2C34),
      onSecondary: lightSurface,
      secondaryContainer: lightSurfaceSecondary,
      onSecondaryContainer: lightInk,
      tertiary: Color(0xFF4A4A55),
      onTertiary: lightSurface,
      error: Color(0xFFB42318),
      onError: lightSurface,
      surface: lightSurface,
      onSurface: lightInk,
      onSurfaceVariant: lightMutedInk,
      surfaceContainerLowest: Color(0xFFF3F3F6),
      surfaceContainerLow: lightSurface,
      surfaceContainer: Color(0xFFE7E7EC),
      surfaceContainerHigh: Color(0xFFE0E0E7),
      surfaceContainerHighest: lightSurfaceSecondary,
      outline: Color(0xFF8E8E9A),
      outlineVariant: lightBorder,
      shadow: Color(0x22000000),
      scrim: Color(0x66000000),
      inverseSurface: Color(0xFF141418),
      onInverseSurface: Color(0xFFE4E4EA),
      inversePrimary: Color(0xFFDCDCE2),
    );

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBg: lightBackground,
      cardBg: lightSurface,
      navBg: lightSurface,
      secondaryBg: lightSurfaceSecondary,
      border: lightBorder,
    );
  }

  static ThemeData dark() {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: darkInk,
      onPrimary: darkOnInk,
      primaryContainer: Color(0xFF202028),
      onPrimaryContainer: Color(0xFFE4E4EA),
      secondary: Color(0xFFB8B8C4),
      onSecondary: darkOnInk,
      secondaryContainer: darkSurfaceSecondary,
      onSecondaryContainer: darkInk,
      tertiary: darkMutedInk,
      onTertiary: darkOnInk,
      error: Color(0xFFE56B63),
      onError: darkOnInk,
      surface: darkSurface,
      onSurface: darkInk,
      onSurfaceVariant: darkMutedInk,
      surfaceContainerLowest: darkBackground,
      surfaceContainerLow: darkSurface,
      surfaceContainer: Color(0xFF111115),
      surfaceContainerHigh: darkSurfaceSecondary,
      surfaceContainerHighest: Color(0xFF1E1E25),
      outline: Color(0xFF565664),
      outlineVariant: darkBorder,
      shadow: Color(0xAA000000),
      scrim: Color(0xB3000000),
      inverseSurface: Color(0xFFDCDCE2),
      onInverseSurface: darkOnInk,
      inversePrimary: darkOnInk,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBg: darkBackground,
      cardBg: darkSurface,
      navBg: darkBackground,
      secondaryBg: darkSurfaceSecondary,
      border: darkBorder,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required Color scaffoldBg,
    required Color cardBg,
    required Color navBg,
    required Color secondaryBg,
    required Color border,
  }) {
    final isDark = colorScheme.brightness == Brightness.dark;

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBg,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: border, width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: navBg,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colorScheme.primary,
        elevation: 0,
        height: 68,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? colorScheme.onPrimary : colorScheme.onSurfaceVariant,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
            letterSpacing: 0.1,
            color: selected ? colorScheme.onSurface : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 1,
        focusElevation: 2,
        hoverElevation: 2,
        highlightElevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide.none,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colorScheme.onSurface,
          side: BorderSide(color: border, width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colorScheme.onSurface,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return colorScheme.primary;
            }
            return secondaryBg;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return colorScheme.onPrimary;
            }
            return colorScheme.onSurfaceVariant;
          }),
          side: WidgetStatePropertyAll(BorderSide(color: border, width: 1)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.onPrimary;
          }
          return colorScheme.onSurfaceVariant;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.primary;
          }
          return secondaryBg;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.transparent;
          }
          return border;
        }),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: colorScheme.primary,
        inactiveTrackColor: secondaryBg,
        thumbColor: colorScheme.primary,
        overlayColor: colorScheme.primary.withValues(alpha: 0.14),
        valueIndicatorColor: colorScheme.primary,
        valueIndicatorTextStyle: TextStyle(
          color: colorScheme.onPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colorScheme.primary,
        linearTrackColor: secondaryBg,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          side: BorderSide(color: border, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: border, width: 1),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: cardBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: border, width: 1),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: colorScheme.inverseSurface,
        contentTextStyle: TextStyle(
          color: colorScheme.onInverseSurface,
          fontWeight: FontWeight.w600,
        ),
        actionTextColor: colorScheme.onInverseSurface,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cardBg,
        selectedColor: colorScheme.primary,
        secondarySelectedColor: colorScheme.primary,
        labelStyle: TextStyle(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: TextStyle(
          color: colorScheme.onPrimary,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
        side: BorderSide(color: border, width: 1),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: secondaryBg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: border,
        thickness: 1,
        space: 1,
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: colorScheme.onSurface,
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: isDark ? colorScheme.onSurface : colorScheme.onSurface,
      ),
    );
  }
}
