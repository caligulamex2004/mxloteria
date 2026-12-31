import 'package:material_ui/material_ui.dart';

import '../../core/game_controller.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../help/how_to_play_page.dart';
import '../themes/decks_page.dart';
import 'appearance_page.dart';
import 'win_pattern_mini_grid.dart';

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
        final themeColors = LoteriaThemeColors.of(context);
        final icons = themeColors.icons;
        final isCarvedGold =
            themeColors.shapeStyle == ThemeShapeStyle.carvedStoneBevel;
        final appearanceSubtitle = controller.matchSystemAppearance
            ? 'Match System • ${controller.lightAppearanceTheme.displayName} / ${controller.darkAppearanceTheme.displayName}'
            : controller.activeAppearanceTheme.displayName;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            _SectionHeader(
              title: 'Customization',
              color: isCarvedGold
                  ? themeColors.secondaryAccent
                  : themeColors.festiveSlot(2, fallback: colorScheme.primary),
            ),
            Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ListTile(
                    key: const Key('settings_decks_tile'),
                    leading: Icon(
                      icons.decks,
                      color: isCarvedGold
                          ? themeColors.secondaryAccent
                          : themeColors.festiveSlot(
                              2,
                              fallback: colorScheme.primary,
                            ),
                    ),
                    title: const Text('Decks'),
                    subtitle: Text(
                      '${controller.activeDeckTheme.displayName} • '
                      '${controller.activeDeckTheme == DeckThemeId.classic ? 'Free' : controller.isDeckOwned(controller.activeDeckTheme) ? 'Owned' : 'Preview'}',
                    ),
                    trailing: Icon(
                      icons.chevronRight,
                      color: isCarvedGold ? themeColors.secondaryAccent : null,
                    ),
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
                      icons.appearance,
                      color: themeColors.festiveSlot(
                        4,
                        fallback: colorScheme.primary,
                      ),
                    ),
                    title: const Text('Appearance'),
                    subtitle: Text(
                      appearanceSubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Icon(
                      icons.chevronRight,
                      color: isCarvedGold ? themeColors.secondaryAccent : null,
                    ),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (BuildContext context) =>
                              AppearancePage(controller: controller),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _SectionHeader(
              title: 'Gritón Gameplay',
              color: isCarvedGold
                  ? themeColors.secondaryAccent
                  : themeColors.festiveSlot(3, fallback: colorScheme.primary),
            ),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SwitchListTile(
                      key: const Key('settings_rapid_fire_switch'),
                      contentPadding: EdgeInsets.zero,
                      secondary: Icon(
                        icons.rapidFire,
                        color: settings.rapidFire
                            ? (isCarvedGold
                                ? themeColors.secondaryAccent
                                : themeColors.festiveSlot(
                                    3,
                                    fallback: themeColors.accent,
                                  ))
                            : (isCarvedGold
                                ? themeColors.secondaryAccent
                                    .withValues(alpha: 0.72)
                                : colorScheme.onSurfaceVariant),
                      ),
                      title: Text(
                        '¡Ponte las pilas!',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      subtitle: Text(
                        'Rapid-fire hard mode: card names only, back-to-back with no timer, and hides Recently Called history everywhere.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                      value: settings.rapidFire,
                      onChanged: controller.setRapidFire,
                    ),
                    if (settings.rapidFire) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: ShapeDecoration(
                          color: themeColors.accent.withValues(alpha: 0.1),
                          shape: themeColors.cardShape(
                            borderColor:
                                themeColors.accent.withValues(alpha: 0.32),
                          ),
                        ),
                        child: Text(
                          'Speed & Audio Mode are controlled by ¡Ponte las pilas!. Turn it off anytime to restore your saved settings.',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                color: themeColors.ink,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    const Divider(height: 1),
                    const SizedBox(height: 14),
                    IgnorePointer(
                      ignoring: settings.rapidFire,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 180),
                        opacity: settings.rapidFire ? 0.45 : 1.0,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Auto-Draw Speed',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Seconds between cards when Auto Play is running.',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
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
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Choose whether Gritón speaks the full dicho, card name only, or stays muted.',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                            ),
                            const SizedBox(height: 10),
                            SegmentedButton<AudioMode>(
                              key: const Key('settings_audio_mode_selector'),
                              segments: AudioMode.values
                                  .map(
                                    (AudioMode mode) =>
                                        ButtonSegment<AudioMode>(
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
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            _SectionHeader(
              title: 'Tabla Win Patterns',
              color: isCarvedGold
                  ? themeColors.secondaryAccent
                  : themeColors.festiveSlot(5, fallback: colorScheme.primary),
            ),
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
                    Column(
                      children: [
                        for (var i = 0; i < _selectableWinPatterns.length; i++) ...[
                          if (i > 0) const SizedBox(height: 8),
                          _WinPatternOptionTile(
                            pattern: _selectableWinPatterns[i],
                            isSelected: settings.enabledWinPatterns
                                .contains(_selectableWinPatterns[i]),
                            onTap: () => controller
                                .toggleWinPattern(_selectableWinPatterns[i]),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            _SectionHeader(
              title: 'Help & Guide',
              color: isCarvedGold
                  ? themeColors.secondaryAccent
                  : themeColors.festiveSlot(1, fallback: colorScheme.primary),
            ),
            Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                key: const Key('settings_how_to_play_tile'),
                leading: Icon(
                  Icons.menu_book_outlined,
                  color: isCarvedGold
                      ? themeColors.secondaryAccent
                      : themeColors.festiveSlot(
                          1,
                          fallback: colorScheme.primary,
                        ),
                ),
                title: const Text(
                  'How to Play & Tour',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Rules, win patterns, Big Screen guide & interactive walkthrough',
                ),
                trailing: Icon(
                  icons.chevronRight,
                  color: isCarvedGold ? themeColors.secondaryAccent : null,
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (BuildContext context) =>
                          HowToPlayPage(controller: controller),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _WinPatternOptionTile extends StatelessWidget {
  const _WinPatternOptionTile({
    required this.pattern,
    required this.isSelected,
    required this.onTap,
  });

  final WinPattern pattern;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final themeColors = LoteriaThemeColors.of(context);
    final isCarvedGold =
        themeColors.shapeStyle == ThemeShapeStyle.carvedStoneBevel;
    final activeColor =
        isCarvedGold ? themeColors.secondaryAccent : themeColors.accent;

    return Material(
      color: isSelected
          ? activeColor.withValues(alpha: themeColors.isDark ? 0.14 : 0.06)
          : themeColors.surface,
      shape: themeColors.cardShape(
        borderColor: isSelected
            ? activeColor.withValues(alpha: isCarvedGold ? 0.92 : 0.58)
            : themeColors.border.withValues(alpha: isCarvedGold ? 0.55 : 1.0),
        borderWidth: isSelected ? 1.7 : themeColors.borderWidth,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('win_pattern_chip_${pattern.name}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              WinPatternMiniGrid(
                pattern: pattern,
                isSelected: isSelected,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pattern.label,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: themeColors.ink,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      WinPatternMiniGrid.shortDescriptionFor(pattern),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              Icon(
                isCarvedGold
                    ? (isSelected
                        ? Icons.check_box_sharp
                        : Icons.check_box_outline_blank_sharp)
                    : (isSelected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded),
                color: isSelected
                    ? activeColor
                    : colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.color});

  final String title;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final themeColors = LoteriaThemeColors.of(context);
    final isCarvedGold =
        themeColors.shapeStyle == ThemeShapeStyle.carvedStoneBevel;
    final accentColor = color ?? Theme.of(context).colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.only(left: 4, right: 4, bottom: 8),
      child: Row(
        children: [
          if (isCarvedGold) ...[
            Transform.rotate(
              angle: 0.785398, // 45-degree chiseled gold diamond marker
              child: Container(
                width: 6,
                height: 6,
                color: accentColor,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Text(
            title.toUpperCase(),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontFamily: isCarvedGold
                      ? themeColors.displayFontFamily
                      : null,
                  color: accentColor,
                  fontWeight: FontWeight.w800,
                  letterSpacing: isCarvedGold ? 1.4 : 1.1,
                ),
          ),
          if (isCarvedGold) ...[
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                height: 1.0,
                color: accentColor.withValues(alpha: 0.35),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
