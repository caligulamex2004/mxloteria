import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mxloteria/core/core.dart';
import 'package:mxloteria/models/models.dart';

void main() {
  group('WinPatternValidator', () {
    const validator = WinPatternValidator();
    late ThemeDeck placeholderDeck;
    late Tabla orderedTabla;

    // Creates a predictable 4x4 tabla containing card IDs 1..16 in row-major order:
    //  [ 1,  2,  3,  4]
    //  [ 5,  6,  7,  8]
    //  [ 9, 10, 11, 12]
    //  [13, 14, 15, 16]
    setUp(() {
      placeholderDeck = PlaceholderDeckFactory.create();
      orderedTabla = Tabla(
        id: 'ordered-tabla',
        deckId: placeholderDeck.deckId,
        cells: placeholderDeck.cards.sublist(0, Tabla.cellCount),
      );
    });

    test('validates horizontal rows', () {
      for (var row = 0; row < Tabla.gridSize; row++) {
        final rowIds = <int>{
          for (var col = 0; col < Tabla.gridSize; col++)
            orderedTabla.cardAt(row, col).id,
        };
        final result = validator.validate(
          tabla: orderedTabla,
          markedCardIds: rowIds,
          patterns: const <WinPattern>{WinPattern.horizontal},
        );
        expect(result.isWinner, isTrue, reason: 'Row $row should win');
        expect(result.primaryMatch?.pattern, equals(WinPattern.horizontal));
        expect(result.primaryMatch?.cardIds.toSet(), equals(rowIds));
      }

      // Three in a row is not a win.
      expect(
        validator.isWinningTabla(
          tabla: orderedTabla,
          markedCardIds: const <int>{1, 2, 3},
          patterns: const <WinPattern>{WinPattern.horizontal},
        ),
        isFalse,
      );
    });

    test('validates vertical columns', () {
      for (var col = 0; col < Tabla.gridSize; col++) {
        final colIds = <int>{
          for (var row = 0; row < Tabla.gridSize; row++)
            orderedTabla.cardAt(row, col).id,
        };
        final result = validator.validate(
          tabla: orderedTabla,
          markedCardIds: colIds,
          patterns: const <WinPattern>{WinPattern.vertical},
        );
        expect(result.isWinner, isTrue, reason: 'Column $col should win');
        expect(result.primaryMatch?.pattern, equals(WinPattern.vertical));
      }

      expect(
        validator.isWinningTabla(
          tabla: orderedTabla,
          markedCardIds: const <int>{1, 5, 9},
          patterns: const <WinPattern>{WinPattern.vertical},
        ),
        isFalse,
      );
    });

    test('validates main diagonal and anti-diagonal', () {
      // Main diagonal: 1, 6, 11, 16
      expect(
        validator.isWinningTabla(
          tabla: orderedTabla,
          markedCardIds: const <int>{1, 6, 11, 16},
          patterns: const <WinPattern>{WinPattern.diagonal},
        ),
        isTrue,
      );

      // Anti-diagonal: 4, 7, 10, 13
      expect(
        validator.isWinningTabla(
          tabla: orderedTabla,
          markedCardIds: const <int>{4, 7, 10, 13},
          patterns: const <WinPattern>{WinPattern.diagonal},
        ),
        isTrue,
      );

      expect(
        validator.isWinningTabla(
          tabla: orderedTabla,
          markedCardIds: const <int>{1, 6, 11, 15},
          patterns: const <WinPattern>{WinPattern.diagonal},
        ),
        isFalse,
      );
    });

    test('anyLine matches rows, columns, and diagonals but not four corners',
        () {
      expect(
        validator.isWinningTabla(
          tabla: orderedTabla,
          markedCardIds: const <int>{5, 6, 7, 8},
          patterns: const <WinPattern>{WinPattern.anyLine},
        ),
        isTrue,
      );
      expect(
        validator.isWinningTabla(
          tabla: orderedTabla,
          markedCardIds: const <int>{2, 6, 10, 14},
          patterns: const <WinPattern>{WinPattern.anyLine},
        ),
        isTrue,
      );
      expect(
        validator.isWinningTabla(
          tabla: orderedTabla,
          markedCardIds: const <int>{1, 6, 11, 16},
          patterns: const <WinPattern>{WinPattern.anyLine},
        ),
        isTrue,
      );
      expect(
        validator.isWinningTabla(
          tabla: orderedTabla,
          markedCardIds: const <int>{1, 4, 13, 16},
          patterns: const <WinPattern>{WinPattern.anyLine},
        ),
        isFalse,
      );
    });

    test('validates fourCorners (Cuatro Esquinas)', () {
      expect(
        validator.isWinningTabla(
          tabla: orderedTabla,
          markedCardIds: const <int>{1, 4, 13, 16},
          patterns: const <WinPattern>{WinPattern.fourCorners},
        ),
        isTrue,
      );
      expect(
        validator.isWinningTabla(
          tabla: orderedTabla,
          markedCardIds: const <int>{1, 4, 13, 15},
          patterns: const <WinPattern>{WinPattern.fourCorners},
        ),
        isFalse,
      );
    });

    test('validates centerSquare (Pozo) and anySquare2x2 (Cuadrito)', () {
      // Center 2x2: 6, 7, 10, 11
      expect(
        validator.isWinningTabla(
          tabla: orderedTabla,
          markedCardIds: const <int>{6, 7, 10, 11},
          patterns: const <WinPattern>{WinPattern.centerSquare},
        ),
        isTrue,
      );

      // Top-left 2x2: 1, 2, 5, 6 does not satisfy centerSquare, but satisfies anySquare2x2.
      expect(
        validator.isWinningTabla(
          tabla: orderedTabla,
          markedCardIds: const <int>{1, 2, 5, 6},
          patterns: const <WinPattern>{WinPattern.centerSquare},
        ),
        isFalse,
      );
      expect(
        validator.isWinningTabla(
          tabla: orderedTabla,
          markedCardIds: const <int>{1, 2, 5, 6},
          patterns: const <WinPattern>{WinPattern.anySquare2x2},
        ),
        isTrue,
      );

      // Bottom-right 2x2: 11, 12, 15, 16
      expect(
        validator.isWinningTabla(
          tabla: orderedTabla,
          markedCardIds: const <int>{11, 12, 15, 16},
          patterns: const <WinPattern>{WinPattern.anySquare2x2},
        ),
        isTrue,
      );
    });

    test('validates xPattern (both diagonals) and fullBoard (Tabla Llena)', () {
      // Single diagonal is insufficient for X.
      expect(
        validator.isWinningTabla(
          tabla: orderedTabla,
          markedCardIds: const <int>{1, 6, 11, 16},
          patterns: const <WinPattern>{WinPattern.xPattern},
        ),
        isFalse,
      );

      // Both diagonals: 1, 4, 6, 7, 10, 11, 13, 16
      expect(
        validator.isWinningTabla(
          tabla: orderedTabla,
          markedCardIds: const <int>{1, 4, 6, 7, 10, 11, 13, 16},
          patterns: const <WinPattern>{WinPattern.xPattern},
        ),
        isTrue,
      );

      // 15 cards is not fullBoard; all 16 is fullBoard.
      expect(
        validator.isWinningTabla(
          tabla: orderedTabla,
          markedCardIds: <int>{for (var i = 1; i <= 15; i++) i},
          patterns: const <WinPattern>{WinPattern.fullBoard},
        ),
        isFalse,
      );
      expect(
        validator.isWinningTabla(
          tabla: orderedTabla,
          markedCardIds: <int>{for (var i = 1; i <= 16; i++) i},
          patterns: const <WinPattern>{WinPattern.fullBoard},
        ),
        isTrue,
      );
    });

    test('enforces strict validation against calledCardIds and flags invalid marks',
        () {
      // Player marks top row {1, 2, 3, 4}, but card 4 was NOT called yet.
      final invalidClaim = validator.validate(
        tabla: orderedTabla,
        markedCardIds: const <int>{1, 2, 3, 4},
        calledCardIds: const <int>{1, 2, 3, 20, 35},
        patterns: const <WinPattern>{WinPattern.anyLine},
      );

      expect(invalidClaim.isWinner, isFalse);
      expect(invalidClaim.invalidMarkedCardIds, equals(const <int>{4}));

      // Once card 4 is called, the claim succeeds; an extra uncalled mark on
      // card 12 is still reported in invalidMarkedCardIds.
      final validClaimWithExtra = validator.validate(
        tabla: orderedTabla,
        markedCardIds: const <int>{1, 2, 3, 4, 12, 54},
        calledCardIds: const <int>{1, 2, 3, 4, 20},
        patterns: const <WinPattern>{WinPattern.anyLine},
      );

      expect(validClaimWithExtra.isWinner, isTrue);
      expect(
        validClaimWithExtra.invalidMarkedCardIds,
        equals(const <int>{12}),
      );
    });

    test('integrates end-to-end with DeckShuffler and TablaGenerator', () {
      final shuffler = DeckShuffler(placeholderDeck, random: Random(101));
      final tabla = TablaGenerator(random: Random(202)).generate(placeholderDeck);

      var wonLineAtDraw = -1;
      var wonFullBoardAtDraw = -1;

      while (shuffler.hasNext) {
        shuffler.drawNext();
        final called = shuffler.drawnCardIds;

        if (wonLineAtDraw == -1 &&
            validator.isWinningTabla(
              tabla: tabla,
              markedCardIds: called,
              calledCardIds: called,
              patterns: const <WinPattern>{WinPattern.anyLine},
            )) {
          wonLineAtDraw = shuffler.drawnCount;
        }

        if (wonFullBoardAtDraw == -1 &&
            validator.isWinningTabla(
              tabla: tabla,
              markedCardIds: called,
              calledCardIds: called,
              patterns: const <WinPattern>{WinPattern.fullBoard},
            )) {
          wonFullBoardAtDraw = shuffler.drawnCount;
        }
      }

      expect(wonLineAtDraw, greaterThanOrEqualTo(4));
      expect(wonFullBoardAtDraw, greaterThanOrEqualTo(16));
      expect(wonFullBoardAtDraw, greaterThanOrEqualTo(wonLineAtDraw));
    });
  });
}
