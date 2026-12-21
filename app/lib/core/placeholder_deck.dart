import '../models/loteria_card.dart';
import '../models/theme_deck.dart';

/// Generates deterministic 54-card placeholder decks for development, UI
/// prototyping, and unit tests before final artwork and audio assets exist.
class PlaceholderDeckFactory {
  const PlaceholderDeckFactory._();

  /// Builds a placeholder [ThemeDeck] adhering to the `deck.json` schema.
  static ThemeDeck create({
    String deckId = 'classic',
    String name = 'Placeholder Deck',
    String description = 'Baraja de prueba de 54 cartas (placeholder).',
    String locale = 'es-MX',
    int version = 1,
    int cardCount = ThemeDeck.standardCardCount,
  }) {
    if (cardCount < 1) {
      throw ArgumentError.value(
        cardCount,
        'cardCount',
        'Must be at least 1.',
      );
    }

    final cards = List<LoteriaCard>.generate(cardCount, (int index) {
      final id = index + 1;
      final padded = id.toString().padLeft(2, '0');
      return LoteriaCard(
        id: id,
        name: 'Carta $padded',
        dicho: 'Dicho de prueba para la carta $padded.',
        imagePath: 'assets/decks/$deckId/$padded.webp',
        audioNamePath: 'assets/audio/es_mx_names/$padded.m4a',
        audioDichoPath: 'assets/audio/es_mx_dichos/$padded.m4a',
        isPlaceholder: true,
      );
    });

    return ThemeDeck(
      deckId: deckId,
      name: name,
      description: description,
      locale: locale,
      version: version,
      cards: cards,
    );
  }

  /// Builds a 54-card placeholder deck for one of the built-in [DeckThemeId]s.
  static ThemeDeck createForTheme(DeckThemeId theme) {
    return create(
      deckId: theme.id,
      name: '${theme.displayName} (Placeholder)',
      description:
          'Baraja temporal de 54 cartas para el tema ${theme.displayName}.',
    );
  }
}
