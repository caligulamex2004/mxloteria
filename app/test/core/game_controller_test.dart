import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mxloteria/core/core.dart';
import 'package:mxloteria/models/models.dart';
import 'package:mxloteria/services/audio_service.dart';
import 'package:mxloteria/services/purchase_service.dart';
import 'package:mxloteria/services/settings_storage.dart';
import 'package:mxloteria/services/tv_cast_server.dart';
import 'package:mxloteria/services/wakelock_service.dart';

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

class _SpyWakelockService implements WakelockService {
  final List<bool> states = <bool>[];

  @override
  Future<void> setEnabled(bool enabled) async {
    states.add(enabled);
  }
}

class _SpyTvCastService implements TvCastService {
  final ValueNotifier<TvCastStatus> _status =
      ValueNotifier<TvCastStatus>(const TvCastStatus());

  final List<int> drawnCardIds = <int>[];
  final List<List<String>> sentCardAudioUrls = <List<String>>[];
  final List<String> resets = <String>[];
  final List<String> winners = <String>[];
  final List<bool> rapidFireUpdates = <bool>[];
  final List<int> lastHistoryLengths = <int>[];
  int audioStopCount = 0;
  int syncAllPlayersCount = 0;
  int _seqCounter = 0;
  PartyRoomDelegate? delegate;

  @override
  ValueListenable<TvCastStatus> get status => _status;

  @override
  void attachPartyDelegate(PartyRoomDelegate? delegate) {
    this.delegate = delegate;
  }

  void setTvAudioReady(bool ready) {
    _status.value = _status.value.copyWith(
      isRunning: true,
      connectedClients: ready ? 1 : 0,
      tvAudioReady: ready,
    );
  }

  @override
  Future<void> start({required Map<String, Object?> initialSnapshot}) async {
    _status.value = const TvCastStatus(
      isRunning: true,
      primaryUrl: 'http://192.168.1.99:8080',
      localhostUrl: 'http://localhost:8080',
    );
  }

  @override
  Future<void> stop() async {
    _status.value = const TvCastStatus(isRunning: false);
  }

  @override
  int? broadcastCardDrawn({
    required LoteriaCard card,
    required String deckName,
    String? deckKey,
    Map<String, Object?>? themeStyle,
    List<String> enabledPatterns = const <String>[],
    required int remainingCount,
    required List<LoteriaCard> history,
    bool rapidFire = false,
    List<String> audioUrls = const <String>[],
    List<String> guestAudioUrls = const <String>[],
  }) {
    drawnCardIds.add(card.id);
    lastHistoryLengths.add(history.length);
    if (audioUrls.isNotEmpty) {
      sentCardAudioUrls.add(audioUrls);
      return ++_seqCounter;
    }
    return null;
  }

  @override
  int? broadcastCallout({
    required String text,
    List<String> audioUrls = const <String>[],
    List<String> guestAudioUrls = const <String>[],
  }) {
    return audioUrls.isNotEmpty ? ++_seqCounter : null;
  }

  @override
  int? broadcastAudioClip({required List<String> audioUrls}) {
    return audioUrls.isNotEmpty ? ++_seqCounter : null;
  }

  @override
  void broadcastAudioStop() {
    audioStopCount++;
  }

  @override
  void broadcastReset({
    required String deckName,
    String? deckKey,
    Map<String, Object?>? themeStyle,
    List<String> enabledPatterns = const <String>[],
    bool rapidFire = false,
  }) {
    resets.add(deckName);
  }

  @override
  void broadcastWinPatterns({required List<String> enabledPatterns}) {}

  @override
  void broadcastRapidFire({required bool rapidFire}) {
    rapidFireUpdates.add(rapidFire);
  }

  @override
  void broadcastWinner({
    required String winnerLabel,
    String? winnerName,
    List<String> patternLabels = const <String>[],
    List<String> winningCardNames = const <String>[],
    List<LoteriaCard> winningCards = const <LoteriaCard>[],
    List<String> audioUrls = const <String>[],
    List<String> guestAudioUrls = const <String>[],
  }) {
    winners.add(winnerLabel);
  }

