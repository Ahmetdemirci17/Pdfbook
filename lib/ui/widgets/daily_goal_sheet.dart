import 'package:material_ui/material_ui.dart';

import '../../controllers/settings_controller.dart';

/// Günlük sayfa hedefini hızlı seçim veya kaydırıcıyla düzenleme alt sayfası.
class DailyGoalSheet extends StatefulWidget {
  const DailyGoalSheet({
    super.key,
    required this.settingsController,
  });

  final SettingsController settingsController;

  static Future<void> show(
    BuildContext context, {
    required SettingsController settingsController,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => DailyGoalSheet(settingsController: settingsController),
    );
  }

  @override
  State<DailyGoalSheet> createState() => _DailyGoalSheetState();
}

class _DailyGoalSheetState extends State<DailyGoalSheet> {
  static const List<int> _presets = [10, 20, 30, 50, 75];
  late int _goal;

  @override
  void initState() {
    super.initState();
    _goal = widget.settingsController.settings.dailyPageGoal;
  }

  int get _estimatedMinutes => (_goal * 1.6).round();

  Future<void> _save() async {
    await widget.settingsController.setDailyPageGoal(_goal);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 18),
                decoration: BoxDecoration(
                  color: colors.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              'Günlük Sayfa Hedefi',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Düzenli okuma alışkanlığı için her gün ulaşmak istediğiniz sayfa sayısını belirleyin.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: Column(
                children: [
                  Text(
                    '$_goal sayfa / gün',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colors.primary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tahmini süre: ~$_estimatedMinutes dk / gün',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Slider(
              value: _goal.toDouble(),
              min: 5,
              max: 200,
              divisions: 39,
              label: '$_goal sayfa',
              onChanged: (value) {
                setState(() => _goal = value.round());
              },
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _presets.map((preset) {
                final selected = _goal == preset;
                return ChoiceChip(
                  label: Text('$preset syf'),
                  selected: selected,
                  showCheckmark: false,
                  selectedColor: colors.primary,
                  labelStyle: TextStyle(
                    color: selected ? colors.onPrimary : colors.onSurface,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                  side: selected
                      ? BorderSide.none
                      : BorderSide(color: colors.outlineVariant),
                  onSelected: (_) => setState(() => _goal = preset),
                );
              }).toList(),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                child: const Text('Hedefi Kaydet'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
