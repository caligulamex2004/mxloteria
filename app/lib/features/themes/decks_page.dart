import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/game_controller.dart';
import '../../models/models.dart';

/// Card **Decks** catalog under Settings.
///
/// Keeps **Clásica** free and active while displaying upcoming premium decks
/// behind a "Coming Soon" lock badge (with a `kDebugMode`-only unlock switch
/// for local art previewing during development).
class DecksPage extends StatelessWidget {
  const DecksPage({
    super.key,
    required this.controller,
  });

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        final colorScheme = Theme.of(context).colorScheme;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Decks'),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Card Artwork Decks',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'Switch the illustrated 54-card deck used across Gritón and Tabla.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 16),
              for (final deckId in DeckThemeId.values) ...[
                _DeckTile(
                  deckId: deckId,
                  isActive: controller.activeDeckTheme == deckId,
                  isUnlocked: controller.isDeckUnlocked(deckId),
                  onSelect: () => controller.loadDeck(deckId),
                ),
                const SizedBox(height: 10),
              ],
              if (kDebugMode) ...[
                const SizedBox(height: 12),
                Card(
                  margin: EdgeInsets.zero,
                  child: SwitchListTile(
                    key: const Key('debug_unlock_decks_switch'),
                    secondary: Icon(
                      Icons.bug_report_outlined,
                      color: colorScheme.primary,
                    ),
                    title: const Text('Developer Preview: Unlock All Decks'),
                    subtitle: const Text(
                      'Visible in debug builds only so you can preview upcoming deck art locally.',
                    ),
                    value: controller.debugUnlockAllDecks,
                    onChanged: controller.setDebugUnlockAllDecks,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _DeckTile extends StatelessWidget {
  const _DeckTile({
    required this.deckId,
    required this.isActive,
    required this.isUnlocked,
    required this.onSelect,
  });

  final DeckThemeId deckId;
  final bool isActive;
  final bool isUnlocked;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final style = DeckThemeStyle.fromDeckId(deckId.id);
    final colorScheme = Theme.of(context).colorScheme;
    final isFree = deckId == DeckThemeId.classic;

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isActive ? colorScheme.primary : colorScheme.outlineVariant,
          width: isActive ? 2 : 1,
        ),
      ),
      child: ListTile(
        key: Key('deck_tile_${deckId.id}'),
        leading: Container(
          width: 42,
          height: 54,
          decoration: BoxDecoration(
            color: style.backgroundColor,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: style.outerBorderColor, width: 2.5),
          ),
          child: Center(
            child: Icon(
              style.tokenIcon,
              size: 18,
              color: style.cornerAccentColor,
            ),
          ),
        ),
        title: Text(
          deckId.displayName,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          isFree
              ? 'Free default 54-card deck'
              : isUnlocked
                  ? 'Unlocked (Developer Preview)'
                  : 'Premium themed deck • Coming soon',
        ),
        trailing: isActive
            ? Chip(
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
              )
            : isUnlocked
                ? OutlinedButton(
                    onPressed: onSelect,
                    child: const Text('Use'),
                  )
                : const Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: Icon(Icons.lock_outline, size: 15),
                    label: Text('Coming Soon'),
                  ),
        onTap: isUnlocked && !isActive ? onSelect : null,
      ),
    );
  }
}
