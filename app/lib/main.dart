import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'core/core.dart';
import 'features/caller/called_history_sheet.dart';
import 'features/caller/griton_fullscreen_page.dart';
import 'features/caller/griton_page.dart';
import 'features/caller/tv_cast_sheet.dart';
import 'features/help/onboarding_tour_page.dart';
import 'features/settings/settings_page.dart';
import 'features/tabla/print_tablas_sheet.dart';
import 'features/tabla/tabla_page.dart';
import 'models/models.dart';
import 'services/audio_service.dart';
import 'services/purchase_service.dart';
import 'services/settings_storage.dart';
import 'services/tv_cast_server.dart';
import 'services/wakelock_service.dart';
import 'theme/app_theme.dart';
import 'widgets/loteria_winner_dialog.dart';

void main() {
  runApp(const LoteriaApp());
}

/// Root widget for **Lotería Mexicana**.
class LoteriaApp extends StatefulWidget {
  const LoteriaApp({
    super.key,
    this.deckLoader = const DeckLoader(),
    this.settingsStorage,
    this.purchaseService,
    this.audioService,
    this.wakelockService,
    this.tvCastService,
    this.randomSeed,
  });

  final DeckLoader deckLoader;
  final SettingsStorage? settingsStorage;
  final PurchaseService? purchaseService;
  final AudioService? audioService;
  final WakelockService? wakelockService;
  final TvCastService? tvCastService;
  final int? randomSeed;

  @override
  State<LoteriaApp> createState() => _LoteriaAppState();
}

class _LoteriaAppState extends State<LoteriaApp> {
  late final GameController _controller;

  @override
  void initState() {
    super.initState();
    _controller = GameController(
      deckLoader: widget.deckLoader,
      settingsStorage: widget.settingsStorage,
      purchaseService: widget.purchaseService,
      audioService: widget.audioService,
      wakelockService: widget.wakelockService,
      tvCastService: widget.tvCastService,
      randomSeed: widget.randomSeed,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) {
        final matchSystem = _controller.matchSystemAppearance;
        final active = _controller.activeAppearanceTheme;
        final lightThemeId =
            matchSystem ? _controller.lightAppearanceTheme : active;
        final darkThemeId =
            matchSystem ? _controller.darkAppearanceTheme : active;

        return MaterialApp(
          title: 'Loteria MX',
          debugShowCheckedModeBanner: false,
          themeMode: matchSystem
              ? ThemeMode.system
              : (active.isDark ? ThemeMode.dark : ThemeMode.light),
          theme: AppTheme.themeDataFor(lightThemeId),
          darkTheme: AppTheme.themeDataFor(darkThemeId),
          themeAnimationDuration: const Duration(milliseconds: 240),
          home: LoteriaShell(controller: _controller),
        );
      },
    );
  }
}

/// Top-level 3-tab navigation shell hosting **Gritón**, **Tabla**, and
/// **Settings**.
class LoteriaShell extends StatefulWidget {
  const LoteriaShell({
    super.key,
    required this.controller,
  });

  final GameController controller;

  @override
  State<LoteriaShell> createState() => _LoteriaShellState();
}

