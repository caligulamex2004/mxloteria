import 'dart:async';
import 'dart:math';
import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/audio_service.dart';
import '../services/purchase_service.dart';
import '../services/revenuecat_purchase_service.dart';
import '../services/settings_storage.dart';
import '../services/tv_cast_server.dart';
import '../services/wakelock_service.dart';
import 'deck_loader.dart';
import 'deck_shuffler.dart';
import 'placeholder_deck.dart';
import 'tabla_generator.dart';
import 'win_pattern_validator.dart';

/// Shared round controller syncing the **Gritón** (caller), **Tabla** (player
/// board), auto-draw timer, persisted **Settings**, and IAP deck entitlements.
class GameController extends ChangeNotifier implements PartyRoomDelegate {
  GameController({
    this.deckLoader = const DeckLoader(),
    SettingsStorage? settingsStorage,
    PurchaseService? purchaseService,
    AudioService? audioService,
    WakelockService? wakelockService,
    TvCastService? tvCastService,
    GameSettings initialSettings = const GameSettings(
      activeDeckId: 'classic',
      audioMode: AudioMode.dicho,
      drawInterval: Duration(seconds: 4),
      enabledWinPatterns: <WinPattern>{
        WinPattern.anyLine,
        WinPattern.fourCorners,
      },
    ),
    this.randomSeed,
  })  : _settingsStorage =
            settingsStorage ?? const SharedPreferencesSettingsStorage(),
        _ownsPurchaseService = purchaseService == null,
        _ownsAudioService = audioService == null,
        _audioService = audioService ?? JustAudioService(),
        _wakelockService = wakelockService ?? const PlatformWakelockService(),
        _ownsTvCastService = tvCastService == null,
        _tvCastService = tvCastService ?? LocalTvCastServer(),
        _settings = initialSettings {
    _purchaseService = purchaseService ??
        createDefaultPurchaseService(storage: _settingsStorage);
    _activeDeckTheme = _deckThemeFromId(initialSettings.activeDeckId);
    if (!isDeckUnlocked(_activeDeckTheme)) {
      _activeDeckTheme = DeckThemeId.classic;
      _settings = _settings.copyWith(activeDeckId: DeckThemeId.classic.id);
    }
    _deck = PlaceholderDeckFactory.createForTheme(_activeDeckTheme);
    _shuffler = DeckShuffler(_deck, random: _nextRandom());
    _tabla = _generateTabla(_deck);
    _tvCastService.attachPartyDelegate(this);
    _tvCastService.status.addListener(_handleTvCastStatusChanged);
    unawaited(_initializeAsync());
  }

  static const WinPatternValidator _validator = WinPatternValidator();
  static const Duration _progressTickInterval = Duration(milliseconds: 100);

  /// Median duration of `es_mx_names/` clips (~2.4s). Used to derive a
  /// speed-scaled post-speech breathing pause so:
  /// - `nameOnly` @ 4s stays ~4.0s total (2.4s audio + 1.6s reaction window),
  /// - `dicho` clips (3.9s–10.6s) NEVER get cut off mid-verse, and
  /// - all 4 speed presets (3s / 4s / 6s / 8s) still feel distinctly paced.
  static const Duration _baselineNameAudioDuration =
      Duration(milliseconds: 2400);
  static const Duration _minPostAudioPause = Duration(milliseconds: 1000);

  /// Crisp micro-beat between consecutive card names in Rapid Fire mode so
  /// adjacent audio clips never collide while keeping zero countdown timer.
  static const Duration _rapidFireInterCardGap = Duration(milliseconds: 250);

  /// Safety fallback cadence if audio playback fails or returns immediately
  /// in Rapid Fire mode on a real device so the deck isn't exhausted at once.
  static const Duration _rapidFireAudioFallbackGap =
      Duration(milliseconds: 1500);
  static const Duration _rapidFireMinRealAudioElapsed =
      Duration(milliseconds: 150);

  final DeckLoader deckLoader;
  final SettingsStorage _settingsStorage;
  late final PurchaseService _purchaseService;
  final bool _ownsPurchaseService;
  final AudioService _audioService;
  final bool _ownsAudioService;
  final WakelockService _wakelockService;
  final TvCastService _tvCastService;
  final bool _ownsTvCastService;
  final int? randomSeed;

  DeckThemeId _activeDeckTheme = DeckThemeId.classic;
  late ThemeDeck _deck;
  late DeckShuffler _shuffler;
  late Tabla _tabla;
  GameSettings _settings;

  final Set<int> _markedCardIds = <int>{};
  final Map<String, _PartyPlayerSession> _partyPlayers =
      <String, _PartyPlayerSession>{};
  Map<String, StoreProductInfo> _storeProducts =
      const <String, StoreProductInfo>{};
  bool _isAutoPlaying = false;
  bool _isFullscreenSpotlightActive = false;
  bool _wakelockEnabled = false;
  bool _routeAudioToTv = true;
  bool _hostIsPlaying = true;
  /// Compile-time opt-in (`--dart-define=DEV_PREVIEW_UNLOCK=true`) allowing
  /// developer preview unlocks in `--release` builds during local QA.
  /// Always `false` in standard release builds.
  static const bool _devPreviewFlag =
      bool.fromEnvironment('DEV_PREVIEW_UNLOCK');

  /// Whether developer preview unlock controls are enabled in this build.
  static bool get isDevPreviewEnabled => kDebugMode || _devPreviewFlag;

  bool _isPurchaseBusy = false;
  bool _debugUnlockAllDecks = _devPreviewFlag;
  bool _onboardingLoaded = false;
  bool _hasSeenOnboarding = true;
  bool _isDisposed = false;
  int _loadEpoch = 0;
  int _autoPlayEpoch = 0;
  int _rngCounter = 0;

  Timer? _countdownTimer;
  Completer<void>? _countdownCompleter;
  Future<void>? _activeAudioFuture;
  StreamSubscription<Set<String>>? _entitlementsSub;

  /// Smoothly updated countdown progress (0.0 -> 1.0) while auto-draw runs.
  /// Exposed as a [ValueNotifier] so countdown bars animate without rebuilding
  /// the entire widget tree every tick.
  final ValueNotifier<double> autoDrawProgress = ValueNotifier<double>(0.0);

  /// Emits when a Party Play guest validates a winning **¡Lotería!** claim so
  /// the host UI can present a Keep Playing / New Round celebration dialog.
  final ValueNotifier<PartyWinnerEvent?> activePartyWinner =
      ValueNotifier<PartyWinnerEvent?>(null);

  DeckThemeId get activeDeckTheme => _activeDeckTheme;
  ThemeDeck get deck => _deck;
  DeckThemeStyle get deckStyle => DeckThemeStyle.fromDeckId(_activeDeckTheme.id);
  GameSettings get settings => _settings;
  bool get isRapidFire => _settings.rapidFire;

  /// Whether the app automatically matches the device's Light/Dark setting.
  bool get matchSystemAppearance => _settings.matchSystemAppearance;

  /// Active manual Appearance theme (used when [matchSystemAppearance] is off).
  AppAppearanceThemeId get activeAppearanceTheme =>
      _safeAppearance(_settings.appearanceThemeId);

  /// Preferred light Appearance theme (used when [matchSystemAppearance] is on).
  AppAppearanceThemeId get lightAppearanceTheme {
    final parsed = AppAppearanceThemeId.fromId(
      _settings.lightAppearanceThemeId,
      fallback: AppAppearanceThemeId.papelYTinta,
    );
    if (!parsed.isLight || !isAppearanceUnlocked(parsed)) {
      return AppAppearanceThemeId.papelYTinta;
    }
    return parsed;
  }

