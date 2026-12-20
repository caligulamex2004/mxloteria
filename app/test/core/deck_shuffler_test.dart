import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mxloteria/core/core.dart';
import 'package:mxloteria/models/models.dart';

void main() {
  group('DeckShuffler', () {
    late ThemeDeck placeholderDeck;

    setUp(() {
      placeholderDeck = PlaceholderDeckFactory.create();
    });

    test('starts with 54 remaining cards and empty draw history', () {
      final shuffler = DeckShuffler(placeholderDeck, random: Random(1));

      expect(shuffler.totalCards, equals(54));
      expect(shuffler.drawnCount, equals(0));
      expect(shuffler.remainingCount, equals(54));
      expect(shuffler.currentCard, isNull);
      expect(shuffler.drawnCards, isEmpty);
      expect(shuffler.drawnCardIds, isEmpty);
      expect(shuffler.isExhausted, isFalse);
      expect(shuffler.hasNext, isTrue);
    });

    test('draws all 54 cards without duplicates and then returns null', () {
      final shuffler = DeckShuffler(placeholderDeck, random: Random(42));
      final drawnIds = <int>[];

      while (shuffler.hasNext) {
        final card = shuffler.drawNext();
        expect(card, isNotNull);
        drawnIds.add(card!.id);
        expect(shuffler.currentCard, equals(card));
        expect(shuffler.hasBeenDrawn(card.id), isTrue);
      }

      expect(drawnIds, hasLength(54));
      expect(drawnIds.toSet(), equals(<int>{for (var i = 1; i <= 54; i++) i}));
      expect(shuffler.drawnCount, equals(54));
      expect(shuffler.remainingCount, equals(0));
      expect(shuffler.isExhausted, isTrue);

      final lastCard = shuffler.currentCard;
      expect(shuffler.drawNext(), isNull);
      expect(shuffler.currentCard, equals(lastCard));
      expect(shuffler.drawnCards, hasLength(54));
    });

    test('is deterministic for a given Random seed and differs across seeds',
        () {
      final first = DeckShuffler(placeholderDeck, random: Random(1234));
      final second = DeckShuffler(placeholderDeck, random: Random(1234));
      final different = DeckShuffler(placeholderDeck, random: Random(5678));

      final orderA = <int>[
        for (var i = 0; i < 54; i++) first.drawNext()!.id,
      ];
      final orderB = <int>[
        for (var i = 0; i < 54; i++) second.drawNext()!.id,
      ];
      final orderC = <int>[
        for (var i = 0; i < 54; i++) different.drawNext()!.id,
      ];

      expect(orderA, equals(orderB));
      expect(orderA, isNot(equals(orderC)));
    });

    test('reshuffle clears draw state and deals a fresh 54-card round', () {
      final shuffler = DeckShuffler(placeholderDeck, random: Random(7));
      final firstRun = <int>[
        for (var i = 0; i < 10; i++) shuffler.drawNext()!.id,
      ];

      expect(shuffler.drawnCount, equals(10));
      expect(shuffler.hasBeenDrawn(firstRun.first), isTrue);

      shuffler.reshuffle(random: Random(99));

      expect(shuffler.drawnCount, equals(0));
      expect(shuffler.remainingCount, equals(54));
      expect(shuffler.currentCard, isNull);
      expect(shuffler.drawnCards, isEmpty);
      expect(shuffler.hasBeenDrawn(firstRun.first), isFalse);

      final secondRun = <int>[
        for (var i = 0; i < 10; i++) shuffler.drawNext()!.id,
      ];
      expect(secondRun, isNot(equals(firstRun)));
    });

    test('shuffleCards does not mutate the original card list', () {
      final originalOrder = placeholderDeck.cards.map((c) => c.id).toList();
      final shuffled = DeckShuffler.shuffleCards(
        placeholderDeck.cards,
        random: Random(11),
      );

      expect(placeholderDeck.cards.map((c) => c.id).toList(),
          equals(originalOrder));
      expect(shuffled.map((c) => c.id).toSet(), equals(originalOrder.toSet()));
      expect(shuffled.map((c) => c.id).toList(), isNot(equals(originalOrder)));
    });

    test('throws ArgumentError when initialized with an empty card list', () {
      expect(
        () => DeckShuffler.fromCards(const <LoteriaCard>[]),
        throwsArgumentError,
      );
    });
  });
}
