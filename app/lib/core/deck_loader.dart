import 'package:flutter/services.dart';

import '../models/theme_deck.dart';
import 'placeholder_deck.dart';

/// Loads a [ThemeDeck] from its bundled `deck.json` asset, falling back to a
/// 54-card placeholder deck when the theme's manifest is not bundled yet.
class DeckLoader {
  const DeckLoader({this.bundle});

  final AssetBundle? bundle;

  Future<ThemeDeck> load(DeckThemeId theme) async {
    final activeBundle = bundle ?? rootBundle;
    try {
      final rawJson = await activeBundle.loadString(theme.manifestAssetPath);
      return ThemeDeck.fromJsonString(rawJson);
    } catch (_) {
      // If a themed deck.json isn't bundled yet (e.g., dia_de_muertos),
      // reuse classic card titles/dichos with this theme's asset paths so
      // banners display authentic Lotería names during framing QA.
      if (theme != DeckThemeId.classic) {
        try {
          final classicRaw = await activeBundle.loadString(
            DeckThemeId.classic.manifestAssetPath,
          );
          final classicDeck = ThemeDeck.fromJsonString(classicRaw);
          return ThemeDeck(
            deckId: theme.id,
            name: theme.displayName,
            description: classicDeck.description,
            locale: classicDeck.locale,
            version: classicDeck.version,
            cards: classicDeck.cards
                .map(
                  (card) => card.copyWith(
                    imagePath:
                        'assets/decks/${theme.id}/${card.id.toString().padLeft(2, '0')}.webp',
                  ),
                )
                .toList(growable: false),
          );
        } catch (_) {
          // Fall through to pure placeholder deck.
        }
      }
      return PlaceholderDeckFactory.createForTheme(theme);
    }
  }
}
