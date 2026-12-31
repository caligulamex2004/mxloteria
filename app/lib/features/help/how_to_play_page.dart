import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/game_controller.dart';
import '../../models/game_settings.dart';
import '../../theme/app_theme.dart';
import '../settings/win_pattern_mini_grid.dart';
import 'onboarding_tour_page.dart';

/// In-app **How to Play & Tour** reference screen accessed from Settings.
///
/// Offers a 1-tap button to replay the interactive 5-slide walkthrough alongside
/// a scannable reference for traditional Mexican Lotería rules, visual 4×4
/// Win Patterns, ways to host with Loteria MX, and classic Lotería vocabulary.
class HowToPlayPage extends StatelessWidget {
  const HowToPlayPage({
    super.key,
    required this.controller,
  });

  final GameController controller;

  static const List<WinPattern> _guidePatterns = <WinPattern>[
    WinPattern.anyLine,
    WinPattern.fourCorners,
    WinPattern.centerSquare,
    WinPattern.xPattern,
    WinPattern.fullBoard,
  ];

  static const List<(String, String)> _roundSteps = <(String, String)>[
    (
      'Everyone Gets a 4×4 Tabla',
      'Each player has 16 unique cards on their board—either on the Tabla tab, printed US Letter sheets, or a guest phone via Party Play.',
    ),
    (
      'Pick Your Win Pattern',
      'Choose one or more winning patterns under Settings → Tabla Win Patterns before calling the first card.',
    ),
    (
      'El Gritón Calls the Deck',
      'Tap, swipe, or press Auto Play on Gritón. Listen to each traditional dicho or card name and mark matching squares.',
    ),
    (
      'Shout "¡Lotería!" & Verify',
      'First player to complete the pattern taps "¡Lotería!" (or shouts "¡Buenas!"). Loteria MX verifies every mark against Called History.',
    ),
  ];

