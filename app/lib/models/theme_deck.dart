import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'loteria_card.dart';

/// Built-in theme identifiers matching `assets/decks/<deckId>/`.
enum DeckThemeId {
  classic('classic', 'Clásica'),
  diaDeMuertos('dia_de_muertos', 'Día de Muertos'),
  luchaLibre('lucha_libre', 'Lucha Libre'),
  retro8Bit('retro_8bit', 'Retro 8-Bit'),
  regionalFood('regional_food', 'Comida Regional'),
  landmarks('landmarks', 'Monumentos'),
  mayaAztec('maya_aztec', 'Maya y Azteca');

  const DeckThemeId(this.id, this.displayName);

  final String id;
  final String displayName;

  /// Expected asset path to this theme's `deck.json` manifest.
  String get manifestAssetPath => 'assets/decks/$id/deck.json';
}

/// A themed 54-card Mexican Lotería deck loaded from a data-driven `deck.json`.
@immutable
class ThemeDeck {
  ThemeDeck({
    required this.deckId,
    required this.name,
    required this.description,
    required this.locale,
    required this.version,
    required List<LoteriaCard> cards,
  }) : cards = List<LoteriaCard>.unmodifiable(cards);

  /// Standard card count for Mexican Lotería.
  static const int standardCardCount = 54;

  final String deckId;
  final String name;
  final String description;
  final String locale;
  final int version;
  final List<LoteriaCard> cards;

  /// Parses a [ThemeDeck] from a decoded JSON map.
  ///
  /// When [validateStandardDeck] is true (default), enforces that the deck
  /// contains exactly 54 cards with unique IDs 1..54.
  factory ThemeDeck.fromJson(
    Map<String, dynamic> json, {
    bool validateStandardDeck = true,
  }) {
    final deck = switch (json) {
      {
        'deckId': final String deckId,
        'name': final String name,
        'description': final String description,
        'locale': final String locale,
        'version': final int version,
        'cards': final List<dynamic> rawCards,
      }
          when deckId.isNotEmpty && name.isNotEmpty && version >= 1 =>
        ThemeDeck(
          deckId: deckId,
          name: name,
          description: description,
          locale: locale,
          version: version,
          cards: rawCards
              .map(
                (dynamic entry) => entry is Map<String, dynamic>
                    ? LoteriaCard.fromJson(entry)
                    : throw FormatException(
                        'Card entry must be a JSON object: $entry',
                      ),
              )
              .toList(growable: false),
        ),
      _ => throw FormatException('Invalid ThemeDeck JSON: $json'),
    };

    final seenIds = <int>{};
    for (final card in deck.cards) {
      if (!seenIds.add(card.id)) {
        throw FormatException(
          'Duplicate card id ${card.id} in deck "${deck.deckId}"',
        );
      }
    }

    if (validateStandardDeck) {
      if (deck.cards.length != standardCardCount) {
        throw FormatException(
          'Expected $standardCardCount cards in deck "${deck.deckId}", '
          'found ${deck.cards.length}.',
        );
      }
      for (var id = 1; id <= standardCardCount; id++) {
        if (!seenIds.contains(id)) {
          throw FormatException(
            'Deck "${deck.deckId}" is missing required card id $id.',
          );
        }
      }
    }

    return deck;
  }

  /// Convenience factory for decoding a raw `deck.json` string.
  factory ThemeDeck.fromJsonString(
    String source, {
    bool validateStandardDeck = true,
  }) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('deck.json root must be a JSON object.');
    }
    return ThemeDeck.fromJson(
      decoded,
      validateStandardDeck: validateStandardDeck,
    );
  }

  /// Looks up a card by its numeric [id], or returns `null` if absent.
  LoteriaCard? cardById(int id) {
    for (final card in cards) {
      if (card.id == id) {
        return card;
      }
    }
    return null;
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'deckId': deckId,
      'name': name,
      'description': description,
      'locale': locale,
      'version': version,
      'cards': cards.map((card) => card.toJson()).toList(growable: false),
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ThemeDeck &&
            other.deckId == deckId &&
            other.name == name &&
            other.description == description &&
            other.locale == locale &&
            other.version == version &&
            listEquals(other.cards, cards);
  }

  @override
  int get hashCode => Object.hash(
        deckId,
        name,
        description,
        locale,
        version,
        Object.hashAll(cards),
      );

  @override
  String toString() =>
      'ThemeDeck(deckId: $deckId, name: $name, cards: ${cards.length})';
}
