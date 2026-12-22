import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

/// App-level **Appearance** page (separate from card Decks).
///
/// Displays the active **Papel & Tinta** editorial light theme and lays the
/// groundwork for future app themes.
class AppearancePage extends StatelessWidget {
  const AppearancePage({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Appearance'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'App Theme',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Controls the app interface colors and typography separately from your card deck.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: colorScheme.primary, width: 1.5),
            ),
            child: ListTile(
              leading: const _ThemeSwatch(
                background: AppTheme.alabasterCanvas,
                border: AppTheme.hairlineBorder,
                ink: AppTheme.deepInk,
                accent: AppTheme.vermilion,
              ),
              title: const Text(
                AppTheme.currentThemeName,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Warm alabaster linen, deep editorial ink & heritage vermilion',
              ),
              trailing: Chip(
                visualDensity: VisualDensity.compact,
                backgroundColor: colorScheme.primaryContainer,
                side: BorderSide.none,
                label: Text(
                  'Active',
                  style: TextStyle(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons.auto_awesome_outlined,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Additional app themes (such as Espresso & Ink Dark and Talavera Daylight) are planned for a future update.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeSwatch extends StatelessWidget {
  const _ThemeSwatch({
    required this.background,
    required this.border,
    required this.ink,
    required this.accent,
  });

  final Color background;
  final Color border;
  final Color ink;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border, width: 1.5),
      ),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ink,
              ),
            ),
            const SizedBox(width: 4),
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
