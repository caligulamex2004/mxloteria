import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/loteria_card.dart';
import '../models/theme_deck.dart';
import 'deck_shuffler.dart';

/// Zero-indexed `(row, col)` coordinate on a 4×4 Lotería tabla.
typedef GridPosition = ({int row, int col});

/// An immutable 4×4 player board ("tabla") containing 16 unique Lotería cards.
@immutable
class Tabla {
  Tabla({
    required this.id,
    required this.deckId,
    required List<LoteriaCard> cells,
  }) : cells = List<LoteriaCard>.unmodifiable(cells) {
    if (this.cells.length != cellCount) {
      throw ArgumentError.value(
        cells.length,
        'cells',
        'A 4×4 tabla must contain exactly $cellCount cards.',
      );
    }
    final uniqueIds = this.cells.map((c) => c.id).toSet();
    if (uniqueIds.length != cellCount) {
      throw ArgumentError.value(
        cells,
        'cells',
        'All $cellCount cards on a tabla must have unique IDs.',
      );
    }
  }

  /// Width and height of a standard Mexican Lotería tabla.
  static const int gridSize = 4;

  /// Total number of cells on a 4×4 tabla.
  static const int cellCount = gridSize * gridSize;

  /// Identifier for this board instance (e.g., `tabla-1`).
  final String id;

  /// Identifier of the [ThemeDeck] used to generate this board.
  final String deckId;

  /// Row-major flat list of 16 unique cards.
  final List<LoteriaCard> cells;

  /// Returns the card at zero-indexed ([row], [col]).
  LoteriaCard cardAt(int row, int col) {
    RangeError.checkValueInInterval(row, 0, gridSize - 1, 'row');
    RangeError.checkValueInInterval(col, 0, gridSize - 1, 'col');
    return cells[row * gridSize + col];
  }

  /// Returns a 4×4 nested list representation of the tabla.
  List<List<LoteriaCard>> get grid {
    return List<List<LoteriaCard>>.generate(
      gridSize,
      (int row) => List<LoteriaCard>.unmodifiable(
        cells.sublist(row * gridSize, (row + 1) * gridSize),
      ),
      growable: false,
    );
  }

  /// Set of all 16 card IDs present on this tabla.
  Set<int> get cardIds =>
      Set<int>.unmodifiable(cells.map((LoteriaCard c) => c.id));

  /// Returns the `(row, col)` position of [cardId], or `null` if not on board.
  GridPosition? positionOfCard(int cardId) {
    for (var i = 0; i < cells.length; i++) {
      if (cells[i].id == cardId) {
        return (row: i ~/ gridSize, col: i % gridSize);
      }
    }
    return null;
  }

  /// Returns `true` if [cardId] appears on this tabla.
  bool containsCard(int cardId) => positionOfCard(cardId) != null;

  /// Ordered signature representing the exact card placement on the 4×4 grid.
  String get layoutSignature => cells.map((c) => c.id).join(',');

  /// Order-independent signature representing the unordered set of 16 cards.
  String get cardSetSignature {
    final sorted = cells.map((c) => c.id).toList()..sort();
    return sorted.join(',');
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is Tabla &&
            other.id == id &&
            other.deckId == deckId &&
            listEquals(other.cells, cells);
  }

  @override
  int get hashCode => Object.hash(id, deckId, Object.hashAll(cells));

  @override
  String toString() => 'Tabla(id: $id, deckId: $deckId)';
}

/// Generates randomized 4×4 [Tabla] boards from a [ThemeDeck].
class TablaGenerator {
  TablaGenerator({Random? random}) : _random = random ?? Random();

  final Random _random;

  /// Generates a single 4×4 [Tabla] of 16 unique cards sampled uniformly from
  /// [deck].
  Tabla generate(ThemeDeck deck, {String id = 'tabla-1'}) {
    if (deck.cards.length < Tabla.cellCount) {
      throw ArgumentError.value(
        deck.cards.length,
        'deck',
        'Deck "${deck.deckId}" must contain at least ${Tabla.cellCount} cards '
            'to generate a 4×4 tabla.',
      );
    }

    final shuffled = DeckShuffler.shuffleCards(deck.cards, random: _random);
    return Tabla(
      id: id,
      deckId: deck.deckId,
      cells: shuffled.sublist(0, Tabla.cellCount),
    );
  }

  /// Generates [count] distinct 4×4 tablas from [deck].
  ///
  /// By default ensures every tabla has a unique 4×4 layout. When
  /// [uniqueCardSets] is `true`, also ensures no two tablas share the exact
  /// same unordered set of 16 cards.
  List<Tabla> generateMultiple(
    ThemeDeck deck,
    int count, {
    bool uniqueCardSets = false,
    String idPrefix = 'tabla',
    int maxAttemptsPerTabla = 100,
  }) {
    if (count < 0) {
      throw ArgumentError.value(count, 'count', 'Must be non-negative.');
    }
    if (count == 0) {
      return const <Tabla>[];
    }
    if (deck.cards.length < Tabla.cellCount) {
      throw ArgumentError.value(
        deck.cards.length,
        'deck',
        'Deck "${deck.deckId}" must contain at least ${Tabla.cellCount} cards.',
      );
    }
    if (uniqueCardSets && deck.cards.length == Tabla.cellCount && count > 1) {
      throw StateError(
        'Cannot generate $count tablas with unique card sets from a '
        '${Tabla.cellCount}-card deck.',
      );
    }

    final tablas = <Tabla>[];
    final seenSignatures = <String>{};

    for (var i = 0; i < count; i++) {
      Tabla? candidate;
      for (var attempt = 0; attempt < maxAttemptsPerTabla; attempt++) {
        final generated = generate(deck, id: '$idPrefix-${i + 1}');
        final signature = uniqueCardSets
            ? generated.cardSetSignature
            : generated.layoutSignature;
        if (seenSignatures.add(signature)) {
          candidate = generated;
          break;
        }
      }
      if (candidate == null) {
        throw StateError(
          'Unable to generate unique tabla #${i + 1} after '
          '$maxAttemptsPerTabla attempts.',
        );
      }
      tablas.add(candidate);
    }

    return List<Tabla>.unmodifiable(tablas);
  }
}
