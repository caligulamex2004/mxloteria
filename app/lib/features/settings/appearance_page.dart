import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// App-level **Appearance** page (separate from card Decks).
///
/// Displays the current static app theme and lays the groundwork for future
/// app themes.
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
            'Controls the app interface colors separately from your card deck.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: _ThemeSwatch(
                background: AppTheme.midnightIndigo,
                accent: AppTheme.warmGold,
                secondary: AppTheme.vermilion,
              ),
              title: const Text(
                AppTheme.currentThemeName,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Deep midnight indigo with warm gold & vermilion accents',
              ),
              trailing: Chip(
                visualDensity: VisualDensity.compact,
                backgroundColor: colorScheme.primary.withValues(alpha: 0.2),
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
                      'Additional app themes (such as Warm Parchment Light and Fiesta Daylight) are planned for a future update.',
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
    required this.accent,
    required this.secondary,
  });

  final Color background;
  final Color accent;
  final Color secondary;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent, width: 2),
      ),
      child: Center(
        child: Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: secondary,
            border: Border.all(color: accent, width: 1.5),
          ),
        ),
      ),
    );
  }
}
