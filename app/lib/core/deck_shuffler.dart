import 'dart:math';

import '../models/loteria_card.dart';
import '../models/theme_deck.dart';

/// Fisher-Yates deck shuffler and Gritón draw pile manager.
///
/// Draws cards one by one without replacement, tracks draw history, and
/// supports deterministic testing via an injectable [Random] instance.
class DeckShuffler {
  DeckShuffler(ThemeDeck deck, {Random? random})
      : this.fromCards(deck.cards, random: random);

  DeckShuffler.fromCards(List<LoteriaCard> cards, {Random? random})
      : _sourceCards = List<LoteriaCard>.unmodifiable(cards),
        _random = random ?? Random() {
    if (_sourceCards.isEmpty) {
      throw ArgumentError.value(
        cards,
        'cards',
        'DeckShuffler requires at least one card.',
      );
    }
    _deckOrder = shuffleCards(_sourceCards, random: _random);
  }

  /// Restores a [DeckShuffler] from an already-ordered card sequence and
  /// [drawnCount] (e.g., when remapping card metadata to a newly loaded deck).
  DeckShuffler.fromOrderedCards(
    List<LoteriaCard> orderedCards, {
    int drawnCount = 0,
    Random? random,
  })  : _sourceCards = List<LoteriaCard>.unmodifiable(orderedCards),
        _random = random ?? Random() {
    if (_sourceCards.isEmpty) {
      throw ArgumentError.value(
        orderedCards,
        'orderedCards',
        'DeckShuffler requires at least one card.',
      );
    }
    RangeError.checkValueInInterval(
      drawnCount,
      0,
      _sourceCards.length,
      'drawnCount',
    );
    _deckOrder = List<LoteriaCard>.of(_sourceCards);
    _nextIndex = drawnCount;
    for (var i = 0; i < drawnCount; i++) {
      _drawnCardIds.add(_deckOrder[i].id);
    }
  }

  final List<LoteriaCard> _sourceCards;
  Random _random;
  late List<LoteriaCard> _deckOrder;
  int _nextIndex = 0;
  final Set<int> _drawnCardIds = <int>{};

  /// Total number of cards in the deck.
  int get totalCards => _sourceCards.length;

  /// Number of cards drawn so far in the current round.
  int get drawnCount => _nextIndex;

  /// Number of cards left to draw in the current round.
  int get remainingCount => _deckOrder.length - _nextIndex;

  /// True once all cards in the deck have been drawn.
  bool get isExhausted => _nextIndex >= _deckOrder.length;

  /// True while at least one card remains in the draw pile.
  bool get hasNext => !isExhausted;

  /// Most recently drawn card, or `null` if no card has been drawn yet.
  LoteriaCard? get currentCard =>
      _nextIndex == 0 ? null : _deckOrder[_nextIndex - 1];

  /// Cards drawn so far in chronological draw order (oldest to newest).
  List<LoteriaCard> get drawnCards =>
      List<LoteriaCard>.unmodifiable(_deckOrder.sublist(0, _nextIndex));

  /// Unmodifiable set of card IDs that have been drawn this round.
  Set<int> get drawnCardIds => Set<int>.unmodifiable(_drawnCardIds);

  /// Unmodifiable list of cards not yet drawn, in their upcoming draw order.
  List<LoteriaCard> get remainingCards =>
      List<LoteriaCard>.unmodifiable(_deckOrder.sublist(_nextIndex));

  /// Draws and returns the next card from the shuffled deck, or `null` if the
  /// deck is exhausted.
  LoteriaCard? drawNext() {
    if (isExhausted) {
      return null;
    }
    final card = _deckOrder[_nextIndex];
    _nextIndex++;
    _drawnCardIds.add(card.id);
    return card;
  }

  /// Returns `true` if a card with [cardId] has already been drawn this round.
  bool hasBeenDrawn(int cardId) => _drawnCardIds.contains(cardId);

  /// Resets draw history and performs a fresh Fisher-Yates shuffle.
  void reshuffle({Random? random}) {
    if (random != null) {
      _random = random;
    }
    _deckOrder = shuffleCards(_sourceCards, random: _random);
    _nextIndex = 0;
    _drawnCardIds.clear();
  }

  /// Returns a new list containing [cards] permuted with Fisher-Yates shuffle.
  ///
  /// Does not mutate the input [cards] list.
  static List<LoteriaCard> shuffleCards(
    List<LoteriaCard> cards, {
    Random? random,
  }) {
    final rng = random ?? Random();
    final copy = List<LoteriaCard>.of(cards);
    for (var i = copy.length - 1; i > 0; i--) {
      final j = rng.nextInt(i + 1);
      final temp = copy[i];
      copy[i] = copy[j];
      copy[j] = temp;
    }
    return copy;
  }
}