  /// Preferred dark Appearance theme (used when [matchSystemAppearance] is on).
  AppAppearanceThemeId get darkAppearanceTheme {
    final parsed = AppAppearanceThemeId.fromId(
      _settings.darkAppearanceThemeId,
      fallback: AppAppearanceThemeId.espressoInk,
    );
    if (!parsed.isDark || !isAppearanceUnlocked(parsed)) {
      return AppAppearanceThemeId.espressoInk;
    }
    return parsed;
  }

  /// Returns `true` when the user permanently owns at least one premium card
  /// deck (or the All-Decks bundle), unlocking all bonus heritage App Themes.
  bool get hasAnyPremiumDeckOwned => DeckCatalog.entries
      .where((DeckCatalogEntry e) => !e.isFree)
      .any((DeckCatalogEntry e) => isDeckOwned(e.themeId));

  /// Whether an app-wide [AppAppearanceThemeId] is unlocked for selection.
  ///
  /// Free themes ([AppAppearanceThemeId.papelYTinta] and
  /// [AppAppearanceThemeId.espressoInk]) are always unlocked. Bonus Mexican
  /// heritage themes unlock automatically when owning any premium card deck
  /// (or when Developer Preview Unlock is active locally).
  bool isAppearanceUnlocked(AppAppearanceThemeId theme) {
    if (theme.isFree) {
      return true;
    }
    if (hasAnyPremiumDeckOwned) {
      return true;
    }
    return isDevPreviewEnabled && _debugUnlockAllDecks;
  }

  AppAppearanceThemeId _safeAppearance(String? id) {
    final parsed = AppAppearanceThemeId.fromId(
      id,
      fallback: AppAppearanceThemeId.papelYTinta,
    );
    return isAppearanceUnlocked(parsed)
        ? parsed
        : (parsed.isDark
            ? AppAppearanceThemeId.espressoInk
            : AppAppearanceThemeId.papelYTinta);
  }

  /// Effective spoken audio mode for the active round. Rapid Fire forces
  /// [AudioMode.nameOnly] without overwriting the user's saved [AudioMode].
  AudioMode get effectiveAudioMode =>
      _settings.rapidFire ? AudioMode.nameOnly : _settings.audioMode;
  Tabla get tabla => _tabla;

  LoteriaCard? get currentCard => _shuffler.currentCard;
  List<LoteriaCard> get drawnCards => _shuffler.drawnCards;
  Set<int> get drawnCardIds => _shuffler.drawnCardIds;
  int get drawnCount => _shuffler.drawnCount;
  int get remainingCount => _shuffler.remainingCount;
  int get totalCards => _shuffler.totalCards;
  bool get hasNextCard => _shuffler.hasNext;
  bool get isDeckExhausted => _shuffler.isExhausted;
  bool get isRoundInProgress => _shuffler.drawnCount > 0;
  bool get isAutoPlaying => _isAutoPlaying;
  bool get isFullscreenSpotlightActive => _isFullscreenSpotlightActive;
  bool get isWakelockEnabled => _wakelockEnabled;
  ValueListenable<TvCastStatus> get tvCastStatus => _tvCastService.status;
  bool get isTvCastRunning => _tvCastService.status.value.isRunning;
  bool get routeAudioToTv => _routeAudioToTv;
  bool get hostIsPlaying => _hostIsPlaying;
  @override
  bool get isHostPlaying => _hostIsPlaying;
  bool get isUsingTvAudio =>
      _routeAudioToTv &&
      isTvCastRunning &&
      _tvCastService.status.value.tvAudioReady;
  bool get isPurchaseBusy => _isPurchaseBusy;
  bool get isStoreAvailable => _purchaseService.isStoreAvailable;
  bool get debugUnlockAllDecks => _debugUnlockAllDecks;
  bool get hasSeenOnboarding => _hasSeenOnboarding;
  bool get shouldShowOnboarding => _onboardingLoaded && !_hasSeenOnboarding;

  Set<int> get markedCardIds => Set<int>.unmodifiable(_markedCardIds);

  /// Live win evaluation against Gritón's actually called cards.
  WinValidationResult get tablaValidation => _validator.validate(
        tabla: _tabla,
        markedCardIds: _markedCardIds,
        calledCardIds: _shuffler.drawnCardIds,
        patterns: _settings.enabledWinPatterns,
      );

  /// Returns `true` if [theme] is free or permanently owned via verified
  /// Non-Consumable purchase (independent of debug preview overrides).
  bool isDeckOwned(DeckThemeId theme) {
    final entry = DeckCatalog.entryFor(theme);
    if (entry.isFree) {
      return true;
    }
    final entitlementId = entry.entitlementId;
    return entitlementId != null &&
        _purchaseService.hasEntitlement(entitlementId);
  }

  /// Whether [theme] can currently be selected and played by the user.
  bool isDeckUnlocked(DeckThemeId theme) {
    if (isDeckOwned(theme)) {
      return true;
    }
    return isDevPreviewEnabled && _debugUnlockAllDecks;
  }

  /// Localized store product metadata for [theme] if available.
  StoreProductInfo? storeProductFor(DeckThemeId theme) {
    final productId = DeckCatalog.entryFor(theme).productId;
    if (productId == null) {
      return null;
    }
    return _storeProducts[productId];
  }

  /// Localized store product metadata for the All-Decks Bundle if available.
  StoreProductInfo? get allDecksBundleProduct =>
      _storeProducts[DeckCatalog.allDecksBundleProductId];

  /// Fallback image path used only in debug preview when testing upcoming
  /// themes before their artwork is generated.
  String? fallbackImagePathForCard(int cardId) {
    if (kDebugMode &&
        _activeDeckTheme != DeckThemeId.classic &&
        cardId == 1) {
      return 'assets/decks/classic/01.webp';
    }
    return null;
  }

  Future<void> _initializeAsync() async {
    await _purchaseService.initialize();
    if (_isDisposed) {
      return;
    }

    _entitlementsSub =
        _purchaseService.entitlementsStream.listen(_handleEntitlementsChanged);

    final persisted = await _settingsStorage.loadSettings();
    final seenOnboarding = await _settingsStorage.loadHasSeenOnboarding();
    if (_isDisposed) {
      return;
    }
    _hasSeenOnboarding = seenOnboarding;
    _onboardingLoaded = true;
    if (persisted != null) {
      final restoredTheme = _deckThemeFromId(persisted.activeDeckId);
      final safeTheme =
          isDeckUnlocked(restoredTheme) ? restoredTheme : DeckThemeId.classic;
      final safePatterns = persisted.enabledWinPatterns.isEmpty
          ? _settings.enabledWinPatterns
          : persisted.enabledWinPatterns;
      final safeAppearance = _safeAppearance(persisted.appearanceThemeId);
      final parsedLight = AppAppearanceThemeId.fromId(
        persisted.lightAppearanceThemeId,
        fallback: AppAppearanceThemeId.papelYTinta,
      );
      final safeLight = parsedLight.isLight && isAppearanceUnlocked(parsedLight)
          ? parsedLight
          : AppAppearanceThemeId.papelYTinta;
      final parsedDark = AppAppearanceThemeId.fromId(
        persisted.darkAppearanceThemeId,
        fallback: AppAppearanceThemeId.espressoInk,
      );
      final safeDark = parsedDark.isDark && isAppearanceUnlocked(parsedDark)
          ? parsedDark
          : AppAppearanceThemeId.espressoInk;
      _activeDeckTheme = safeTheme;
      _settings = persisted.copyWith(
        activeDeckId: safeTheme.id,
        enabledWinPatterns: safePatterns,
        appearanceThemeId: safeAppearance.id,
        lightAppearanceThemeId: safeLight.id,
        darkAppearanceThemeId: safeDark.id,
      );
    }

    // Load local deck manifest immediately so cold start never blocks on
    // App Store / Google Play network latency, and skip if the user already
    // switched decks while async initialization was in flight.
    if (_loadEpoch == 0) {
      await loadDeck(_activeDeckTheme, persistSelection: false);
    }
    if (_isDisposed) {
      return;
    }

    await refreshStoreProducts();
  }