  static const List<(String, String)> _glossaryEntries = <(String, String)>[
    (
      'El Gritón / La Gritona',
      'The caller who shuffles the 54-card deck and recites each card aloud.',
    ),
    (
      'La Tabla',
      'Each player\'s 4×4 board containing 16 cards from the 54-card deck.',
    ),
    (
      'El Dicho',
      'The traditional rhyming clue spoken before naming the card (e.g., "El que le cantó a San Pedro" for El Gallo).',
    ),
    (
      'Frijolitos',
      'Dry pinto beans traditionally used as markers on physical Tablas.',
    ),
    (
      '¡Corre y se va corriendo!',
      'The classic opening cry announced right before dealing card #1.',
    ),
    (
      '¡Buenas! / ¡Lotería!',
      'The celebratory shout when you complete the active winning pattern.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final themeColors = LoteriaThemeColors.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final icons = themeColors.icons;
    final isCarvedGold =
        themeColors.shapeStyle == ThemeShapeStyle.carvedStoneBevel;

    return Scaffold(
      key: const Key('how_to_play_page'),
      appBar: AppBar(
        title: const Text('How to Play'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          // Replay Interactive Tour Hero Card
          Card(
            margin: EdgeInsets.zero,
            shape: themeColors.cardShape(
              borderColor: themeColors.secondaryAccent,
              borderWidth: 1.5,
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.auto_stories_rounded,
                        color: themeColors.secondaryAccent,
                        size: 24,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Interactive Walkthrough',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: themeColors.ink,
                                  ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Try hands-on Gritón & Tabla demos and explore Big Screen, Printable Tablas, and themes in 5 quick slides.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const Key('replay_onboarding_tour_button'),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      showOnboardingTour(
                        context,
                        controller: controller,
                        markCompletedOnDismiss: false,
                      );
                    },
                    icon: const Icon(Icons.play_circle_outline_rounded, size: 20),
                    label: const Text('Replay Interactive Tour'),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 22),
          _GuideSectionTitle(
            title: 'How a Round Works',
            color: isCarvedGold
                ? themeColors.secondaryAccent
                : themeColors.festiveSlot(0, fallback: colorScheme.primary),
          ),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  for (var i = 0; i < _roundSteps.length; i++) ...[
                    if (i > 0)
                      Divider(
                        height: 20,
                        color: themeColors.border.withValues(alpha: 0.55),
                      ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: ShapeDecoration(
                            color: themeColors.accent.withValues(alpha: 0.14),
                            shape: themeColors.pillShape(
                              borderColor:
                                  themeColors.accent.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            '${i + 1}',
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: themeColors.accent,
                                ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _roundSteps[i].$1,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: themeColors.ink,
                                    ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _roundSteps[i].$2,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                      height: 1.4,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 22),
          _GuideSectionTitle(
            title: 'Winning Patterns',
            color: isCarvedGold
                ? themeColors.secondaryAccent
                : themeColors.festiveSlot(2, fallback: colorScheme.primary),
          ),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  for (var i = 0; i < _guidePatterns.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    Row(
                      children: [
                        WinPatternMiniGrid(
                          pattern: _guidePatterns[i],
                          isSelected: true,
                          size: 40,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _guidePatterns[i].label,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: themeColors.ink,
                                    ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                WinPatternMiniGrid.shortDescriptionFor(
                                  _guidePatterns[i],
                                ),
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 22),
          _GuideSectionTitle(
            title: 'Ways to Host in Loteria MX',
            color: isCarvedGold
                ? themeColors.secondaryAccent
                : themeColors.festiveSlot(3, fallback: colorScheme.primary),
          ),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(icons.bigScreen, color: themeColors.accent),
                  title: const Text(
                    'Big Screen & Party Play',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Tap the cast button on Gritón to mirror the caller onto any TV/laptop browser on your home Wi-Fi, and let guests scan a QR code for synced phone Tablas.',
                  ),
                ),
                Divider(
                  height: 1,
                  indent: 16,
                  endIndent: 16,
                  color: themeColors.border.withValues(alpha: 0.55),
                ),
                ListTile(
                  leading:
                      Icon(icons.print, color: themeColors.secondaryAccent),
                  title: const Text(
                    'Printable US Letter Tablas',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Tap the print icon on the Tabla tab to export unique 1-up or 2-up PDF boards styled with your active deck.',
                  ),
                ),
                Divider(
                  height: 1,
                  indent: 16,
                  endIndent: 16,
                  color: themeColors.border.withValues(alpha: 0.55),
                ),
                ListTile(
                  leading: Icon(icons.rapidFire, color: themeColors.accent),
                  title: const Text(
                    '¡Ponte las pilas! Mode',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Fast-paced back-to-back card names with no countdown timer and hidden Recently Called history.',
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),
          _GuideSectionTitle(
            title: 'Classic Lotería Glossary',
            color: isCarvedGold
                ? themeColors.secondaryAccent
                : themeColors.festiveSlot(5, fallback: colorScheme.primary),
          ),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < _glossaryEntries.length; i++) ...[
                    if (i > 0)
                      Divider(
                        height: 18,
                        color: themeColors.border.withValues(alpha: 0.55),
                      ),
                    Text(
                      _glossaryEntries[i].$1,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: themeColors.ink,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _glossaryEntries[i].$2,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuideSectionTitle extends StatelessWidget {
  const _GuideSectionTitle({
    required this.title,
    required this.color,
  });

  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final themeColors = LoteriaThemeColors.of(context);
    final isCarvedGold =
        themeColors.shapeStyle == ThemeShapeStyle.carvedStoneBevel;

    return Padding(
      padding: const EdgeInsets.only(left: 4, right: 4, bottom: 8),
      child: Row(
        children: [
          if (isCarvedGold) ...[
            Transform.rotate(
              angle: 0.785398,
              child: Container(
                width: 6,
                height: 6,
                color: color,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Text(
            title.toUpperCase(),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontFamily:
                      isCarvedGold ? themeColors.displayFontFamily : null,
                  color: color,
                  fontWeight: FontWeight.w800,
                  letterSpacing: isCarvedGold ? 1.5 : 0.9,
                ),
          ),
          if (isCarvedGold) ...[
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                height: 1,
                color: color.withValues(alpha: 0.32),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
