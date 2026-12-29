import 'package:material_ui/material_ui.dart';

import '../../controllers/settings_controller.dart';
import '../../models/reader_settings.dart';
import '../../theme/reading_light_engine.dart';

/// Google Play Kitaplar tarzı görünüm, okuma ışığı, parlaklık ve sayfa çevirme animasyonu paneli.
class ReaderAppearanceSheet extends StatelessWidget {
  const ReaderAppearanceSheet({
    super.key,
    required this.settingsController,
    required this.onBrightnessChanged,
    required this.onUseSystemBrightnessChanged,
  });

  final SettingsController settingsController;
  final ValueChanged<double> onBrightnessChanged;
  final ValueChanged<bool> onUseSystemBrightnessChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListenableBuilder(
      listenable: settingsController,
      builder: (context, _) {
        final s = settingsController.settings;
        final isNightWindow = ReaderSettings.isNightTime(DateTime.now());

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: colors.outlineVariant,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Text(
                    'Görünüm ve Okuma Işığı',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 16),

                  // 1. Parlaklık ve ekstra karartma
                  Row(
                    children: [
                      const Icon(Icons.brightness_low_rounded, size: 20),
                      Expanded(
                        child: Slider(
                          value: s.brightness,
                          min: 0.05,
                          max: 1.0,
                          onChanged: (value) {
                            onBrightnessChanged(value);
                          },
                        ),
                      ),
                      const Icon(Icons.brightness_high_rounded, size: 20),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Sistem parlaklığını kullan',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      Switch(
                        value: s.useSystemBrightness,
                        onChanged: onUseSystemBrightnessChanged,
                      ),
                    ],
                  ),
                  if (s.extraDim > 0 || !s.useSystemBrightness) ...[
                    Row(
                      children: [
                        const Icon(Icons.nightlight_outlined, size: 18),
                        const SizedBox(width: 8),
                        Text('Ekstra karartma', style: theme.textTheme.bodySmall),
                        Expanded(
                          child: Slider(
                            value: s.extraDim,
                            min: 0.0,
                            max: 0.65,
                            onChanged: settingsController.setExtraDim,
                          ),
                        ),
                        Text('${(s.extraDim * 100).round()}%', style: theme.textTheme.labelSmall),
                      ],
                    ),
                  ],

                  const Divider(height: 24),

                  // 2. 5 Renk modu seçicisi
                  Text(
                    'Sayfa Rengi',
                    style: theme.textTheme.labelLarge?.copyWith(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: ReadingColorMode.values.map((mode) {
                      final spec = ReadingLightEngine.specFor(mode);
                      final selected = s.colorMode == mode;
                      return GestureDetector(
                        onTap: () => settingsController.setColorMode(mode),
                        child: Column(
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: spec.swatchColor,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: selected ? colors.primary : colors.outlineVariant,
                                  width: selected ? 3 : 1.2,
                                ),
                                boxShadow: selected
                                    ? [
                                        BoxShadow(
                                          color: colors.primary.withValues(alpha: 0.28),
                                          blurRadius: 8,
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Center(
                                child: Text(
                                  'Aa',
                                  style: TextStyle(
                                    color: spec.isDark ? const Color(0xFFE5E1D8) : const Color(0xFF2B2620),
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              mode.label,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                color: selected ? colors.primary : colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),

                  const Divider(height: 28),

                  // 3. Okuma Işığı / Gece Işığı (mavi ışık filtresi)
                  Row(
                    children: [
                      const Icon(Icons.wb_twilight_rounded, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Okuma Işığı (Gece Işığı)',
                              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            Text(
                              'Mavi ışığı azaltan sıcak amber filtre',
                              style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: s.nightLightEnabled,
                        onChanged: settingsController.setNightLightEnabled,
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text('Sıcaklık', style: theme.textTheme.bodySmall),
                      Expanded(
                        child: Slider(
                          value: s.nightLightIntensity,
                          min: 0.0,
                          max: 1.0,
                          onChanged: (value) {
                            if (!s.nightLightEnabled && value > 0) {
                              settingsController.setNightLightEnabled(true);
                            }
                            settingsController.setNightLightIntensity(value);
                          },
                        ),
                      ),
                      Text(
                        '%${(s.nightLightIntensity * 100).round()}',
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Otomatik gece ışığı', style: theme.textTheme.bodyMedium),
                            Text(
                              isNightWindow
                                  ? '20:00 – 07:00 (şu an gece aralığında)'
                                  : '20:00 – 07:00 saatleri arasında otomatik açılır',
                              style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: s.autoNightLight,
                        onChanged: settingsController.setAutoNightLight,
                      ),
                    ],
                  ),

                  const Divider(height: 28),

                  // 4. Sayfa çevirme animasyonu
                  Text(
                    'Sayfa Çevirme Animasyonu',
                    style: theme.textTheme.labelLarge?.copyWith(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: PageTurnMode.values.map((mode) {
                      final selected = s.pageTurnMode == mode;
                      return ChoiceChip(
                        label: Text(mode.label),
                        avatar: Icon(
                          _iconForTurnMode(mode),
                          size: 17,
                          color: selected ? colors.onPrimary : colors.onSurface,
                        ),
                        selected: selected,
                        showCheckmark: false,
                        selectedColor: colors.primary,
                        labelStyle: TextStyle(
                          color: selected ? colors.onPrimary : colors.onSurface,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                        side: selected
                            ? BorderSide.none
                            : BorderSide(color: colors.outlineVariant),
                        onSelected: (_) => settingsController.setPageTurnMode(mode),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        s.pageTurnSoundEnabled
                            ? Icons.volume_up_rounded
                            : Icons.volume_off_rounded,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Sayfa çevirme sesi',
                              style: theme.textTheme.bodyMedium,
                            ),
                            Text(
                              'Sayfa dönerken gerçekçi yaprak sesi çalar',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: s.pageTurnSoundEnabled,
                        onChanged: settingsController.setPageTurnSoundEnabled,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.screen_lock_portrait_rounded, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text('Okurken ekranı açık tut', style: theme.textTheme.bodyMedium),
                      ),
                      Switch(
                        value: s.keepScreenOn,
                        onChanged: settingsController.setKeepScreenOn,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  IconData _iconForTurnMode(PageTurnMode mode) {
    switch (mode) {
      case PageTurnMode.curl:
        return Icons.auto_stories_rounded;
      case PageTurnMode.slide:
        return Icons.swipe_rounded;
      case PageTurnMode.fade:
        return Icons.blur_on_rounded;
      case PageTurnMode.verticalScroll:
        return Icons.swap_vert_rounded;
    }
  }
}