  /// Marks the interactive first-launch onboarding tour as completed and
  /// persists the flag so returning users jump straight into gameplay.
  Future<void> markOnboardingCompleted() async {
    if (_hasSeenOnboarding) {
      return;
    }
    _hasSeenOnboarding = true;
    notifyListeners();
    await _settingsStorage.saveHasSeenOnboarding(true);
  }

  /// Refreshes localized store prices (e.g., after reconnecting to the network).
  Future<void> refreshStoreProducts() async {
    final productIds = DeckCatalog.purchasableProductIds;
    if (productIds.isEmpty || !_purchaseService.isStoreAvailable) {
      return;
    }
    final fetched = await _purchaseService.fetchProducts(productIds);
    if (_isDisposed) {
      return;
    }
    _storeProducts = fetched;
    notifyListeners();
  }

  void _handleEntitlementsChanged(Set<String> _) {
    if (_isDisposed) {
      return;
    }
    // If a bonus Appearance theme is no longer unlocked after a refund/revoke,
    // fall back cleanly to the matching free light/dark theme.
    final safeAppearance = _safeAppearance(_settings.appearanceThemeId);
    final safeLight = isAppearanceUnlocked(lightAppearanceTheme)
        ? lightAppearanceTheme
        : AppAppearanceThemeId.papelYTinta;
    final safeDark = isAppearanceUnlocked(darkAppearanceTheme)
        ? darkAppearanceTheme
        : AppAppearanceThemeId.espressoInk;
    if (safeAppearance.id != _settings.appearanceThemeId ||
        safeLight.id != _settings.lightAppearanceThemeId ||
        safeDark.id != _settings.darkAppearanceThemeId) {
      _settings = _settings.copyWith(
        appearanceThemeId: safeAppearance.id,
        lightAppearanceThemeId: safeLight.id,
        darkAppearanceThemeId: safeDark.id,
      );
      _persistSettings();
    }
    // If an entitlement was revoked/refunded while active, fall back safely
    // to the free Clásica deck.
    if (!isDeckUnlocked(_activeDeckTheme)) {
      unawaited(loadDeck(DeckThemeId.classic));
      return;
    }
    notifyListeners();
  }

  /// Loads a read-only [ThemeDeck] snapshot for the Deck Preview modal without
  /// activating a locked deck for gameplay.
  Future<ThemeDeck> loadDeckPreview(DeckThemeId theme) {
    return deckLoader.load(theme);
  }

  /// Loads [theme]'s manifest (or fallback deck).
  ///
  /// Switching to a different deck always starts a fresh shuffled round and
  /// deals a new 4×4 Tabla so decks with distinct card rosters stay cleanly
  /// aligned. Reloading the already-active deck (e.g. startup manifest load)
  /// preserves the active round seamlessly.
  Future<void> loadDeck(
    DeckThemeId theme, {
    bool persistSelection = true,
  }) async {
    if (!isDeckUnlocked(theme)) {
      return;
    }

    final isSwitchingDeck = theme != _activeDeckTheme;
    final requestEpoch = ++_loadEpoch;
    if (isSwitchingDeck) {
      pauseAutoPlay();
      unawaited(_audioService.stop());
      _tvCastService.broadcastAudioStop();
    }

    _activeDeckTheme = theme;
    _settings = _settings.copyWith(activeDeckId: theme.id);
    if (persistSelection) {
      _persistSettings();
    }

    final loaded = await deckLoader.load(theme);
    if (_isDisposed || requestEpoch != _loadEpoch) {
      return;
    }

    _deck = loaded;

    if (isSwitchingDeck) {
      _markedCardIds.clear();
      _shuffler = DeckShuffler(_deck, random: _nextRandom());
      _tabla = _generateTabla(_deck);
      activePartyWinner.value = null;
      _resetPartyPlayersForNewDeck();
    } else {
      final drawnIdsBefore = _shuffler.drawnCards.map((c) => c.id).toList();
      final remainingIdsBefore =
          _shuffler.remainingCards.map((c) => c.id).toList();
      final tablaIdsBefore = _tabla.cells.map((c) => c.id).toList();

      // Preserve exact draw order when replacing the initial placeholder deck.
      final remappedOrder = <LoteriaCard>[
        ...drawnIdsBefore.map(_deck.cardById).whereType<LoteriaCard>(),
        ...remainingIdsBefore.map(_deck.cardById).whereType<LoteriaCard>(),
      ];
      if (remappedOrder.length == _deck.cards.length) {
        _shuffler = _rebuildShufflerPreservingProgress(
          remappedOrder,
          drawnCount: drawnIdsBefore.length,
        );
      } else {
        _shuffler = DeckShuffler(_deck, random: _nextRandom());
      }

      final remappedTablaCells =
          tablaIdsBefore.map(_deck.cardById).whereType<LoteriaCard>().toList();
      if (remappedTablaCells.length == Tabla.cellCount) {
        _tabla = Tabla(
          id: _tabla.id,
          deckId: _deck.deckId,
          cells: remappedTablaCells,
        );
      } else {
        _tabla = _generateTabla(_deck);
      }
      _remapPartyPlayersToDeck();
    }

    _broadcastCurrentDeckState();
    _tvCastService.syncAllPlayers();
    notifyListeners();
  }

  /// Initiates a Non-Consumable purchase for [theme] and activates it on
  /// success.
  Future<PurchaseResult> purchaseDeck(DeckThemeId theme) async {
    final entry = DeckCatalog.entryFor(theme);
    final productId = entry.productId;
    if (entry.isFree || productId == null) {
      return const PurchaseResult(
        status: PurchaseStatus.unavailable,
        message: 'This deck is already free.',
      );
    }
    if (_isPurchaseBusy) {
      return const PurchaseResult(
        status: PurchaseStatus.pending,
        message: 'A purchase is already in progress.',
      );
    }

    _isPurchaseBusy = true;
    notifyListeners();
    try {
      final result = await _purchaseService.purchaseProduct(productId);
      if (!_isDisposed && result.isSuccess && isDeckUnlocked(theme)) {
        await loadDeck(theme);
      }
      return result;
    } finally {
      if (!_isDisposed) {
        _isPurchaseBusy = false;
        notifyListeners();
      }
    }
  }

  /// Initiates a Non-Consumable purchase for the All-Decks Bundle.
  Future<PurchaseResult> purchaseAllDecksBundle() async {
    if (_isPurchaseBusy) {
      return const PurchaseResult(
        status: PurchaseStatus.pending,
        message: 'A purchase is already in progress.',
      );
    }

    _isPurchaseBusy = true;
    notifyListeners();
    try {
      return await _purchaseService.purchaseProduct(
        DeckCatalog.allDecksBundleProductId,
      );
    } finally {
      if (!_isDisposed) {
        _isPurchaseBusy = false;
        notifyListeners();
      }
    }
  }

