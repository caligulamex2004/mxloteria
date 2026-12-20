import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mxloteria/core/core.dart';
import 'package:mxloteria/models/models.dart';

void main() {
  group('TablaGenerator', () {
    late ThemeDeck placeholderDeck;

    setUp(() {
      placeholderDeck = PlaceholderDeckFactory.create();
    });

    test('generates a valid 4x4 tabla with 16 unique cards from the deck', () {
      final generator = TablaGenerator(random: Random(42));
      final tabla = generator.generate(placeholderDeck, id: 'tabla-player-1');

      expect(tabla.id, equals('tabla-player-1'));
      expect(tabla.deckId, equals(placeholderDeck.deckId));
      expect(tabla.cells, hasLength(Tabla.cellCount));
      expect(tabla.cardIds, hasLength(Tabla.cellCount));

      final validDeckIds = placeholderDeck.cards.map((c) => c.id).toSet();
      expect(validDeckIds.containsAll(tabla.cardIds), isTrue);

      final grid = tabla.grid;
      expect(grid, hasLength(Tabla.gridSize));
      for (var r = 0; r < Tabla.gridSize; r++) {
        expect(grid[r], hasLength(Tabla.gridSize));
        for (var c = 0; c < Tabla.gridSize; c++) {
          final card = tabla.cardAt(r, c);
          expect(grid[r][c], equals(card));
          expect(tabla.positionOfCard(card.id), equals((row: r, col: c)));
          expect(tabla.containsCard(card.id), isTrue);
        }
      }

      expect(tabla.positionOfCard(999), isNull);
      expect(tabla.containsCard(999), isFalse);
    });

    test('cardAt validates grid bounds', () {
      final tabla = TablaGenerator(random: Random(1)).generate(placeholderDeck);

      expect(() => tabla.cardAt(-1, 0), throwsRangeError);
      expect(() => tabla.cardAt(4, 0), throwsRangeError);
      expect(() => tabla.cardAt(0, -1), throwsRangeError);
      expect(() => tabla.cardAt(0, 4), throwsRangeError);
    });

    test('produces deterministic tablas with the same Random seed', () {
      final tablaA =
          TablaGenerator(random: Random(2026)).generate(placeholderDeck);
      final tablaB =
          TablaGenerator(random: Random(2026)).generate(placeholderDeck);

      expect(tablaA, equals(tablaB));
      expect(tablaA.layoutSignature, equals(tablaB.layoutSignature));
    });

    test('generateMultiple creates distinct tablas with unique layouts', () {
      final generator = TablaGenerator(random: Random(77));
      final tablas = generator.generateMultiple(placeholderDeck, 12);

      expect(tablas, hasLength(12));
      expect(tablas.map((t) => t.id).toSet(), hasLength(12));
      expect(tablas.map((t) => t.layoutSignature).toSet(), hasLength(12));
    });

    test('generateMultiple supports uniqueCardSets enforcement', () {
      final generator = TablaGenerator(random: Random(88));
      final tablas = generator.generateMultiple(
        placeholderDeck,
        10,
        uniqueCardSets: true,
      );

      expect(tablas.map((t) => t.cardSetSignature).toSet(), hasLength(10));
    });

    test('throws when deck has fewer than 16 cards or uniqueness is impossible',
        () {
      final smallDeck = PlaceholderDeckFactory.create(cardCount: 15);
      final exactDeck = PlaceholderDeckFactory.create(cardCount: 16);
      final generator = TablaGenerator(random: Random(3));

      expect(() => generator.generate(smallDeck), throwsArgumentError);
      expect(
        () => generator.generateMultiple(placeholderDeck, -1),
        throwsArgumentError,
      );
      expect(
        generator.generateMultiple(placeholderDeck, 0),
        isEmpty,
      );
      expect(
        () => generator.generateMultiple(
          exactDeck,
          2,
          uniqueCardSets: true,
        ),
        throwsStateError,
      );
    });

    test('Tabla constructor rejects invalid cell counts or duplicate IDs', () {
      final cards = placeholderDeck.cards.sublist(0, 16);
      final withDuplicate = <LoteriaCard>[cards.first, ...cards.sublist(0, 15)];

      expect(
        () => Tabla(id: 'bad-len', deckId: 'classic', cells: cards.sublist(0, 15)),
        throwsArgumentError,
      );
      expect(
        () => Tabla(id: 'dup', deckId: 'classic', cells: withDuplicate),
        throwsArgumentError,
      );
    });
  });
}
