import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/purchase_service.dart';
import '../services/settings_storage.dart';
import 'deck_loader.dart';
import 'deck_shuffler.dart';
import 'placeholder_deck.dart';
import 'tabla_generator.dart';
import 'win_pattern_validator.dart';

/// Shared round controller syncing the **Gritón** (caller), **Tabla** (player
/// board), auto-draw timer, persisted **Settings**, and IAP deck entitlements.
class GameController extends ChangeNotifier {
  GameController({
    this.deckLoader = const DeckLoader(),
    SettingsStorage? settingsStorage,
    PurchaseService? purchaseService,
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
        _settings = initialSettings {
    _purchaseService = purchaseService ??
        LocalPurchaseService(storage: _settingsStorage);
    _activeDeckTheme = _deckThemeFromId(initialSettings.activeDeckId);
    if (!isDeckUnlocked(_activeDeckTheme)) {
      _activeDeckTheme = DeckThemeId.classic;
      _settings = _settings.copyWith(activeDeckId: DeckThemeId.classic.id);
    }
    _deck = PlaceholderDeckFactory.createForTheme(_activeDeckTheme);
    _shuffler = DeckShuffler(_deck, random: _nextRandom());
    _tabla = _generateTabla(_deck);
    unawaited(_initializeAsync());
  }

  static const WinPatternValidator _validator = WinPatternValidator();
  static const Duration _progressTickInterval = Duration(milliseconds: 100);

  final DeckLoader deckLoader;
  final SettingsStorage _settingsStorage;
  late final PurchaseService _purchaseService;
  final bool _ownsPurchaseService;
  final int? randomSeed;

  DeckThemeId _activeDeckTheme = DeckThemeId.classic;
  late ThemeDeck _deck;
  late DeckShuffler _shuffler;
  late Tabla _tabla;
  GameSettings _settings;

  final Set<int> _markedCardIds = <int>{};
  Map<String, StoreProductInfo> _storeProducts =
      const <String, StoreProductInfo>{};
  bool _isAutoPlaying = false;
  bool _isPurchaseBusy = false;
  bool _debugUnlockAllDecks = false;
  bool _isDisposed = false;
  int _loadEpoch = 0;
  int _rngCounter = 0;

  Timer? _autoDrawTimer;
  StreamSubscription<Set<String>>? _entitlementsSub;
  int _elapsedTickMs = 0;

  /// Smoothly updated countdown progress (0.0 -> 1.0) while auto-draw runs.
  /// Exposed as a [ValueNotifier] so countdown bars animate without rebuilding
  /// the entire widget tree every tick.
  final ValueNotifier<double> autoDrawProgress = ValueNotifier<double>(0.0);

  DeckThemeId get activeDeckTheme => _activeDeckTheme;
  ThemeDeck get deck => _deck;
  DeckThemeStyle get deckStyle => DeckThemeStyle.fromDeckId(_activeDeckTheme.id);
  GameSettings get settings => _settings;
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
  bool get isPurchaseBusy => _isPurchaseBusy;
  bool get isStoreAvailable => _purchaseService.isStoreAvailable;
  bool get debugUnlockAllDecks => _debugUnlockAllDecks;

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
    return kDebugMode && _debugUnlockAllDecks;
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
    if (_isDisposed) {
      return;
    }
    if (persisted != null) {
      final restoredTheme = _deckThemeFromId(persisted.activeDeckId);
      final safeTheme =
          isDeckUnlocked(restoredTheme) ? restoredTheme : DeckThemeId.classic;
      final safePatterns = persisted.enabledWinPatterns.isEmpty
          ? _settings.enabledWinPatterns
          : persisted.enabledWinPatterns;
      _activeDeckTheme = safeTheme;
      _settings = persisted.copyWith(
        activeDeckId: safeTheme.id,
        enabledWinPatterns: safePatterns,
      );
    }

    final productIds = DeckCatalog.purchasableProductIds;
    if (productIds.isNotEmpty) {
      _storeProducts = await _purchaseService.fetchProducts(productIds);
    }
    if (_isDisposed) {
      return;
    }

    await loadDeck(_activeDeckTheme, persistSelection: false);
  }

  void _handleEntitlementsChanged(Set<String> _) {
    if (_isDisposed) {
      return;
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

  /// Loads [theme]'s manifest (or fallback deck) and remaps the active round
  /// seamlessly without losing draw progress or placed frijolitos.
  Future<void> loadDeck(
    DeckThemeId theme, {
    bool persistSelection = true,
  }) async {
    if (!isDeckUnlocked(theme)) {
      return;
    }

    final requestEpoch = ++_loadEpoch;
    _activeDeckTheme = theme;
    _settings = _settings.copyWith(activeDeckId: theme.id);
    if (persistSelection) {
      _persistSettings();
    }

    final loaded = await deckLoader.load(theme);
    if (_isDisposed || requestEpoch != _loadEpoch) {
      return;
    }

    final drawnIdsBefore = _shuffler.drawnCards.map((c) => c.id).toList();
    final remainingIdsBefore =
        _shuffler.remainingCards.map((c) => c.id).toList();
    final tablaIdsBefore = _tabla.cells.map((c) => c.id).toList();

    _deck = loaded;

    // Preserve exact draw order when remapping cards to the loaded deck.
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

  /// Draws the next card from the shuffled deck and resets the auto-draw tick.
  LoteriaCard? drawNext() {
    final drawn = _shuffler.drawNext();
    _elapsedTickMs = 0;
    autoDrawProgress.value = 0.0;
    if (_shuffler.isExhausted && _isAutoPlaying) {
      pauseAutoPlay();
    } else {
      notifyListeners();
    }
    return drawn;
  }

  /// Starts or pauses the Gritón auto-draw timer.
  void toggleAutoPlay() {
    if (_isAutoPlaying) {
      pauseAutoPlay();
    } else {
      startAutoPlay();
    }
  }

  /// Starts auto-calling cards at [settings.drawInterval]. If no card has been
  /// drawn yet, immediately draws the first card so play feels responsive.
  void startAutoPlay() {
    if (_isAutoPlaying || _shuffler.isExhausted) {
      return;
    }
    _isAutoPlaying = true;
    if (_shuffler.drawnCount == 0) {
      _shuffler.drawNext();
    }
    _elapsedTickMs = 0;
    autoDrawProgress.value = 0.0;
    _startTicker();
    notifyListeners();
  }

  /// Pauses auto-calling while keeping the current round state intact.
  void pauseAutoPlay() {
    if (!_isAutoPlaying && _autoDrawTimer == null) {
      return;
    }
    _isAutoPlaying = false;
    _autoDrawTimer?.cancel();
    _autoDrawTimer = null;
    _elapsedTickMs = 0;
    autoDrawProgress.value = 0.0;
    notifyListeners();
  }

  /// Reshuffles the entire 54-card deck for a fresh round, optionally dealing
  /// a brand-new 4×4 tabla as well.
  void reshuffleRound({bool newTabla = false}) {
    pauseAutoPlay();
    _shuffler.reshuffle(random: _nextRandom());
    _markedCardIds.clear();
    if (newTabla) {
      _tabla = _generateTabla(_deck);
    }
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
  /// called cards. Pauses auto-play when the claim is valid.
  WinValidationResult claimLoteria() {
    final result = tablaValidation;
    if (result.isWinner && _isAutoPlaying) {
      pauseAutoPlay();
    }
    return result;
  }

  void setDrawInterval(Duration interval) {
    if (_settings.drawInterval == interval) {
      return;
    }
    _settings = _settings.copyWith(drawInterval: interval);
    if (_isAutoPlaying) {
      _elapsedTickMs = 0;
      autoDrawProgress.value = 0.0;
    }
    _persistSettings();
    notifyListeners();
  }

  void setAudioMode(AudioMode mode) {
    if (_settings.audioMode == mode) {
      return;
    }
    _settings = _settings.copyWith(audioMode: mode);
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
    notifyListeners();
  }

  /// Debug-only helper to preview upcoming premium decks locally.
  void setDebugUnlockAllDecks(bool unlocked) {
    if (!kDebugMode || _debugUnlockAllDecks == unlocked) {
      return;
    }
    _debugUnlockAllDecks = unlocked;
    if (!unlocked && !isDeckUnlocked(_activeDeckTheme)) {
      unawaited(loadDeck(DeckThemeId.classic));
    }
    notifyListeners();
  }

  void _persistSettings() {
    unawaited(_settingsStorage.saveSettings(_settings));
  }

  void _startTicker() {
    _autoDrawTimer?.cancel();
    _autoDrawTimer = Timer.periodic(_progressTickInterval, (_) {
      if (!_isAutoPlaying || _shuffler.isExhausted) {
        pauseAutoPlay();
        return;
      }
      final targetMs = _settings.drawInterval.inMilliseconds;
      _elapsedTickMs += _progressTickInterval.inMilliseconds;
      if (_elapsedTickMs >= targetMs) {
        _elapsedTickMs = 0;
        autoDrawProgress.value = 0.0;
        _shuffler.drawNext();
        if (_shuffler.isExhausted) {
          pauseAutoPlay();
        } else {
          notifyListeners();
        }
      } else {
        autoDrawProgress.value = (_elapsedTickMs / targetMs).clamp(0.0, 1.0);
      }
    });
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

  @override
  void dispose() {
    _isDisposed = true;
    _autoDrawTimer?.cancel();
    unawaited(_entitlementsSub?.cancel());
    if (_ownsPurchaseService) {
      _purchaseService.dispose();
    }
    autoDrawProgress.dispose();
    super.dispose();
  }
}