  /// Restores permanent purchases tied to the user's App Store / Google Play
  /// account.
  Future<RestoreResult> restorePurchases() async {
    if (_isPurchaseBusy) {
      return const RestoreResult(
        status: RestoreStatus.failed,
        message: 'Another store request is already in progress.',
      );
    }

    _isPurchaseBusy = true;
    notifyListeners();
    try {
      return await _purchaseService.restorePurchases();
    } finally {
      if (!_isDisposed) {
        _isPurchaseBusy = false;
        notifyListeners();
      }
    }
  }

  /// Draws the next card from the shuffled deck, speaks its configured audio
  /// track (prefixed with "¡Corre y se va corriendo!" on a manual first draw),
  /// and resets any active auto-draw countdown.
  LoteriaCard? drawNext() {
    final isFirstDraw = _shuffler.drawnCount == 0;
    final drawn = _shuffler.drawNext();
    _cancelCountdown();
    if (drawn == null) {
      if (_isAutoPlaying) {
        pauseAutoPlay();
      }
      return null;
    }

    if (_isAutoPlaying) {
      final epoch = ++_autoPlayEpoch;
      final tvAudioSeq = _broadcastCardDrawn(
        drawn,
        includeOpeningCallout: isFirstDraw,
      );
      if (_shuffler.isExhausted) {
        if (tvAudioSeq == null) {
          unawaited(
            _trackAudio(
              _audioService.playCard(drawn, mode: effectiveAudioMode),
            ),
          );
        }
        pauseAutoPlay();
      } else {
        notifyListeners();
        unawaited(
          _continueAutoPlayAfterDraw(
            drawn,
            epoch,
            playOpeningSequence: isFirstDraw,
            tvAudioSeq: tvAudioSeq,
          ),
        );
      }
      return drawn;
    }

    final tvAudioSeq = _broadcastCardDrawn(
      drawn,
      includeOpeningCallout: isFirstDraw,
    );
    if (tvAudioSeq == null) {
      unawaited(
        _trackAudio(
          isFirstDraw
              ? _audioService.playOpeningDraw(drawn, mode: effectiveAudioMode)
              : _audioService.playCard(drawn, mode: effectiveAudioMode),
        ),
      );
    } else {
      unawaited(_trackAudio(_tvCastService.waitForAudioEnded(tvAudioSeq)));
    }
    notifyListeners();
    return drawn;
  }

  /// Replays the current card's audio clip using the active [AudioMode].
  ///
  /// Disabled while Rapid Fire mode is active so the pace stays relentless.
  /// When normal auto-play is active, resets the current card's countdown so
  /// the replay is never interrupted mid-sentence.
  Future<void> replayCurrentCardAudio() async {
    if (_settings.rapidFire) {
      return;
    }
    final card = _shuffler.currentCard;
    if (card == null) {
      return;
    }
    if (_isAutoPlaying) {
      final epoch = ++_autoPlayEpoch;
      _cancelCountdown();
      final tvSeq = _broadcastCardAudioReplay(card);
      await _continueAutoPlayAfterDraw(
        card,
        epoch,
        playOpeningSequence: false,
        tvAudioSeq: tvSeq,
      );
      return;
    }
    final tvSeq = _broadcastCardAudioReplay(card);
    if (tvSeq != null) {
      await _trackAudio(_tvCastService.waitForAudioEnded(tvSeq));
    } else {
      await _trackAudio(
        _audioService.playCard(card, mode: effectiveAudioMode),
      );
    }
  }

  /// Starts or pauses the Gritón auto-draw timer.
  void toggleAutoPlay() {
    if (_isAutoPlaying) {
      pauseAutoPlay();
    } else {
      startAutoPlay();
    }
  }

  /// Starts audio-aware auto-calling paced by [settings.drawInterval].
  ///
  /// On a fresh round (`drawnCount == 0`), plays `"¡Corre y se va corriendo!"`
  /// as a standalone opening cry first, then flips card #1 and waits for each
  /// card's audio clip to finish before starting the reaction countdown so
  /// longer dichos are never cut off mid-verse.
  void startAutoPlay() {
    if (_isAutoPlaying || _shuffler.isExhausted) {
      return;
    }
    _isAutoPlaying = true;
    final epoch = ++_autoPlayEpoch;
    _cancelCountdown();
    _syncWakelock();
    notifyListeners();
    unawaited(_runAutoPlayLoop(epoch));
  }

  /// Pauses auto-calling while keeping the current round state intact.
  void pauseAutoPlay() {
    if (!_isAutoPlaying && _countdownTimer == null) {
      return;
    }
    final pausedDuringOpeningIntro = _shuffler.drawnCount == 0;
    _isAutoPlaying = false;
    _autoPlayEpoch++;
    _cancelCountdown();
    if (pausedDuringOpeningIntro) {
      unawaited(_audioService.stop());
      _tvCastService.broadcastAudioStop();
    }
    _syncWakelock();
    notifyListeners();
  }

  /// Chooses whether Gritón audio should automatically play through connected
  /// TV browsers (muting the phone speaker to avoid echo) or remain on the
  /// phone speaker.
  void setRouteAudioToTv(bool enabled) {
    if (_routeAudioToTv == enabled) {
      return;
    }
    _routeAudioToTv = enabled;
    if (enabled && isUsingTvAudio) {
      unawaited(_audioService.stop());
    } else if (!enabled) {
      _tvCastService.broadcastAudioStop();
    }
    notifyListeners();
  }

  /// Controls whether the host device is counted (+1) in the live Party Play
  /// player tally on the Big Screen and host sheet.
  void setHostIsPlaying(bool playing) {
    if (_hostIsPlaying == playing) {
      return;
    }
    _hostIsPlaying = playing;
    _tvCastService.broadcastPlayersUpdated();
    notifyListeners();
  }

  /// Tracks whether Full-Screen Gritón spotlight mode is currently open so the
  /// device screen stays awake while calling cards across a room.
  void setFullscreenSpotlightActive(bool active) {
    if (_isFullscreenSpotlightActive == active) {
      return;
    }
    _isFullscreenSpotlightActive = active;
    _syncWakelock();
  }

  /// Starts or stops the local Wi-Fi TV Cast receiver server.
  Future<void> toggleTvCast() {
    return isTvCastRunning ? stopTvCast() : startTvCast();
  }

  /// Starts the local Wi-Fi TV Cast receiver server and syncs the current
  /// round snapshot to connecting TV/laptop browsers.
  Future<void> startTvCast() async {
    await _tvCastService.start(initialSnapshot: _buildTvSnapshot());
    _syncWakelock();
  }

  /// Stops the local Wi-Fi TV Cast receiver server and releases wakelock if
  /// no other hands-free mode is active.
  Future<void> stopTvCast() async {
    activePartyWinner.value = null;
    await _tvCastService.stop();
    _partyPlayers.clear();
    _syncWakelock();
  }

  /// Dismisses the active Party Play winner alert on the host device.
  void dismissPartyWinner() {
    if (activePartyWinner.value != null) {
      activePartyWinner.value = null;
    }
  }

  /// Reshuffles the entire 54-card deck for a fresh round, optionally dealing
  /// a brand-new 4×4 tabla as well.
  void reshuffleRound({bool newTabla = false}) {
    pauseAutoPlay();
    unawaited(_audioService.stop());
    _shuffler.reshuffle(random: _nextRandom());
    _markedCardIds.clear();
    activePartyWinner.value = null;
    if (newTabla) {
      _tabla = _generateTabla(_deck);
    }
    for (final session in _partyPlayers.values) {
      session.markedCardIds.clear();
      if (newTabla) {
        session.tabla = _dealUniquePartyTabla(excludePlayerId: session.playerId);
      }
    }
    _tvCastService.broadcastReset(
      deckName: _deck.name,
      deckKey: _activeDeckTheme.id,
      themeStyle: _serializeDeckStyle(),
      enabledPatterns: _enabledPatternLabels(),
      rapidFire: _settings.rapidFire,
    );
    _tvCastService.syncAllPlayers();
    notifyListeners();
  }