  @override
  void syncAllPlayers() {
    syncAllPlayersCount++;
  }

  @override
  void broadcastPlayersUpdated() {}

  @override
  Future<void> waitForAudioEnded(
    int seq, {
    Duration timeout = const Duration(seconds: 15),
  }) async {}

  @override
  Future<void> dispose() async {
    _status.dispose();
  }
}

void main() {
  group('GameController', () {
    late InMemorySettingsStorage storage;
    late _SpyAudioService audioSpy;
    late _SpyWakelockService wakelockSpy;
    late _SpyTvCastService tvCastSpy;
    late GameController controller;

    setUp(() {
      storage = InMemorySettingsStorage();
      audioSpy = _SpyAudioService();
      wakelockSpy = _SpyWakelockService();
      tvCastSpy = _SpyTvCastService();
      controller = GameController(
        deckLoader: const _InMemoryDeckLoader(),
        settingsStorage: storage,
        audioService: audioSpy,
        wakelockService: wakelockSpy,
        tvCastService: tvCastSpy,
        randomSeed: 42,
      );
    });

    tearDown(() {
      controller.dispose();
      tvCastSpy.dispose();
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

      // Unlock in debug mode and switch deck while mid-round -> starts fresh round & new Tabla.
      controller.drawNext();
      controller.toggleMark(controller.tabla.cells.first.id);
      expect(controller.drawnCount, equals(1));
      expect(controller.markedCardIds, hasLength(1));

      controller.setDebugUnlockAllDecks(true);
      expect(controller.isDeckUnlocked(DeckThemeId.diaDeMuertos), isTrue);

      await controller.loadDeck(DeckThemeId.diaDeMuertos);
      expect(controller.activeDeckTheme, equals(DeckThemeId.diaDeMuertos));
      expect(controller.drawnCount, equals(0));
      expect(controller.currentCard, isNull);
      expect(controller.markedCardIds, isEmpty);
      expect(controller.tabla.deckId, equals('dia_de_muertos'));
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
        wakelockService: const NoopWakelockService(),
        tvCastService: NoopTvCastService(),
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
        wakelockService: const NoopWakelockService(),
        tvCastService: NoopTvCastService(),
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
        wakelockService: const NoopWakelockService(),
        tvCastService: NoopTvCastService(),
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

    test('keeps screen awake across auto-play, full-screen spotlight, and TV cast',
        () async {
      expect(controller.isWakelockEnabled, isFalse);
      expect(wakelockSpy.states, isEmpty);

      // Full-screen spotlight enables wakelock.
      controller.setFullscreenSpotlightActive(true);
      expect(controller.isWakelockEnabled, isTrue);
      expect(wakelockSpy.states, equals([true]));

      // Starting TV cast while spotlight is open doesn't emit duplicate toggles.
      await controller.startTvCast();
      expect(controller.isTvCastRunning, isTrue);
      expect(wakelockSpy.states, equals([true]));

      // Closing spotlight keeps wakelock ON because TV cast is still live.
      controller.setFullscreenSpotlightActive(false);
      expect(controller.isWakelockEnabled, isTrue);
      expect(wakelockSpy.states, equals([true]));

      // Stopping TV cast releases wakelock.
      await controller.stopTvCast();
      expect(controller.isWakelockEnabled, isFalse);
      expect(wakelockSpy.states, equals([true, false]));
    });

    test('broadcasts card draws, reshuffles, and verified wins to TV cast', () {
      final first = controller.drawNext()!;
      expect(tvCastSpy.drawnCardIds, contains(first.id));

      final topRowIds = <int>[
        for (var col = 0; col < Tabla.gridSize; col++)
          controller.tabla.cardAt(0, col).id,
      ];
      for (final id in topRowIds) {
        controller.toggleMark(id);
      }
      while (!controller.drawnCardIds.containsAll(topRowIds)) {
        controller.drawNext();
      }
      expect(controller.claimLoteria().isWinner, isTrue);
      expect(tvCastSpy.winners, hasLength(1));

      final resetsBefore = tvCastSpy.resets.length;
      controller.reshuffleRound();
      expect(tvCastSpy.resets.length, equals(resetsBefore + 1));
    });

    test('routes audio exclusively to TV when TV sound is enabled (avoiding echo)',
        () async {
      await controller.startTvCast();
      tvCastSpy.setTvAudioReady(true);
      expect(controller.isUsingTvAudio, isTrue);

      final first = controller.drawNext()!;
      // Phone speaker stays silent while TV receives corre_y_se_va + card #1 audio.
      expect(audioSpy.openingDraws, isEmpty);
      expect(audioSpy.played, isEmpty);
      expect(tvCastSpy.sentCardAudioUrls, hasLength(1));
      expect(
        tvCastSpy.sentCardAudioUrls.first,
        equals(<String>[
          '/${GritonCallout.correYSeVa.assetPath}',
          '/${first.audioDichoPath}',
        ]),
      );

      // Disabling TV audio routing sends audio_stop to TV and restores phone speaker.
      controller.setRouteAudioToTv(false);
      expect(controller.isUsingTvAudio, isFalse);
      expect(tvCastSpy.audioStopCount, equals(1));

      final second = controller.drawNext()!;
      expect(audioSpy.played, equals([(second.id, AudioMode.dicho)]));
    });

    test(
        'Rapid Fire forces nameOnly audio, suppresses history & replay, paces without countdown, and restores prior settings',
        () async {
      // Save non-default settings before enabling Rapid Fire.
      controller.setAudioMode(AudioMode.mute);
      controller.setDrawInterval(const Duration(seconds: 6));
      expect(controller.effectiveAudioMode, equals(AudioMode.mute));

      controller.setRapidFire(true);
      expect(controller.isRapidFire, isTrue);
      // Effective mode is forced to nameOnly while saved settings stay intact.
      expect(controller.effectiveAudioMode, equals(AudioMode.nameOnly));
      expect(controller.settings.audioMode, equals(AudioMode.mute));
      expect(controller.settings.drawInterval, equals(const Duration(seconds: 6)));
      expect(tvCastSpy.rapidFireUpdates, equals([true]));

      // Draw card #1 manually: plays opening draw with nameOnly and broadcasts empty history.
      final first = controller.drawNext()!;
      expect(audioSpy.openingDraws, equals([(first.id, AudioMode.nameOnly)]));
      expect(tvCastSpy.lastHistoryLengths.last, equals(0));

      // Replay audio is disabled in Rapid Fire.
      await controller.replayCurrentCardAudio();
      expect(audioSpy.played, isEmpty);

      // Party Play guest state hides history and exposes rapidFire=true.
      final playerState = controller.handlePlayerJoin(
        playerId: 'guest-rf',
        name: 'Rosa',
      );
      expect(playerState['rapidFire'], isTrue);
      expect(playerState['history'], isEmpty);

      // Turning Rapid Fire back OFF restores previous settings & full history.
      controller.setRapidFire(false);
      expect(controller.isRapidFire, isFalse);
      expect(controller.effectiveAudioMode, equals(AudioMode.mute));
      expect(controller.settings.drawInterval, equals(const Duration(seconds: 6)));
      expect(tvCastSpy.rapidFireUpdates, equals([true, false]));
      expect(tvCastSpy.lastHistoryLengths.last, equals(1));
      final restoredState = controller.buildPlayerState('guest-rf')!;
      expect(restoredState['rapidFire'], isFalse);
      expect(restoredState['history'], hasLength(1));
    });

    test(
        'Appearance unlocks free Light/Dark themes, unlocks bonus heritage themes with any premium deck, and persists Match System slots without resetting round',
        () async {
      // Free themes unlocked; bonus heritage themes locked initially.
      expect(
        controller.isAppearanceUnlocked(AppAppearanceThemeId.papelYTinta),
        isTrue,
      );
      expect(
        controller.isAppearanceUnlocked(AppAppearanceThemeId.espressoInk),
        isTrue,
      );
      expect(
        controller.isAppearanceUnlocked(AppAppearanceThemeId.talaveraDaylight),
        isFalse,
      );
      expect(
        controller.isAppearanceUnlocked(AppAppearanceThemeId.jadeOaxaca),
        isFalse,
      );
      expect(
        controller.isAppearanceUnlocked(AppAppearanceThemeId.nocheDeFiesta),
        isFalse,
      );

      // Draw a card so we can verify switching Appearance never resets round.
      controller.drawNext();
      expect(controller.drawnCount, equals(1));

      // Selecting locked bonus theme is safely ignored.
      controller.setAppearanceTheme(AppAppearanceThemeId.jadeOaxaca);
      expect(
        controller.activeAppearanceTheme,
        equals(AppAppearanceThemeId.papelYTinta),
      );

      // Selecting free Espresso & Ink works immediately without resetting round.
      controller.setAppearanceTheme(AppAppearanceThemeId.espressoInk);
      expect(
        controller.activeAppearanceTheme,
        equals(AppAppearanceThemeId.espressoInk),
      );
      expect(controller.drawnCount, equals(1));

      // Owning any single premium deck automatically unlocks all 3 bonus themes.
      final purchasedStorage = InMemorySettingsStorage();
      final purchaseService = LocalPurchaseService(
        storage: purchasedStorage,
        allowDebugSimulation: true,
      );
      addTearDown(purchaseService.dispose);
      final unlockedController = GameController(
        deckLoader: const _InMemoryDeckLoader(),
        settingsStorage: purchasedStorage,
        purchaseService: purchaseService,
        audioService: NoopAudioService(),
        wakelockService: const NoopWakelockService(),
        tvCastService: NoopTvCastService(),
        randomSeed: 7,
      );
      addTearDown(unlockedController.dispose);
      await Future<void>.delayed(Duration.zero);

      final buy =
          await unlockedController.purchaseDeck(DeckThemeId.diaDeMuertos);
      expect(buy.isSuccess, isTrue);

      expect(unlockedController.hasAnyPremiumDeckOwned, isTrue);
      expect(
        unlockedController
            .isAppearanceUnlocked(AppAppearanceThemeId.talaveraDaylight),
        isTrue,
      );
      expect(
        unlockedController.isAppearanceUnlocked(AppAppearanceThemeId.jadeOaxaca),
        isTrue,
      );
      expect(
        unlockedController
            .isAppearanceUnlocked(AppAppearanceThemeId.nocheDeFiesta),
        isTrue,
      );

      // Match System mode updates Light and Dark slots independently and persists.
      unlockedController.setMatchSystemAppearance(true);
      unlockedController
          .setAppearanceTheme(AppAppearanceThemeId.talaveraDaylight);
      unlockedController.setAppearanceTheme(AppAppearanceThemeId.nocheDeFiesta);
      expect(unlockedController.matchSystemAppearance, isTrue);
      expect(
        unlockedController.lightAppearanceTheme,
        equals(AppAppearanceThemeId.talaveraDaylight),
      );
      expect(
        unlockedController.darkAppearanceTheme,
        equals(AppAppearanceThemeId.nocheDeFiesta),
      );

      // Persists across restart.
      final restartedPurchaseService = LocalPurchaseService(
        storage: purchasedStorage,
        allowDebugSimulation: true,
      );
      addTearDown(restartedPurchaseService.dispose);
      final restarted = GameController(
        deckLoader: const _InMemoryDeckLoader(),
        settingsStorage: purchasedStorage,
        purchaseService: restartedPurchaseService,
        audioService: NoopAudioService(),
        wakelockService: const NoopWakelockService(),
        tvCastService: NoopTvCastService(),
        randomSeed: 7,
      );
      addTearDown(restarted.dispose);
      await Future<void>.delayed(Duration.zero);
      expect(restarted.matchSystemAppearance, isTrue);
      expect(
        restarted.lightAppearanceTheme,
        equals(AppAppearanceThemeId.talaveraDaylight),
      );
      expect(
        restarted.darkAppearanceTheme,
        equals(AppAppearanceThemeId.nocheDeFiesta),
      );
    });
  });
}
