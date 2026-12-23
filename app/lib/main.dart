import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'core/core.dart';
import 'features/caller/griton_page.dart';
import 'features/settings/settings_page.dart';
import 'features/tabla/tabla_page.dart';
import 'services/audio_service.dart';
import 'services/purchase_service.dart';
import 'services/settings_storage.dart';
import 'services/tv_cast_server.dart';
import 'services/wakelock_service.dart';
import 'theme/app_theme.dart';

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
    return MaterialApp(
      title: 'Loteria MX',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.papelYTinta,
      home: LoteriaShell(controller: _controller),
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

  @override
  void initState() {
    super.initState();
    widget.controller.activePartyWinner.addListener(_handlePartyWinnerChanged);
  }

  @override
  void didUpdateWidget(covariant LoteriaShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.activePartyWinner
          .removeListener(_handlePartyWinnerChanged);
      widget.controller.activePartyWinner
          .addListener(_handlePartyWinnerChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.activePartyWinner
        .removeListener(_handlePartyWinnerChanged);
    super.dispose();
  }

  void _handlePartyWinnerChanged() {
    final event = widget.controller.activePartyWinner.value;
    if (event == null || !mounted || _isPartyWinnerDialogOpen) {
      return;
    }
    _isPartyWinnerDialogOpen = true;
    HapticFeedback.mediumImpact();
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          key: const Key('party_winner_dialog'),
          icon: const Icon(
            Icons.emoji_events,
            size: 42,
            color: AppTheme.ochreGold,
          ),
          title: const Text('¡Lotería!'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                event.summaryLabel,
                style: const TextStyle(fontWeight: FontWeight.w700),
                textAlign: TextAlign.center,
              ),
              if (event.winningCardNames.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  event.winningCardNames.join(' • '),
                  textAlign: TextAlign.center,
                  style: Theme.of(dialogContext).textTheme.bodySmall?.copyWith(
                        color: Theme.of(dialogContext)
                            .colorScheme
                            .onSurfaceVariant,
                      ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              key: const Key('party_winner_keep_playing_button'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                widget.controller.dismissPartyWinner();
              },
              child: const Text('Keep Playing'),
            ),
            FilledButton(
              key: const Key('party_winner_new_round_button'),
              onPressed: () {
                HapticFeedback.mediumImpact();
                Navigator.of(dialogContext).pop();
                widget.controller.reshuffleRound(newTabla: true);
              },
              child: const Text('New Round'),
            ),
          ],
        );
      },
    ).whenComplete(() {
      _isPartyWinnerDialogOpen = false;
      widget.controller.dismissPartyWinner();
    });
  }

  String get _appBarTitle =>
      _selectedTabIndex == 2 ? 'Settings' : 'Lotería Mexicana';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_appBarTitle),
      ),
      body: IndexedStack(
        index: _selectedTabIndex,
        children: <Widget>[
          GritonPage(controller: widget.controller),
          TablaPage(controller: widget.controller),
          SettingsPage(controller: widget.controller),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: AppTheme.hairlineBorder, width: 1),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _selectedTabIndex,
          onDestinationSelected: (int index) {
            setState(() {
              _selectedTabIndex = index;
            });
          },
          destinations: const <NavigationDestination>[
            NavigationDestination(
              icon: Icon(Icons.campaign_outlined),
              selectedIcon: Icon(Icons.campaign),
              label: 'Gritón',
            ),
            NavigationDestination(
              icon: Icon(Icons.grid_view_outlined),
              selectedIcon: Icon(Icons.grid_view),
              label: 'Tabla',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}