  /// Places or removes a frijolito on [cardId] on the current Tabla.
  void toggleMark(int cardId) {
    if (!_tabla.containsCard(cardId)) {
      return;
    }
    if (!_markedCardIds.add(cardId)) {
      _markedCardIds.remove(cardId);
    }
    notifyListeners();
  }

  /// Clears all placed frijolitos on the current Tabla.
  void clearMarks() {
    if (_markedCardIds.isEmpty) {
      return;
    }
    _markedCardIds.clear();
    notifyListeners();
  }

  /// Deals a fresh 4×4 Tabla and clears placed frijolitos without interrupting
  /// Gritón's current draw pile.
  void shuffleTabla() {
    _markedCardIds.clear();
    _tabla = _generateTabla(_deck);
    notifyListeners();
  }

  /// Formally evaluates a player's **"¡Lotería!"** claim against Gritón's
  /// called cards. Pauses auto-play and plays the "¡Buenas! / ¡Lotería!"
  /// celebration callout when the claim is valid.
  WinValidationResult claimLoteria() {
    final result = tablaValidation;
    if (result.isWinner) {
      if (_isAutoPlaying) {
        pauseAutoPlay();
      }
      final patternLabelsList = result.matches
          .map((WinMatch m) => m.pattern.label)
          .toSet()
          .toList(growable: false);
      final patternLabels = patternLabelsList.join(' • ');
      final primaryCardIds = result.primaryMatch?.cardIds ?? const <int>[];
      final winningCards = primaryCardIds
          .map(_deck.cardById)
          .whereType<LoteriaCard>()
          .toList(growable: false);
      final winningCardNames =
          winningCards.map((LoteriaCard c) => c.name).toList(growable: false);
      final winAudioUrls = isUsingTvAudio && effectiveAudioMode != AudioMode.mute
          ? <String>[
              '/${GritonCallout.buenas.assetPath}',
              '/${GritonCallout.loteria.assetPath}',
            ]
          : const <String>[];
      _tvCastService.broadcastWinner(
        winnerLabel: patternLabels.isEmpty
            ? '¡Lotería!'
            : 'Verified: $patternLabels',
        patternLabels: patternLabelsList,
        winningCardNames: winningCardNames,
        winningCards: winningCards,
        audioUrls: winAudioUrls,
      );
      if (winAudioUrls.isEmpty) {
        unawaited(_audioService.playWinCelebration(mode: effectiveAudioMode));
      }
    }
    return result;
  }

  /// Toggles Rapid Fire mode on or off without altering the user's underlying
  /// saved [GameSettings.audioMode] or [GameSettings.drawInterval].
  void toggleRapidFire() => setRapidFire(!_settings.rapidFire);

  /// Enables or disables Rapid Fire mode and immediately syncs the change to
  /// connected Big Screen displays and Party Play guest Tablas.
  void setRapidFire(bool enabled) {
    if (_settings.rapidFire == enabled) {
      return;
    }
    _settings = _settings.copyWith(rapidFire: enabled);
    _persistSettings();
    _tvCastService.broadcastRapidFire(rapidFire: enabled);
    if (!enabled) {
      // Restore full Recientes history on connected Big Screen displays.
      _broadcastCurrentDeckState();
    }
    _tvCastService.syncAllPlayers();

    if (_isAutoPlaying && _countdownTimer != null) {
      final epoch = ++_autoPlayEpoch;
      _cancelCountdown();
      if (enabled) {
        unawaited(_drawLoop(epoch));
      } else {
        unawaited(_resumeCountdownAndContinue(epoch));
      }
    }
    notifyListeners();
  }

  void setDrawInterval(Duration interval) {
    if (_settings.drawInterval == interval) {
      return;
    }
    _settings = _settings.copyWith(drawInterval: interval);
    if (_isAutoPlaying && !_settings.rapidFire && _countdownTimer != null) {
      final epoch = ++_autoPlayEpoch;
      _cancelCountdown();
      unawaited(_resumeCountdownAndContinue(epoch));
    }
    _persistSettings();
    notifyListeners();
  }

  void setAudioMode(AudioMode mode) {
    if (_settings.audioMode == mode) {
      return;
    }
    _settings = _settings.copyWith(audioMode: mode);
    if (mode == AudioMode.mute && !_settings.rapidFire) {
      unawaited(_audioService.stop());
      _tvCastService.broadcastAudioStop();
    }
    _persistSettings();
    notifyListeners();
  }

  /// Toggles [pattern] on or off while ensuring at least one pattern remains
  /// active.
  void toggleWinPattern(WinPattern pattern) {
    final updated = Set<WinPattern>.of(_settings.enabledWinPatterns);
    if (updated.contains(pattern)) {
      if (updated.length <= 1) {
        return;
      }
      updated.remove(pattern);
    } else {
      updated.add(pattern);
    }
    _settings = _settings.copyWith(enabledWinPatterns: updated);
    _persistSettings();
    _tvCastService.broadcastWinPatterns(
      enabledPatterns: _enabledPatternLabels(),
    );
    _tvCastService.syncAllPlayers();
    notifyListeners();
  }

  /// Enables or disables matching the device's system Light/Dark brightness.
  /// Never resets an active round.
  void setMatchSystemAppearance(bool enabled) {
    if (_settings.matchSystemAppearance == enabled) {
      return;
    }
    _settings = _settings.copyWith(matchSystemAppearance: enabled);
    _persistSettings();
    notifyListeners();
  }

  /// Selects an unlocked app-wide Appearance theme immediately without
  /// resetting the active round.
  ///
  /// When [matchSystemAppearance] is enabled, updates the corresponding Light
  /// or Dark slot; otherwise sets the explicit active theme (and remembers it
  /// for its matching brightness slot).
  void setAppearanceTheme(AppAppearanceThemeId theme) {
    if (!isAppearanceUnlocked(theme)) {
      return;
    }
    if (_settings.matchSystemAppearance) {
      final updated = theme.isDark
          ? _settings.copyWith(darkAppearanceThemeId: theme.id)
          : _settings.copyWith(lightAppearanceThemeId: theme.id);
      if (updated == _settings) {
        return;
      }
      _settings = updated;
    } else {
      final updated = _settings.copyWith(
        appearanceThemeId: theme.id,
        lightAppearanceThemeId:
            theme.isLight ? theme.id : _settings.lightAppearanceThemeId,
        darkAppearanceThemeId:
            theme.isDark ? theme.id : _settings.darkAppearanceThemeId,
      );
      if (updated == _settings) {
        return;
      }
      _settings = updated;
    }
    _persistSettings();
    notifyListeners();
  }

