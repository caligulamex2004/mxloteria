import 'package:flutter/material.dart';

import '../../core/game_controller.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../themes/decks_page.dart';
import 'appearance_page.dart';

/// Main **Settings** tab containing live gameplay controls and navigation to
/// **Decks** and **Appearance** customization subpages.
class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.controller,
  });

  final GameController controller;

  static const List<Duration> _drawSpeedOptions = <Duration>[
    Duration(seconds: 3),
    Duration(seconds: 4),
    Duration(seconds: 6),
    Duration(seconds: 8),
  ];

  static const List<WinPattern> _selectableWinPatterns = <WinPattern>[
    WinPattern.anyLine,
    WinPattern.fourCorners,
    WinPattern.centerSquare,
    WinPattern.xPattern,
    WinPattern.fullBoard,
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        final settings = controller.settings;
        final colorScheme = Theme.of(context).colorScheme;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            _SectionHeader(title: 'Customization'),
            Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ListTile(
                    key: const Key('settings_decks_tile'),
                    leading: Icon(
                      Icons.style_outlined,
                      color: colorScheme.primary,
                    ),
                    title: const Text('Decks'),
                    subtitle: Text(
                      '${controller.activeDeckTheme.displayName} • '
                      '${controller.activeDeckTheme == DeckThemeId.classic ? 'Free' : controller.isDeckOwned(controller.activeDeckTheme) ? 'Owned' : 'Preview'}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (BuildContext context) =>
                              DecksPage(controller: controller),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    key: const Key('settings_appearance_tile'),
                    leading: Icon(
                      Icons.palette_outlined,
                      color: colorScheme.primary,
                    ),
                    title: const Text('Appearance'),
                    subtitle: const Text(AppTheme.currentThemeName),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (BuildContext context) =>
                              const AppearancePage(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _SectionHeader(title: 'Gritón Gameplay'),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Auto-Draw Speed',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Seconds between cards when Auto Play is running.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<Duration>(
                      key: const Key('settings_speed_selector'),
                      segments: _drawSpeedOptions
                          .map(
                            (Duration d) => ButtonSegment<Duration>(
                              value: d,
                              label: Text('${d.inSeconds}s'),
                            ),
                          )
                          .toList(growable: false),
                      selected: <Duration>{settings.drawInterval},
                      onSelectionChanged: (Set<Duration> selection) {
                        if (selection.isNotEmpty) {
                          controller.setDrawInterval(selection.first);
                        }
                      },
                    ),
                    const SizedBox(height: 18),
                    const Divider(height: 1),
                    const SizedBox(height: 16),
                    Text(
                      'Audio Mode',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Choose whether Gritón speaks the full dicho, card name only, or stays muted (voice clips coming soon).',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<AudioMode>(
                      key: const Key('settings_audio_mode_selector'),
                      segments: AudioMode.values
                          .map(
                            (AudioMode mode) => ButtonSegment<AudioMode>(
                              value: mode,
                              label: Text(mode.label),
                            ),
                          )
                          .toList(growable: false),
                      selected: <AudioMode>{settings.audioMode},
                      onSelectionChanged: (Set<AudioMode> selection) {
                        if (selection.isNotEmpty) {
                          controller.setAudioMode(selection.first);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            _SectionHeader(title: 'Tabla Win Patterns'),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Select one or more valid patterns for calling "¡Lotería!".',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _selectableWinPatterns.map((WinPattern p) {
                        final isSelected =
                            settings.enabledWinPatterns.contains(p);
                        return FilterChip(
                          key: Key('win_pattern_chip_${p.name}'),
                          label: Text(p.label),
                          selected: isSelected,
                          onSelected: (_) => controller.toggleWinPattern(p),
                        );
                      }).toList(growable: false),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
            ),
      ),
    );
  }
}
