import 'package:flutter_test/flutter_test.dart';
import 'package:mxloteria/core/core.dart';
import 'package:mxloteria/models/models.dart';
import 'package:mxloteria/services/purchase_service.dart';
import 'package:mxloteria/services/settings_storage.dart';

class _InMemoryDeckLoader extends DeckLoader {
  const _InMemoryDeckLoader();

  @override
  Future<ThemeDeck> load(DeckThemeId theme) async {
    return PlaceholderDeckFactory.createForTheme(theme);
  }
}

void main() {
  group('GameController', () {
    late InMemorySettingsStorage storage;
    late GameController controller;

    setUp(() {
      storage = InMemorySettingsStorage();
      controller = GameController(
        deckLoader: const _InMemoryDeckLoader(),
        settingsStorage: storage,
        randomSeed: 42,
      );
    });

    tearDown(() {
      controller.dispose();
    });

    test('starts ready with 54 remaining cards and classic deck active', () {
      expect(controller.activeDeckTheme, equals(DeckThemeId.classic));
      expect(controller.currentCard, isNull);
      expect(controller.drawnCount, equals(0));
      expect(controller.remainingCount, equals(54));
      expect(controller.isRoundInProgress, isFalse);
      expect(controller.isAutoPlaying, isFalse);
    });

    test('draws unique cards and reshuffle resets round cleanly', () {
      final first = controller.drawNext();
      final second = controller.drawNext();

      expect(first, isNotNull);
      expect(second, isNotNull);
      expect(first!.id, isNot(equals(second!.id)));
      expect(controller.drawnCount, equals(2));
      expect(controller.remainingCount, equals(52));

      controller.toggleMark(controller.tabla.cells.first.id);
      expect(controller.markedCardIds, hasLength(1));

      controller.reshuffleRound();
      expect(controller.drawnCount, equals(0));
      expect(controller.remainingCount, equals(54));
      expect(controller.currentCard, isNull);
      expect(controller.markedCardIds, isEmpty);
    });

    test('validates Tabla marks strictly against Gritón called cards', () {
      final topRowIds = <int>[
        for (var col = 0; col < Tabla.gridSize; col++)
          controller.tabla.cardAt(0, col).id,
      ];

      // Mark top row before Gritón calls anything -> invalid claim, uncalled flagged.
      for (final id in topRowIds) {
        controller.toggleMark(id);
      }

      final premature = controller.claimLoteria();
      expect(premature.isWinner, isFalse);
      expect(premature.invalidMarkedCardIds, equals(topRowIds.toSet()));

      // Draw cards until all 4 top-row cards have been called by Gritón.
      while (!controller.drawnCardIds.containsAll(topRowIds)) {
        controller.drawNext();
      }

      final valid = controller.claimLoteria();
      expect(valid.isWinner, isTrue);
      expect(valid.invalidMarkedCardIds, isEmpty);
    });

    test('enforces at least one active win pattern', () {
      controller.toggleWinPattern(WinPattern.fourCorners);
      expect(
        controller.settings.enabledWinPatterns,
        equals(const <WinPattern>{WinPattern.anyLine}),
      );

      // Attempting to remove the last remaining pattern is a no-op.
      controller.toggleWinPattern(WinPattern.anyLine);
      expect(
        controller.settings.enabledWinPatterns,
        equals(const <WinPattern>{WinPattern.anyLine}),
      );
    });

    test('locks premium decks by default and supports debug unlock', () async {
      expect(controller.isDeckUnlocked(DeckThemeId.classic), isTrue);
      expect(controller.isDeckUnlocked(DeckThemeId.diaDeMuertos), isFalse);

      // Locked deck cannot be loaded.
      await controller.loadDeck(DeckThemeId.diaDeMuertos);
      expect(controller.activeDeckTheme, equals(DeckThemeId.classic));

      // Unlock in debug mode and switch deck.
      controller.setDebugUnlockAllDecks(true);
      expect(controller.isDeckUnlocked(DeckThemeId.diaDeMuertos), isTrue);

      await controller.loadDeck(DeckThemeId.diaDeMuertos);
      expect(controller.activeDeckTheme, equals(DeckThemeId.diaDeMuertos));
    });

    test('persists settings and safely rejects unentitled saved deck on launch',
        () async {
      // Simulate saved settings requesting a locked premium deck.
      final seededStorage = InMemorySettingsStorage(
        initialSettings: const GameSettings(
          activeDeckId: 'dia_de_muertos',
          audioMode: AudioMode.nameOnly,
          drawInterval: Duration(seconds: 6),
          enabledWinPatterns: <WinPattern>{WinPattern.fullBoard},
        ),
      );

      final restored = GameController(
        deckLoader: const _InMemoryDeckLoader(),
        settingsStorage: seededStorage,
        randomSeed: 7,
      );
      addTearDown(restored.dispose);

      // Allow async initialization microtasks to complete.
      await Future<void>.delayed(Duration.zero);

      expect(restored.activeDeckTheme, equals(DeckThemeId.classic));
      expect(restored.settings.audioMode, equals(AudioMode.nameOnly));
      expect(restored.settings.drawInterval, equals(const Duration(seconds: 6)));
      expect(
        restored.settings.enabledWinPatterns,
        equals(const <WinPattern>{WinPattern.fullBoard}),
      );
    });

    test('grants permanent access to purchased deck across restarts', () async {
      final sharedStorage = InMemorySettingsStorage();
      final purchaseService = LocalPurchaseService(
        storage: sharedStorage,
        allowDebugSimulation: true,
      );
      addTearDown(purchaseService.dispose);

      final firstSession = GameController(
        deckLoader: const _InMemoryDeckLoader(),
        settingsStorage: sharedStorage,
        purchaseService: purchaseService,
        randomSeed: 10,
      );
      addTearDown(firstSession.dispose);
      await Future<void>.delayed(Duration.zero);

      expect(firstSession.isDeckOwned(DeckThemeId.diaDeMuertos), isFalse);

      final buy = await firstSession.purchaseDeck(DeckThemeId.diaDeMuertos);
      expect(buy.isSuccess, isTrue);
      expect(firstSession.isDeckOwned(DeckThemeId.diaDeMuertos), isTrue);
      expect(firstSession.activeDeckTheme, equals(DeckThemeId.diaDeMuertos));

      // Fresh launch with a new PurchaseService restores permanent ownership and active deck.
      final secondPurchaseService = LocalPurchaseService(
        storage: sharedStorage,
        allowDebugSimulation: true,
      );
      addTearDown(secondPurchaseService.dispose);

      final secondSession = GameController(
        deckLoader: const _InMemoryDeckLoader(),
        settingsStorage: sharedStorage,
        purchaseService: secondPurchaseService,
        randomSeed: 10,
      );
      addTearDown(secondSession.dispose);
      await Future<void>.delayed(Duration.zero);

      expect(secondSession.isDeckOwned(DeckThemeId.diaDeMuertos), isTrue);
      expect(secondSession.activeDeckTheme, equals(DeckThemeId.diaDeMuertos));
    });
  });
}