  /// Developer-preview helper to test upcoming premium decks locally.
  void setDebugUnlockAllDecks(bool unlocked) {
    if (!isDevPreviewEnabled || _debugUnlockAllDecks == unlocked) {
      return;
    }
    _debugUnlockAllDecks = unlocked;
    if (!unlocked) {
      if (!isDeckUnlocked(_activeDeckTheme)) {
        unawaited(loadDeck(DeckThemeId.classic));
      }
      final safeAppearance = _safeAppearance(_settings.appearanceThemeId);
      final safeLight = lightAppearanceTheme;
      final safeDark = darkAppearanceTheme;
      if (_settings.appearanceThemeId != safeAppearance.id ||
          _settings.lightAppearanceThemeId != safeLight.id ||
          _settings.darkAppearanceThemeId != safeDark.id) {
        _settings = _settings.copyWith(
          appearanceThemeId: safeAppearance.id,
          lightAppearanceThemeId: safeLight.id,
          darkAppearanceThemeId: safeDark.id,
        );
        _persistSettings();
      }
    }
    notifyListeners();
  }

  void _persistSettings() {
    unawaited(_settingsStorage.saveSettings(_settings));
  }

  bool _isActiveAutoPlay(int epoch) =>
      !_isDisposed && _isAutoPlaying && _autoPlayEpoch == epoch;

  Future<void> _trackAudio(Future<void> future) {
    _activeAudioFuture = future;
    future.whenComplete(() {
      if (identical(_activeAudioFuture, future)) {
        _activeAudioFuture = null;
      }
    });
    return future;
  }

  Duration _computePostAudioWait(Duration elapsedAudio) {
    if (_settings.rapidFire) {
      if (elapsedAudio >= _rapidFireMinRealAudioElapsed ||
          _audioService is NoopAudioService) {
        return _rapidFireInterCardGap;
      }
      return _rapidFireAudioFallbackGap;
    }
    final targetInterval = _settings.drawInterval;
    if (effectiveAudioMode == AudioMode.mute ||
        elapsedAudio <= Duration.zero) {
      return targetInterval;
    }
    final remainingForInterval = targetInterval - elapsedAudio;
    final scaledBreathMs = max(
      _minPostAudioPause.inMilliseconds,
      targetInterval.inMilliseconds - _baselineNameAudioDuration.inMilliseconds,
    );
    final scaledBreath = Duration(milliseconds: scaledBreathMs);
    return remainingForInterval > scaledBreath
        ? remainingForInterval
        : scaledBreath;
  }

  Future<void> _waitBetweenCards(Duration duration, int epoch) {
    if (_settings.rapidFire) {
      return _waitRapidFireGap(duration, epoch);
    }
    return _runCountdown(duration, epoch);
  }

  Future<void> _waitRapidFireGap(Duration duration, int epoch) {
    _cancelCountdown();
    if (!_isActiveAutoPlay(epoch) || duration <= Duration.zero) {
      return Future<void>.value();
    }
    final completer = Completer<void>();
    _countdownCompleter = completer;
    _countdownTimer = Timer(duration, () {
      _cancelCountdown();
    });
    return completer.future;
  }

  Future<void> _runAutoPlayLoop(int epoch) async {
    if (!_isActiveAutoPlay(epoch)) {
      return;
    }

    if (_shuffler.drawnCount == 0) {
      // Treat "¡Corre y se va corriendo!" as a standalone opening callout
      // outside of card #1's draw and countdown so card #1 is never skipped.
      if (effectiveAudioMode != AudioMode.mute) {
        final tvCalloutUrls = isUsingTvAudio
            ? <String>['/${GritonCallout.correYSeVa.assetPath}']
            : const <String>[];
        final guestCalloutUrls = <String>[
          '/${GritonCallout.correYSeVa.assetPath}',
        ];
        final tvSeq = _tvCastService.broadcastCallout(
          text: '¡Corre y se va corriendo!',
          audioUrls: tvCalloutUrls,
          guestAudioUrls: guestCalloutUrls,
        );
        if (tvSeq != null) {
          await _trackAudio(_tvCastService.waitForAudioEnded(tvSeq));
        } else {
          await _trackAudio(
            _audioService.playCallout(
              GritonCallout.correYSeVa,
              mode: effectiveAudioMode,
            ),
          );
        }
      }
      if (!_isActiveAutoPlay(epoch)) {
        return;
      }
    } else {
      // Resuming mid-round: finish any currently playing clip cleanly, then
      // run the inter-card pause before drawing the next card.
      final inFlight = _activeAudioFuture;
      if (inFlight != null) {
        final sw = Stopwatch()..start();
        await inFlight;
        sw.stop();
        if (!_isActiveAutoPlay(epoch)) {
          return;
        }
        await _waitBetweenCards(_computePostAudioWait(sw.elapsed), epoch);
      } else if (_settings.rapidFire) {
        await _waitRapidFireGap(_rapidFireInterCardGap, epoch);
      } else {
        await _runCountdown(_settings.drawInterval, epoch);
      }
      if (!_isActiveAutoPlay(epoch)) {
        return;
      }
    }

    await _drawLoop(epoch);
  }

  Future<void> _continueAutoPlayAfterDraw(
    LoteriaCard drawn,
    int epoch, {
    required bool playOpeningSequence,
    int? tvAudioSeq,
  }) async {
    final sw = Stopwatch()..start();
    if (tvAudioSeq != null) {
      await _trackAudio(_tvCastService.waitForAudioEnded(tvAudioSeq));
    } else {
      await _trackAudio(
        playOpeningSequence
            ? _audioService.playOpeningDraw(drawn, mode: effectiveAudioMode)
            : _audioService.playCard(drawn, mode: effectiveAudioMode),
      );
    }
    sw.stop();
    if (!_isActiveAutoPlay(epoch)) {
      return;
    }
    if (_shuffler.isExhausted) {
      pauseAutoPlay();
      return;
    }
    await _waitBetweenCards(_computePostAudioWait(sw.elapsed), epoch);
    if (!_isActiveAutoPlay(epoch)) {
      return;
    }
    await _drawLoop(epoch);
  }

  Future<void> _resumeCountdownAndContinue(int epoch) async {
    await _waitBetweenCards(_settings.drawInterval, epoch);
    if (!_isActiveAutoPlay(epoch)) {
      return;
    }
    await _drawLoop(epoch);
  }

  Future<void> _drawLoop(int epoch) async {
    while (_isActiveAutoPlay(epoch)) {
      if (_shuffler.isExhausted) {
        pauseAutoPlay();
        return;
      }
      final nextCard = _shuffler.drawNext();
      if (nextCard == null) {
        pauseAutoPlay();
        return;
      }
      autoDrawProgress.value = 0.0;
      final tvAudioSeq = _broadcastCardDrawn(nextCard);
      notifyListeners();

      final sw = Stopwatch()..start();
      if (tvAudioSeq != null) {
        await _trackAudio(_tvCastService.waitForAudioEnded(tvAudioSeq));
      } else {
        await _trackAudio(
          _audioService.playCard(nextCard, mode: effectiveAudioMode),
        );
      }
      sw.stop();
      if (!_isActiveAutoPlay(epoch)) {
        return;
      }
      if (_shuffler.isExhausted) {
        pauseAutoPlay();
        return;
      }

      await _waitBetweenCards(_computePostAudioWait(sw.elapsed), epoch);
    }
  }

  Future<void> _runCountdown(Duration duration, int epoch) {
    _cancelCountdown();
    if (!_isActiveAutoPlay(epoch) || duration <= Duration.zero) {
      return Future<void>.value();
    }

    final completer = Completer<void>();
    _countdownCompleter = completer;
    final targetMs = duration.inMilliseconds;
    var elapsedMs = 0;

    _countdownTimer = Timer.periodic(_progressTickInterval, (Timer timer) {
      if (!_isActiveAutoPlay(epoch)) {
        _cancelCountdown();
        return;
      }
      elapsedMs += _progressTickInterval.inMilliseconds;
      if (elapsedMs >= targetMs) {
        _cancelCountdown();
      } else {
        autoDrawProgress.value = (elapsedMs / targetMs).clamp(0.0, 1.0);
      }
    });

    return completer.future;
  }

