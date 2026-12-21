import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mxloteria/core/core.dart';
import 'package:mxloteria/models/models.dart';
import 'package:mxloteria/services/audio_service.dart';
import 'package:mxloteria/services/purchase_service.dart';
import 'package:mxloteria/services/settings_storage.dart';

class _InMemoryDeckLoader extends DeckLoader {
  const _InMemoryDeckLoader();

  @override
  Future<ThemeDeck> load(DeckThemeId theme) async {
    return PlaceholderDeckFactory.createForTheme(theme);
  }
}

class _SpyAudioService implements AudioService {
  final List<(GritonCallout callout, AudioMode mode)> callouts =
      <(GritonCallout, AudioMode)>[];
  final List<(int cardId, AudioMode mode)> openingDraws = <(int, AudioMode)>[];
  final List<(int cardId, AudioMode mode)> played = <(int, AudioMode)>[];
  final List<AudioMode> winCelebrations = <AudioMode>[];
  int stopCount = 0;

  /// Optional hooks allowing tests to control exact audio completion timing.
  Completer<void>? nextCalloutCompleter;
  Completer<void>? nextCardCompleter;

  @override
  Future<void> playCallout(
    GritonCallout callout, {
    required AudioMode mode,
  }) async {
    callouts.add((callout, mode));
    final completer = nextCalloutCompleter;
    nextCalloutCompleter = null;
    if (completer != null) {
      await completer.future;
    }
  }

  @override
  Future<void> playCard(LoteriaCard card, {required AudioMode mode}) async {
    played.add((card.id, mode));
    final completer = nextCardCompleter;
    nextCardCompleter = null;
    if (completer != null) {
      await completer.future;
    }
  }

  @override
  Future<void> playOpeningDraw(
    LoteriaCard firstCard, {
    required AudioMode mode,
  }) async {
    openingDraws.add((firstCard.id, mode));
  }

  @override
  Future<void> playWinCelebration({required AudioMode mode}) async {
    winCelebrations.add(mode);
  }

  @override
  Future<void> stop() async {
    stopCount++;
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  group('GameController', () {
    late InMemorySettingsStorage storage;
    late _SpyAudioService audioSpy;
    late GameController controller;

    setUp(() {
      storage = InMemorySettingsStorage();
      audioSpy = _SpyAudioService();
      controller = GameController(
        deckLoader: const _InMemoryDeckLoader(),
        settingsStorage: storage,
        audioService: audioSpy,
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
        audioService: NoopAudioService(),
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
        audioService: NoopAudioService(),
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
        audioService: NoopAudioService(),
        randomSeed: 10,
      );
      addTearDown(secondSession.dispose);
      await Future<void>.delayed(Duration.zero);

      expect(secondSession.isDeckOwned(DeckThemeId.diaDeMuertos), isTrue);
      expect(secondSession.activeDeckTheme, equals(DeckThemeId.diaDeMuertos));
    });

    test(
        'triggers opening callout on first draw, regular card on next, and win celebration on valid claim',
        () async {
      final first = controller.drawNext()!;
      expect(audioSpy.openingDraws, equals([(first.id, AudioMode.dicho)]));
      expect(audioSpy.played, isEmpty);

      final second = controller.drawNext()!;
      expect(audioSpy.played, equals([(second.id, AudioMode.dicho)]));

      controller.setAudioMode(AudioMode.nameOnly);
      await controller.replayCurrentCardAudio();
      expect(
        audioSpy.played,
        equals([
          (second.id, AudioMode.dicho),
          (second.id, AudioMode.nameOnly),
        ]),
      );

      // Invalid claim does not play win celebration.
      final topRowIds = <int>[
        for (var col = 0; col < Tabla.gridSize; col++)
          controller.tabla.cardAt(0, col).id,
      ];
      for (final id in topRowIds) {
        controller.toggleMark(id);
      }
      if (!controller.drawnCardIds.containsAll(topRowIds)) {
        expect(controller.claimLoteria().isWinner, isFalse);
        expect(audioSpy.winCelebrations, isEmpty);
      }

      // Draw until top row is valid -> valid claim triggers "¡Buenas! / ¡Lotería!".
      while (!controller.drawnCardIds.containsAll(topRowIds)) {
        controller.drawNext();
      }
      expect(controller.claimLoteria().isWinner, isTrue);
      expect(audioSpy.winCelebrations, equals([AudioMode.nameOnly]));

      final stopsBefore = audioSpy.stopCount;
      controller.setAudioMode(AudioMode.mute);
      expect(audioSpy.stopCount, equals(stopsBefore + 1));

      controller.reshuffleRound();
      expect(audioSpy.stopCount, equals(stopsBefore + 2));
    });

    test(
        'auto-play runs standalone opening callout before card #1 and waits for long audio before advancing',
        () async {
      final introCompleter = Completer<void>();
      final firstCardCompleter = Completer<void>();
      audioSpy.nextCalloutCompleter = introCompleter;
      audioSpy.nextCardCompleter = firstCardCompleter;

      controller.setDrawInterval(const Duration(milliseconds: 250));
      controller.startAutoPlay();
      await Future<void>.delayed(Duration.zero);

      // Opening callout plays standalone before card #1 flips.
      expect(controller.isAutoPlaying, isTrue);
      expect(controller.drawnCount, equals(0));
      expect(
        audioSpy.callouts,
        equals([(GritonCallout.correYSeVa, AudioMode.dicho)]),
      );
      expect(audioSpy.played, isEmpty);

      // Even after waiting longer than drawInterval, card #1 waits for intro to finish.
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(controller.drawnCount, equals(0));

      // Finish "¡Corre y se va corriendo!" -> card #1 draws and starts speaking.
      introCompleter.complete();
      await Future<void>.delayed(Duration.zero);
      expect(controller.drawnCount, equals(1));
      final firstId = controller.currentCard!.id;
      expect(audioSpy.played, equals([(firstId, AudioMode.dicho)]));

      // While card #1's long dicho is still playing, card #2 must NOT cut it off.
      await Future<void>.delayed(const Duration(milliseconds: 350));
      expect(controller.drawnCount, equals(1));
      expect(audioSpy.played, hasLength(1));

      // Finish card #1's audio -> reaction countdown runs, then card #2 draws.
      firstCardCompleter.complete();
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      expect(controller.drawnCount, greaterThanOrEqualTo(2));
      expect(audioSpy.played.length, greaterThanOrEqualTo(2));
      expect(audioSpy.played[1].$1, isNot(equals(firstId)));

      controller.pauseAutoPlay();
    });

    test('pausing during standalone opening callout stops audio and does not draw card #1',
        () async {
      final introCompleter = Completer<void>();
      audioSpy.nextCalloutCompleter = introCompleter;

      controller.startAutoPlay();
      await Future<void>.delayed(Duration.zero);
      expect(controller.drawnCount, equals(0));
      expect(audioSpy.callouts, hasLength(1));

      final stopsBefore = audioSpy.stopCount;
      controller.pauseAutoPlay();
      expect(controller.isAutoPlaying, isFalse);
      expect(audioSpy.stopCount, equals(stopsBefore + 1));

      // Even once the interrupted future resolves, card #1 is NOT drawn.
      introCompleter.complete();
      await Future<void>.delayed(Duration.zero);
      expect(controller.drawnCount, equals(0));
      expect(audioSpy.played, isEmpty);
    });
  });
}