class _LoteriaShellState extends State<LoteriaShell> {
  int _selectedTabIndex = 0;
  bool _isPartyWinnerDialogOpen = false;
  bool _hasTriggeredOnboarding = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handleControllerChanged);
    widget.controller.activePartyWinner.addListener(_handlePartyWinnerChanged);
    _maybeLaunchOnboarding();
  }

  @override
  void didUpdateWidget(covariant LoteriaShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleControllerChanged);
      oldWidget.controller.activePartyWinner
          .removeListener(_handlePartyWinnerChanged);
      widget.controller.addListener(_handleControllerChanged);
      widget.controller.activePartyWinner
          .addListener(_handlePartyWinnerChanged);
      _maybeLaunchOnboarding();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerChanged);
    widget.controller.activePartyWinner
        .removeListener(_handlePartyWinnerChanged);
    super.dispose();
  }

  void _handleControllerChanged() {
    _maybeLaunchOnboarding();
  }

  void _maybeLaunchOnboarding() {
    if (_hasTriggeredOnboarding || !widget.controller.shouldShowOnboarding) {
      return;
    }
    _hasTriggeredOnboarding = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      showOnboardingTour(context, controller: widget.controller);
    });
  }

  void _handlePartyWinnerChanged() {
    final event = widget.controller.activePartyWinner.value;
    if (event == null || !mounted || _isPartyWinnerDialogOpen) {
      return;
    }
    _isPartyWinnerDialogOpen = true;
    HapticFeedback.mediumImpact();
    final winningCards = event.winningCardIds
        .map(widget.controller.deck.cardById)
        .whereType<LoteriaCard>()
        .toList(growable: false);

    showLoteriaWinnerDialog(
      context,
      dialogKey: const Key('party_winner_dialog'),
      summaryLabel: event.summaryLabel,
      winningCards: winningCards,
      fallbackCardNames: event.winningCardNames,
      deckStyle: widget.controller.deckStyle,
      fallbackImagePathForCard: widget.controller.fallbackImagePathForCard,
      newRoundLabel: 'New Round',
      keepPlayingKey: const Key('party_winner_keep_playing_button'),
      newRoundKey: const Key('party_winner_new_round_button'),
      onKeepPlaying: widget.controller.dismissPartyWinner,
      onNewRound: () => widget.controller.reshuffleRound(newTabla: true),
    ).whenComplete(() {
      _isPartyWinnerDialogOpen = false;
      widget.controller.dismissPartyWinner();
    });
  }

  Future<void> _handleGritonReshuffle() async {
    if (!widget.controller.isRoundInProgress) {
      HapticFeedback.selectionClick();
      widget.controller.reshuffleRound();
      return;
    }
    final confirmed = await confirmReshuffleDialog(context);
    if (confirmed && mounted) {
      HapticFeedback.mediumImpact();
      widget.controller.reshuffleRound();
    }
  }

  void _openGritonFullscreen() {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) =>
            GritonFullscreenPage(controller: widget.controller),
      ),
    );
  }

  String get _appBarTitle =>
      _selectedTabIndex == 2 ? 'Settings' : 'Lotería Mexicana';

  List<Widget> _buildAppBarActions(BuildContext context) {
    final themeColors = LoteriaThemeColors.of(context);
    final icons = themeColors.icons;
    if (_selectedTabIndex == 0) {
      return <Widget>[
        ValueListenableBuilder<TvCastStatus>(
          valueListenable: widget.controller.tvCastStatus,
          builder: (BuildContext context, TvCastStatus castStatus, _) {
            final icon = Icon(
              castStatus.isRunning ? icons.bigScreenActive : icons.bigScreen,
              color: castStatus.isRunning ? themeColors.accent : null,
            );
            return IconButton(
              key: const Key('griton_tv_cast_button'),
              tooltip: castStatus.isRunning
                  ? 'Big Screen & Party Play Live'
                  : 'Big Screen & Party Play',
              onPressed: () {
                HapticFeedback.selectionClick();
                showTvCastSheet(context, controller: widget.controller);
              },
              icon: castStatus.connectedPlayerCount > 0
                  ? Badge.count(
                      count: castStatus.connectedPlayerCount,
                      backgroundColor: themeColors.secondaryAccent,
                      textColor: themeColors.onSecondaryAccent,
                      child: icon,
                    )
                  : icon,
            );
          },
        ),
        IconButton(
          key: const Key('griton_fullscreen_button'),
          tooltip: 'Full Screen',
          onPressed: _openGritonFullscreen,
          icon: Icon(icons.fullscreen),
        ),
        IconButton(
          key: const Key('griton_reshuffle_button'),
          tooltip: 'New Round',
          onPressed: _handleGritonReshuffle,
          icon: Icon(icons.refresh),
        ),
      ];
    }

    if (_selectedTabIndex == 1) {
      return <Widget>[
        ListenableBuilder(
          listenable: widget.controller,
          builder: (BuildContext context, _) {
            final count = widget.controller.markedCardIds.length;
            return Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: ShapeDecoration(
                    color: themeColors.mat,
                    shape: themeColors.pillShape(
                      borderColor: themeColors.hasFestivePalette
                          ? themeColors
                              .festiveSlot(1, fallback: themeColors.border)
                              .withValues(alpha: 0.7)
                          : themeColors.border,
                    ),
                  ),
                  child: Text(
                    '$count/${Tabla.cellCount}',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: themeColors.ink,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                  ),
                ),
              ),
            );
          },
        ),
        IconButton(
          key: const Key('print_tablas_button'),
          tooltip: 'Print Tablas',
          onPressed: () {
            HapticFeedback.selectionClick();
            showPrintTablasSheet(context, controller: widget.controller);
          },
          icon: Icon(icons.print),
        ),
      ];
    }

    return const <Widget>[];
  }

  Widget _buildBottomNavBar(
    BuildContext context,
    LoteriaThemeColors themeColors,
  ) {
    final baseNavTheme = Theme.of(context).navigationBarTheme;
    // For multi-color papel picado themes (Noche de Fiesta), alternate
    // vibrant orange (Gritón), purple (Tabla), and green (Settings) across
    // the 3 tabs instead of repeating a single accent color.
    final navColors = themeColors.hasFestivePalette
        ? <Color>[
            themeColors.festiveSlot(3, fallback: themeColors.accent), // Orange
            themeColors.festiveSlot(4, fallback: themeColors.accent), // Purple
            themeColors.festiveSlot(5, fallback: themeColors.accent), // Green
          ]
        : null;
    final activeNavColor =
        navColors != null ? navColors[_selectedTabIndex] : themeColors.accent;

    final navBar = NavigationBar(
      selectedIndex: _selectedTabIndex,
      onDestinationSelected: (int index) {
        setState(() {
          _selectedTabIndex = index;
        });
      },
      destinations: <NavigationDestination>[
        NavigationDestination(
          icon: Icon(
            themeColors.icons.griton,
            color: navColors?[0].withValues(alpha: 0.65),
          ),
          selectedIcon: Icon(
            themeColors.icons.gritonSelected,
            color: navColors?[0],
          ),
          label: 'Gritón',
        ),
        NavigationDestination(
          icon: Icon(
            themeColors.icons.tabla,
            color: navColors?[1].withValues(alpha: 0.65),
          ),
          selectedIcon: Icon(
            themeColors.icons.tablaSelected,
            color: navColors?[1],
          ),
          label: 'Tabla',
        ),
        NavigationDestination(
          icon: Icon(
            themeColors.icons.settings,
            color: navColors?[2].withValues(alpha: 0.65),
          ),
          selectedIcon: Icon(
            themeColors.icons.settingsSelected,
            color: navColors?[2],
          ),
          label: 'Settings',
        ),
      ],
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: themeColors.border, width: 1),
        ),
      ),
      child: navColors == null
          ? navBar
          : NavigationBarTheme(
              data: baseNavTheme.copyWith(
                indicatorColor: activeNavColor.withValues(alpha: 0.24),
                labelTextStyle: WidgetStateProperty.resolveWith(
                  (Set<WidgetState> states) {
                    if (states.contains(WidgetState.selected)) {
                      return TextStyle(
                        color: activeNavColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        letterSpacing: 0.1,
                      );
                    }
                    return TextStyle(
                      color: themeColors.mutedInk,
                      fontWeight: FontWeight.w500,
                      fontSize: 12,
                    );
                  },
                ),
              ),
              child: navBar,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeColors = LoteriaThemeColors.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_appBarTitle),
        actions: _buildAppBarActions(context),
      ),
      body: IndexedStack(
        index: _selectedTabIndex,
        children: <Widget>[
          GritonPage(controller: widget.controller),
          TablaPage(controller: widget.controller),
          SettingsPage(controller: widget.controller),
        ],
      ),
      bottomNavigationBar: _buildBottomNavBar(context, themeColors),
    );
  }
}