  void _cancelCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    autoDrawProgress.value = 0.0;
    final completer = _countdownCompleter;
    _countdownCompleter = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }

  DeckShuffler _rebuildShufflerPreservingProgress(
    List<LoteriaCard> orderedCards, {
    required int drawnCount,
  }) {
    return DeckShuffler.fromOrderedCards(
      orderedCards,
      drawnCount: drawnCount,
      random: _nextRandom(),
    );
  }

  Random _nextRandom() {
    _rngCounter++;
    final seed = randomSeed;
    return seed == null ? Random() : Random(seed + _rngCounter);
  }

  Tabla _generateTabla(ThemeDeck deck) {
    return TablaGenerator(random: _nextRandom()).generate(
      deck,
      id: 'tabla-$_rngCounter',
    );
  }

  static DeckThemeId _deckThemeFromId(String deckId) {
    for (final theme in DeckThemeId.values) {
      if (theme.id == deckId) {
        return theme;
      }
    }
    return DeckThemeId.classic;
  }

  void _handleTvCastStatusChanged() {
    if (_isDisposed) {
      return;
    }
    if (isUsingTvAudio) {
      unawaited(_audioService.stop());
    }
    _syncWakelock();
    notifyListeners();
  }

  void _syncWakelock() {
    final shouldStayAwake =
        _isAutoPlaying || _isFullscreenSpotlightActive || isTvCastRunning;
    if (shouldStayAwake == _wakelockEnabled) {
      return;
    }
    _wakelockEnabled = shouldStayAwake;
    unawaited(_wakelockService.setEnabled(shouldStayAwake));
  }

  Map<String, Object?> _buildTvSnapshot() {
    final current = _shuffler.currentCard;
    final style = _serializeDeckStyle();
    final patterns = _enabledPatternLabels();
    if (current == null) {
      return TvCastProtocol.resetMessage(
        deckName: _deck.name,
        deckKey: _activeDeckTheme.id,
        themeStyle: style,
        enabledPatterns: patterns,
        rapidFire: _settings.rapidFire,
      );
    }
    return TvCastProtocol.cardDrawnMessage(
      card: current,
      deckName: _deck.name,
      deckKey: _activeDeckTheme.id,
      themeStyle: style,
      enabledPatterns: patterns,
      remainingCount: _shuffler.remainingCount,
      history: _settings.rapidFire ? const <LoteriaCard>[] : _shuffler.drawnCards,
      rapidFire: _settings.rapidFire,
    );
  }

  int? _broadcastCardDrawn(
    LoteriaCard card, {
    bool includeOpeningCallout = false,
    bool allowAudio = true,
  }) {
    final audioUrls = <String>[];
    final guestAudioUrls = <String>[];
    if (allowAudio && effectiveAudioMode != AudioMode.mute) {
      final cardAudio = card.audioPathFor(effectiveAudioMode);
      if (cardAudio != null) {
        if (includeOpeningCallout) {
          guestAudioUrls.add('/${GritonCallout.correYSeVa.assetPath}');
        }
        guestAudioUrls.add('/$cardAudio');
        if (isUsingTvAudio) {
          audioUrls.addAll(guestAudioUrls);
        }
      }
    }
    return _tvCastService.broadcastCardDrawn(
      card: card,
      deckName: _deck.name,
      deckKey: _activeDeckTheme.id,
      themeStyle: _serializeDeckStyle(),
      enabledPatterns: _enabledPatternLabels(),
      remainingCount: _shuffler.remainingCount,
      history: _settings.rapidFire ? const <LoteriaCard>[] : _shuffler.drawnCards,
      rapidFire: _settings.rapidFire,
      audioUrls: audioUrls,
      guestAudioUrls: guestAudioUrls,
    );
  }

  int? _broadcastCardAudioReplay(LoteriaCard card) {
    if (!isUsingTvAudio || _settings.rapidFire) {
      return null;
    }
    final cardAudio = card.audioPathFor(effectiveAudioMode);
    if (cardAudio == null) {
      return null;
    }
    return _tvCastService.broadcastAudioClip(audioUrls: <String>['/$cardAudio']);
  }

  void _broadcastCurrentDeckState() {
    final current = _shuffler.currentCard;
    if (current == null) {
      _tvCastService.broadcastReset(
        deckName: _deck.name,
        deckKey: _activeDeckTheme.id,
        themeStyle: _serializeDeckStyle(),
        enabledPatterns: _enabledPatternLabels(),
        rapidFire: _settings.rapidFire,
      );
    } else {
      _broadcastCardDrawn(current, allowAudio: false);
    }
  }

  // ── PartyRoomDelegate (Zero-Install Browser Tabla multiplayer) ─────────────

  @override
  Map<String, Object?> handlePlayerJoin({
    required String playerId,
    required String name,
  }) {
    final existing = _partyPlayers[playerId];
    if (existing != null) {
      existing.name = name;
      existing.isConnected = true;
      if (existing.tabla.deckId != _deck.deckId) {
        existing.tabla = _dealUniquePartyTabla(excludePlayerId: playerId);
        existing.markedCardIds.clear();
      }
    } else {
      _partyPlayers[playerId] = _PartyPlayerSession(
        playerId: playerId,
        name: name,
        tabla: _dealUniquePartyTabla(excludePlayerId: playerId),
      );
    }
    return buildPlayerState(playerId)!;
  }

  @override
  void handlePlayerMark({
    required String playerId,
    required List<int> markedCardIds,
  }) {
    final session = _partyPlayers[playerId];
    if (session == null) {
      return;
    }
    session.markedCardIds
      ..clear()
      ..addAll(markedCardIds.where(session.tabla.containsCard));
  }

  @override
  Map<String, Object?>? handlePlayerShuffleTabla({
    required String playerId,
  }) {
    final session = _partyPlayers[playerId];
    if (session == null || isRoundInProgress) {
      return null;
    }
    session.tabla = _dealUniquePartyTabla(excludePlayerId: playerId);
    session.markedCardIds.clear();
    return buildPlayerState(playerId);
  }

  @override
  Map<String, Object?>? handlePlayerClaimLoteria({
    required String playerId,
    required List<int> markedCardIds,
  }) {
    final session = _partyPlayers[playerId];
    if (session == null) {
      return TvCastProtocol.claimRejectedMessage(
        message: 'Reconnect to the room before claiming ¡Lotería!.',
        invalidCardIds: const <int>[],
        enabledPatterns: _enabledPatternLabels(),
      );
    }

    handlePlayerMark(playerId: playerId, markedCardIds: markedCardIds);

    final result = _validator.validate(
      tabla: session.tabla,
      markedCardIds: session.markedCardIds,
      calledCardIds: _shuffler.drawnCardIds,
      patterns: _settings.enabledWinPatterns,
    );

    if (!result.isWinner) {
      final invalidIds = result.invalidMarkedCardIds.toList()..sort();
      final message = invalidIds.isNotEmpty
          ? 'Not yet — ${invalidIds.length} marked card(s) have not been called yet.'
          : 'Not yet — complete an active winning pattern first.';
      return TvCastProtocol.claimRejectedMessage(
        message: message,
        invalidCardIds: invalidIds,
        enabledPatterns: _enabledPatternLabels(),
      );
    }

    if (_isAutoPlaying) {
      pauseAutoPlay();
    }

    final patternLabels = result.matches
        .map((WinMatch m) => m.pattern.label)
        .toSet()
        .toList(growable: false);
    final primaryCardIds =
        result.primaryMatch?.cardIds ?? const <int>[];
    final winningCards = primaryCardIds
        .map(_deck.cardById)
        .whereType<LoteriaCard>()
        .toList(growable: false);
    final winningCardNames = primaryCardIds
        .map((int id) => _deck.cardById(id)?.name ?? '#$id')
        .toList(growable: false);

    final event = PartyWinnerEvent(
      playerId: session.playerId,
      winnerName: session.name,
      patternLabels: patternLabels,
      winningCardNames: winningCardNames,
      winningCardIds: primaryCardIds,
    );
    activePartyWinner.value = event;

    final winAudioUrls = effectiveAudioMode != AudioMode.mute
        ? <String>[
            '/${GritonCallout.buenas.assetPath}',
            '/${GritonCallout.loteria.assetPath}',
          ]
        : const <String>[];
    final tvWinUrls = isUsingTvAudio ? winAudioUrls : const <String>[];

    _tvCastService.broadcastWinner(
      winnerLabel: event.summaryLabel,
      winnerName: event.winnerName,
      patternLabels: event.patternLabels,
      winningCardNames: event.winningCardNames,
      winningCards: winningCards,
      audioUrls: tvWinUrls,
      guestAudioUrls: winAudioUrls,
    );
    if (tvWinUrls.isEmpty) {
      unawaited(_audioService.playWinCelebration(mode: effectiveAudioMode));
    }
    notifyListeners();
    return null;
  }

  @override
  Map<String, Object?>? buildPlayerState(String playerId) {
    final session = _partyPlayers[playerId];
    if (session == null) {
      return null;
    }
    final current = _shuffler.currentCard;
    return <String, Object?>{
      'type': 'player_state',
      'playerId': session.playerId,
      'name': session.name,
      'deckId': _deck.deckId,
      'deckName': _deck.name,
      'themeStyle': _serializeDeckStyle(),
      'tabla': session.tabla.cells
          .map(
            (LoteriaCard card) => <String, Object?>{
              'id': card.id,
              'name': card.name,
              'imageUrl': '/${card.imagePath}',
            },
          )
          .toList(growable: false),
      'markedCardIds': session.markedCardIds.toList(growable: false),
      'remainingCount': _shuffler.remainingCount,
      'drawnCount': _shuffler.drawnCount,
      'canShuffle': !isRoundInProgress,
      'rapidFire': _settings.rapidFire,
      'enabledPatterns': _enabledPatternLabels(),
      'history': _settings.rapidFire
          ? const <Map<String, Object?>>[]
          : _shuffler.drawnCards
              .map(
                (LoteriaCard item) => <String, Object?>{
                  'id': item.id,
                  'name': item.name,
                  'imageUrl': '/${item.imagePath}',
                },
              )
              .toList(growable: false),
      if (current != null)
        'currentCard': <String, Object?>{
          'id': current.id,
          'name': current.name,
          'dicho': current.dicho,
          'imageUrl': '/${current.imagePath}',
        },
    };
  }

  @override
  void handlePlayerDisconnect(String playerId) {
    final session = _partyPlayers[playerId];
    if (session != null) {
      session.isConnected = false;
    }
  }

  @override
  List<PartyPlayerSummary> getConnectedPartyPlayers() {
    return _partyPlayers.values
        .where((_PartyPlayerSession s) => s.isConnected)
        .map(
          (_PartyPlayerSession s) => PartyPlayerSummary(
            playerId: s.playerId,
            name: s.name,
            isConnected: s.isConnected,
          ),
        )
        .toList(growable: false);
  }

  Tabla _dealUniquePartyTabla({String? excludePlayerId}) {
    final usedSignatures = <String>{
      _tablaSignature(_tabla),
      for (final entry in _partyPlayers.entries)
        if (entry.key != excludePlayerId) _tablaSignature(entry.value.tabla),
    };
    Tabla candidate = _generateTabla(_deck);
    for (var attempt = 0; attempt < 24; attempt++) {
      if (!usedSignatures.contains(_tablaSignature(candidate))) {
        return candidate;
      }
      candidate = _generateTabla(_deck);
    }
    return candidate;
  }

  static String _tablaSignature(Tabla tabla) {
    final ids = tabla.cells.map((LoteriaCard c) => c.id).toList()..sort();
    return ids.join(',');
  }

  void _resetPartyPlayersForNewDeck() {
    for (final session in _partyPlayers.values) {
      session.markedCardIds.clear();
      session.tabla = _dealUniquePartyTabla(excludePlayerId: session.playerId);
    }
  }

  void _remapPartyPlayersToDeck() {
    for (final session in _partyPlayers.values) {
      final remapped = session.tabla.cells
          .map((LoteriaCard c) => _deck.cardById(c.id))
          .whereType<LoteriaCard>()
          .toList(growable: false);
      if (remapped.length == Tabla.cellCount) {
        session.tabla = Tabla(
          id: session.tabla.id,
          deckId: _deck.deckId,
          cells: remapped,
        );
      } else {
        session.markedCardIds.clear();
        session.tabla =
            _dealUniquePartyTabla(excludePlayerId: session.playerId);
      }
    }
  }

  List<String> _enabledPatternLabels() {
    return _settings.enabledWinPatterns
        .map((WinPattern p) => p.label)
        .toList(growable: false);
  }

  Map<String, Object?> _serializeDeckStyle() {
    final style = deckStyle;
    return <String, Object?>{
      'backgroundColor': _colorToHex(style.backgroundColor),
      'outerBorderColor': _colorToHex(style.outerBorderColor),
      'innerBorderColor': _colorToHex(style.innerBorderColor),
      'cornerAccentColor': _colorToHex(style.cornerAccentColor),
      'badgeBackgroundColor': _colorToHex(style.badgeBackgroundColor),
      'badgeTextColor': _colorToHex(style.badgeTextColor),
      'bannerBackgroundColor': _colorToHex(style.bannerBackgroundColor),
      'bannerTextColor': _colorToHex(style.bannerTextColor),
      'tokenColor': _colorToHex(style.tokenColor),
      'tokenBorderColor': _colorToHex(style.tokenBorderColor),
      'tokenIconColor': _colorToHex(style.tokenIconColor),
      'tokenKind': style.tokenKind.wireId,
      'frameStyle': style.frameStyle.wireId,
    };
  }

  static String _colorToHex(Color color) {
    final rgb = color.toARGB32() & 0x00FFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  @override
  void dispose() {
    _isDisposed = true;
    _autoPlayEpoch++;
    _cancelCountdown();
    _tvCastService.attachPartyDelegate(null);
    _tvCastService.status.removeListener(_handleTvCastStatusChanged);
    activePartyWinner.dispose();
    if (_wakelockEnabled) {
      _wakelockEnabled = false;
      unawaited(_wakelockService.setEnabled(false));
    }
    unawaited(_entitlementsSub?.cancel());
    if (_ownsPurchaseService) {
      _purchaseService.dispose();
    }
    if (_ownsAudioService) {
      unawaited(_audioService.dispose());
    }
    if (_ownsTvCastService) {
      unawaited(_tvCastService.dispose());
    }
    autoDrawProgress.dispose();
    super.dispose();
  }
}

class _PartyPlayerSession {
  _PartyPlayerSession({
    required this.playerId,
    required this.name,
    required this.tabla,
  });

  final String playerId;
  String name;
  Tabla tabla;
  final Set<int> markedCardIds = <int>{};
  bool isConnected = true;
}
