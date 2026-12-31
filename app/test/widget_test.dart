import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mxloteria/core/core.dart';
import 'package:mxloteria/features/settings/win_pattern_mini_grid.dart';
import 'package:mxloteria/main.dart';
import 'package:mxloteria/models/models.dart';
import 'package:mxloteria/services/audio_service.dart';
import 'package:mxloteria/services/purchase_service.dart';
import 'package:mxloteria/services/settings_storage.dart';
import 'package:mxloteria/services/tv_cast_server.dart';
import 'package:mxloteria/services/wakelock_service.dart';
import 'package:mxloteria/theme/app_theme.dart';
import 'package:mxloteria/widgets/loteria_card_widget.dart';

/// Deterministic [AssetBundle] backed by the real workspace `assets/` files
/// so widget tests never race `FakeAsync` against `rootBundle` zone caching.
class _WorkspaceAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final file = File(key);
    if (!file.existsSync()) {
      throw FlutterError('Asset not found: $key');
    }
    final bytes = file.readAsBytesSync();
    return ByteData.sublistView(bytes);
  }
}

Future<void> _pumpLoteriaApp(WidgetTester tester) async {
  await tester.pumpWidget(
    LoteriaApp(
      randomSeed: 42,
      deckLoader: DeckLoader(bundle: _WorkspaceAssetBundle()),
      settingsStorage: InMemorySettingsStorage(),
      audioService: NoopAudioService(),
      wakelockService: const NoopWakelockService(),
      tvCastService: NoopTvCastService(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'renders 3-tab shell on Papel & Tinta editorial light theme without QA controls',
      (WidgetTester tester) async {
    await _pumpLoteriaApp(tester);

    expect(find.text('Lotería Mexicana'), findsOneWidget);
    expect(find.text('Gritón'), findsOneWidget);
    expect(find.text('Tabla'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    // Papel & Tinta warm editorial light theme is active and QA buttons are gone.
    final scaffoldContext = tester.element(find.byType(Scaffold));
    expect(Theme.of(scaffoldContext).brightness, equals(Brightness.light));
    expect(
      Theme.of(scaffoldContext).scaffoldBackgroundColor,
      equals(AppTheme.alabasterCanvas),
    );
    expect(find.byKey(const Key('safe_zone_toggle')), findsNothing);
    expect(find.byKey(const Key('theme_segmented_button')), findsNothing);
    expect(find.byKey(const Key('anchor_card_button')), findsNothing);
  });

  testWidgets(
      'Gritón starts on card back, draws cards, opens full screen, and reshuffles',
      (WidgetTester tester) async {
    await _pumpLoteriaApp(tester);

    // Starts in ready state with 54 remaining and no redundant Next button.
    expect(find.byKey(const Key('griton_card_back')), findsOneWidget);
    expect(find.byKey(const Key('griton_next_button')), findsNothing);
    expect(find.text('54 / 54 left'), findsOneWidget);

    // Draw first card by tapping the card back.
    await tester.tap(find.byKey(const Key('griton_card_back')));
    await tester.pump();

    expect(find.byKey(const Key('griton_active_card')), findsOneWidget);
    expect(find.text('53 / 54 left'), findsOneWidget);
    expect(find.byKey(const Key('griton_recent_list')), findsOneWidget);

    // Open Full Screen Gritón and advance another card via tap/swipe (warm charcoal spotlight, no Next button).
    await tester.tap(find.byKey(const Key('griton_fullscreen_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('fullscreen_next_button')), findsNothing);
    expect(find.byKey(const Key('fullscreen_history_button')), findsNothing);
    expect(find.byKey(const Key('fullscreen_play_pause_button')), findsOneWidget);
    expect(
      find.byKey(const Key('fullscreen_replay_audio_button')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('fullscreen_frijolito_toggle')), findsNothing);
    // Only 1 card drawn so far -> previous-cards strip stays hidden until card #2.
    expect(find.byKey(const Key('fullscreen_recent_strip')), findsNothing);
    expect(find.text('1 / 54 Called'), findsOneWidget);
    final fullscreenScaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(
      fullscreenScaffold.backgroundColor,
      equals(AppTheme.charcoalSpotlight),
    );

    await tester.fling(
      find.byKey(const Key('fullscreen_card_widget')),
      const Offset(-300, 0),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.text('2 / 54 Called'), findsOneWidget);
    // Automatic inline Recently Called visual strip now appears and opens full Called Cards sheet on tap.
    expect(find.byKey(const Key('fullscreen_recent_strip')), findsOneWidget);
    await tester.tap(find.byKey(const Key('fullscreen_recent_open_history')));
    await tester.pumpAndSettle();
    expect(find.text('Called Cards (2)'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // Close Full Screen and confirm Reshuffle resets back to 54 / 54.
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('griton_reshuffle_button')));
    await tester.pumpAndSettle();
    expect(find.text('Start a New Round?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('confirm_reshuffle_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('griton_card_back')), findsOneWidget);
    expect(find.text('54 / 54 left'), findsOneWidget);
  });

  testWidgets(
      'Tabla syncs with Gritón, flags uncalled marks, and celebrates valid ¡Lotería!',
      (WidgetTester tester) async {
    await _pumpLoteriaApp(tester);

    // Switch to Tabla tab.
    await tester.tap(find.text('Tabla'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('tabla_now_calling_bar')), findsOneWidget);
    expect(find.byKey(const Key('tabla_grid')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('tabla_grid')),
        matching: find.byType(LoteriaCardWidget),
      ),
      findsNWidgets(16),
    );

    // Mark top row before any card is called and tap ¡Lotería! -> flags uncalled marks.
    final tablaCards = tester
        .widgetList<LoteriaCardWidget>(
          find.descendant(
            of: find.byKey(const Key('tabla_grid')),
            matching: find.byType(LoteriaCardWidget),
          ),
        )
        .toList();
    final topRowIds = [for (var i = 0; i < 4; i++) tablaCards[i].cardNumber];

    for (final id in topRowIds) {
      await tester.tap(find.byKey(Key('tabla_cell_$id')));
      await tester.pump();
    }
    expect(find.text('4/16'), findsOneWidget);

    await tester.tap(find.byKey(const Key('claim_loteria_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('loteria_invalid_dialog')), findsOneWidget);
    expect(
      find.text('Marked cards not called by Gritón yet:'),
      findsOneWidget,
    );

    await tester.tap(find.text('Got It'));
    await tester.pumpAndSettle();

    // Advance Gritón via the compact Now Calling bar until all 4 top-row cards
    // are called (guaranteed within 54 draws).
    for (var draw = 0; draw < 54; draw++) {
      if (find.byKey(Key('winning_ring_${topRowIds.first}')).evaluate().isNotEmpty) {
        break;
      }
      await tester.tap(find.byKey(const Key('tabla_next_card_button')));
      await tester.pump();
    }

    // Winning cells are now subtly highlighted and ¡Lotería! succeeds with visual winning-card thumbnails.
    expect(
      find.byKey(Key('winning_ring_${topRowIds.first}')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('claim_loteria_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('loteria_win_dialog')), findsOneWidget);
    expect(find.byKey(const Key('winner_cards_thumbnails')), findsOneWidget);
  });

  testWidgets('Settings opens Decks and Appearance subpages cleanly', (
    WidgetTester tester,
  ) async {
    await _pumpLoteriaApp(tester);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('settings_decks_tile')), findsOneWidget);
    expect(find.byKey(const Key('settings_appearance_tile')), findsOneWidget);

    // Open Decks subpage: Clásica active, Restore visible, premium decks locked.
    await tester.tap(find.byKey(const Key('settings_decks_tile')));
    await tester.pumpAndSettle();
    expect(find.text('Card Artwork Decks'), findsOneWidget);
    expect(find.text('Clásica'), findsOneWidget);
    expect(find.text('Locked'), findsWidgets);
    expect(find.byKey(const Key('restore_purchases_button')), findsOneWidget);

    // Tapping a locked deck opens the read-only Deck Preview sheet without unlocking it.
    await tester.tap(find.byKey(const Key('deck_tile_dia_de_muertos')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('deck_preview_sheet_dia_de_muertos')),
      findsOneWidget,
    );
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // Tapping Restore shows clear feedback.
    await tester.tap(find.byKey(const Key('restore_purchases_button')));
    await tester.pumpAndSettle();
    expect(find.text('No previous purchases found.'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    // Open Appearance subpage: Match System switch, 5-theme 3-screen showcase, live dark-mode switching, and preview sheet.
    await tester.tap(find.byKey(const Key('settings_appearance_tile')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('appearance_match_system_switch')),
      findsOneWidget,
    );
    expect(find.text('Papel & Tinta'), findsOneWidget);
    expect(find.byKey(const Key('appearance_fan_papel_y_tinta')), findsOneWidget);
    expect(find.byKey(const Key('appearance_fan_espresso_ink')), findsOneWidget);

    // Tapping a theme card opens the 3-screen preview sheet (Gritón, Full Screen, Tabla).
    await tester.tap(find.byKey(const Key('appearance_tile_papel_y_tinta')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('appearance_preview_sheet_papel_y_tinta')),
      findsOneWidget,
    );
    expect(find.text('Gritón'), findsOneWidget);
    expect(find.text('Full Screen'), findsOneWidget);
    expect(find.text('Tabla'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // Switch live to Espresso & Ink dark theme and verify MaterialApp switches to dark brightness.
    final useEspresso = find.byKey(const Key('use_appearance_espresso_ink'));
    await tester.scrollUntilVisible(useEspresso, 250);
    await tester.ensureVisible(useEspresso);
    await tester.pumpAndSettle();
    await tester.tap(useEspresso);
    await tester.pumpAndSettle();
    final darkContext = tester.element(find.byType(Scaffold).last);
    expect(Theme.of(darkContext).brightness, equals(Brightness.dark));

    // Scroll to Bonus Heritage Themes and inspect locked preview CTA.
    final bonusHeader = find.byKey(const Key('appearance_bonus_header'));
    await tester.scrollUntilVisible(bonusHeader, 250);
    expect(bonusHeader, findsOneWidget);

    final talaveraTile =
        find.byKey(const Key('appearance_tile_talavera_daylight'));
    await tester.scrollUntilVisible(talaveraTile, 250);
    await tester.ensureVisible(talaveraTile);
    await tester.pumpAndSettle();
    await tester.tap(talaveraTile);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('appearance_unlock_decks_button')),
      findsOneWidget,
    );
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
  });

  testWidgets('renders all tabs without layout overflow on narrow phone width',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await _pumpLoteriaApp(tester);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('griton_card_back')));
    await tester.pump();
    expect(tester.takeException(), isNull);

    // Also verify Full Screen has zero overflow at narrow 360px phone width.
    await tester.tap(find.byKey(const Key('griton_fullscreen_button')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tabla'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Gritón quick audio/speed controls, TV Cast sheet, and Settings win diagrams work',
      (WidgetTester tester) async {
    await _pumpLoteriaApp(tester);

    // Quick audio mode menu switches Dicho -> Name Only right from Gritón.
    expect(find.byKey(const Key('griton_quick_audio_button')), findsOneWidget);
    await tester.tap(find.byKey(const Key('griton_quick_audio_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quick_audio_option_nameOnly')));
    await tester.pumpAndSettle();
    expect(find.text('Name Only'), findsOneWidget);

    // Quick speed menu switches 4s -> 6s right from Gritón.
    await tester.tap(find.byKey(const Key('griton_quick_speed_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quick_speed_option_6s')));
    await tester.pumpAndSettle();
    expect(find.text('6s'), findsOneWidget);

    // Open Cast & Party Play sheet and start/stop local server cleanly.
    await tester.tap(find.byKey(const Key('griton_tv_cast_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tv_cast_sheet')), findsOneWidget);
    await tester.tap(find.byKey(const Key('tv_cast_toggle_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('party_play_qr_card')), findsOneWidget);
    expect(find.byKey(const Key('party_room_code_text')), findsOneWidget);
    expect(find.byKey(const Key('host_is_playing_switch')), findsOneWidget);
    expect(find.byKey(const Key('tv_cast_url_text')), findsOneWidget);
    expect(find.text('Stop Big Screen & Party Play'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('tv_cast_toggle_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tv_cast_toggle_button')));
    await tester.pumpAndSettle();
    expect(find.text('Start Big Screen & Party Play'), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // Settings displays visual 4x4 WinPatternMiniGrid diagrams for all 5 selectable patterns.
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('win_pattern_chip_fullBoard')),
      250,
    );
    expect(find.byType(WinPatternMiniGrid), findsNWidgets(5));

    // Tabla tab exposes Print Tablas sheet with count & layout controls.
    await tester.tap(find.text('Tabla'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('print_tablas_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('print_tablas_sheet')), findsOneWidget);
    expect(find.text('6 Tablas • 3 pages'), findsOneWidget);

    await tester.tap(find.byKey(const Key('print_preset_12')));
    await tester.pumpAndSettle();
    expect(find.text('12 Tablas • 6 pages'), findsOneWidget);

    await tester.tap(find.byKey(const Key('print_layout_onePerPage')));
    await tester.pumpAndSettle();
    expect(find.text('12 Tablas • 12 pages'), findsOneWidget);
    expect(find.byKey(const Key('share_tablas_pdf_button')), findsOneWidget);
    expect(find.byKey(const Key('print_tablas_confirm_button')), findsOneWidget);
  });

  testWidgets(
      'Rapid Fire mode hides Recent cards/dicho/timer and restores previous settings when turned off',
      (WidgetTester tester) async {
    await _pumpLoteriaApp(tester);

    // Draw a card in normal mode first so Recent strip & Replay button appear.
    await tester.tap(find.byKey(const Key('griton_card_back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('griton_history_button')), findsOneWidget);
    expect(find.byKey(const Key('griton_countdown_bar')), findsOneWidget);
    expect(find.byKey(const Key('griton_replay_audio_button')), findsOneWidget);

    // Recent bottom sheet displays a 2:3 card artwork thumbnail for called cards.
    await tester.tap(find.byKey(const Key('griton_history_button')));
    await tester.pumpAndSettle();
    expect(find.text('Called Cards (1)'), findsOneWidget);
    expect(find.byType(Image), findsWidgets);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // Enable Rapid Fire directly from Gritón quick controls.
    await tester.tap(find.byKey(const Key('griton_rapid_fire_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('griton_history_button')), findsNothing);
    expect(find.byKey(const Key('griton_countdown_bar')), findsNothing);
    expect(find.byKey(const Key('griton_replay_audio_button')), findsNothing);
    expect(find.byKey(const Key('griton_rapid_fire_summary')), findsOneWidget);
    expect(
      find.byKey(const Key('griton_rapid_fire_no_history_note')),
      findsOneWidget,
    );
    expect(find.text('Play (¡Pilas!)'), findsOneWidget);

    // Fullscreen also hides Recent strip & Replay button and shows ¡PILAS! badge.
    await tester.tap(find.byKey(const Key('griton_fullscreen_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fullscreen_recent_strip')), findsNothing);
    expect(find.byKey(const Key('fullscreen_replay_audio_button')), findsNothing);
    expect(find.byKey(const Key('fullscreen_rapid_fire_badge')), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Settings switch reflects Rapid Fire state and toggles it back OFF.
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    final rapidSwitch = find.byKey(const Key('settings_rapid_fire_switch'));
    expect(rapidSwitch, findsOneWidget);
    await tester.tap(rapidSwitch);
    await tester.pumpAndSettle();

    // Returning to Gritón restores Recent strip, countdown bar, and quick pills.
    await tester.tap(find.text('Gritón'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('griton_history_button')), findsOneWidget);
    expect(find.byKey(const Key('griton_countdown_bar')), findsOneWidget);
    expect(find.byKey(const Key('griton_quick_audio_button')), findsOneWidget);
    expect(find.byKey(const Key('griton_quick_speed_button')), findsOneWidget);
  });

  testWidgets(
      'Gritón deck switcher opens quick picker & visual Decks showcase, and swipe-left draws next',
      (WidgetTester tester) async {
    await _pumpLoteriaApp(tester);

    // Swipe left on card back draws card #1.
    await tester.fling(
      find.byKey(const Key('griton_card_back')),
      const Offset(-300, 0),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('griton_active_card')), findsOneWidget);
    expect(find.text('53 / 54 left'), findsOneWidget);

    // One-tap Deck Switcher pill opens Quick Deck Picker sheet.
    await tester.tap(find.byKey(const Key('griton_deck_switcher_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('quick_deck_picker_sheet')), findsOneWidget);
    expect(find.byKey(const Key('quick_deck_option_classic')), findsOneWidget);

    // Browse All Decks navigates to visual 3-card fan Decks showcase.
    await tester.tap(find.byKey(const Key('quick_deck_browse_all_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('deck_fan_classic')), findsOneWidget);
    expect(find.byKey(const Key('deck_fan_dia_de_muertos')), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('deck_fan_regional_food')),
      300,
    );
    expect(find.byKey(const Key('deck_fan_regional_food')), findsOneWidget);
    expect(find.byKey(const Key('decks_coming_soon_header')), findsNothing);
  });

  testWidgets(
      'Tabla Now Calling opens history and mid-round Shuffle asks for confirmation',
      (WidgetTester tester) async {
    await _pumpLoteriaApp(tester);

    await tester.tap(find.text('Tabla'));
    await tester.pumpAndSettle();

    // Draw one card from the Now Calling bar.
    await tester.tap(find.byKey(const Key('tabla_next_card_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tabla_now_calling_thumb')), findsOneWidget);

    // Tapping the Now Calling bar opens Called Cards history.
    await tester.tap(find.byKey(const Key('tabla_now_calling_history_tap')));
    await tester.pumpAndSettle();
    expect(find.text('Called Cards (1)'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // Tapping Shuffle mid-round shows confirmation dialog before replacing the board.
    await tester.tap(find.byKey(const Key('shuffle_tabla_button')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('confirm_shuffle_tabla_dialog')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('confirm_shuffle_tabla_button')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('confirm_shuffle_tabla_dialog')),
      findsNothing,
    );
  });

  testWidgets(
      'Jade Oaxaca and Noche de Fiesta render cleanly with zero overflow at 360px narrow phone width',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final storage = InMemorySettingsStorage(
      initialEntitlements: <String>{
        DeckCatalog.entryFor(DeckThemeId.diaDeMuertos).entitlementId!,
      },
    );

    await tester.pumpWidget(
      LoteriaApp(
        randomSeed: 42,
        deckLoader: DeckLoader(bundle: _WorkspaceAssetBundle()),
        settingsStorage: storage,
        purchaseService: LocalPurchaseService(
          storage: storage,
          allowDebugSimulation: true,
        ),
        audioService: NoopAudioService(),
        wakelockService: const NoopWakelockService(),
        tvCastService: NoopTvCastService(),
      ),
    );
    await tester.pumpAndSettle();

    // Navigate to Settings > Appearance and verify personality badges render cleanly.
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings_appearance_tile')));
    await tester.pumpAndSettle();

    // Switch to Jade Oaxaca (Cinzel + Beveled Stone + Sharp Icons)
    final jadeBtn = find.byKey(const Key('use_appearance_jade_oaxaca'));
    await tester.scrollUntilVisible(jadeBtn, 260);
    await tester.ensureVisible(jadeBtn);
    await tester.pumpAndSettle();
    await tester.tap(jadeBtn);
    await tester.pumpAndSettle();

    // Verify Jade Oaxaca theme personality is active
    final jadeCtx = tester.element(find.byType(Scaffold).last);
    final jadeColors = LoteriaThemeColors.of(jadeCtx);
    expect(jadeColors.displayFontFamily, equals('Cinzel'));
    expect(jadeColors.shapeStyle, equals(ThemeShapeStyle.carvedStoneBevel));
    expect(jadeColors.buttonShape(), isA<BeveledRectangleBorder>());

    // Back to Shell and verify Gritón, Full Screen, and Tabla at 360px width
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gritón'));
    await tester.pumpAndSettle();

    // Draw 2 cards so active card + Recent strip + Full Screen recent strip all render
    await tester.tap(find.byKey(const Key('griton_card_back')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('griton_active_card')));
    await tester.pumpAndSettle();

    // Open Full Screen Gritón under Jade Oaxaca
    await tester.tap(find.byKey(const Key('griton_fullscreen_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fullscreen_recent_strip')), findsOneWidget);
    expect(
      find.byKey(const Key('fullscreen_play_pause_button')),
      findsOneWidget,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Verify Tabla tab under Jade Oaxaca
    await tester.tap(find.text('Tabla'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tabla_grid')), findsOneWidget);

    // Switch to Noche de Fiesta (Fredoka + Plush Fiesta Pills + Rounded Icons)
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings_appearance_tile')));
    await tester.pumpAndSettle();
    final fiestaBtn = find.byKey(const Key('use_appearance_noche_de_fiesta'));
    await tester.scrollUntilVisible(fiestaBtn, 260);
    await tester.ensureVisible(fiestaBtn);
    await tester.pumpAndSettle();
    await tester.tap(fiestaBtn);
    await tester.pumpAndSettle();

    final fiestaCtx = tester.element(find.byType(Scaffold).last);
    final fiestaColors = LoteriaThemeColors.of(fiestaCtx);
    expect(fiestaColors.displayFontFamily, equals('Fredoka'));
    expect(fiestaColors.shapeStyle, equals(ThemeShapeStyle.fiestaPill));
    expect(fiestaColors.buttonShape(), isA<PapelPicadoBorder>());
    expect(fiestaColors.festivePalette.length, equals(6));

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gritón'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('griton_active_card')), findsOneWidget);

    // Switch to Talavera Daylight (EB Garamond + Glazed Ceramic Tiles)
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings_appearance_tile')));
    await tester.pumpAndSettle();
    final talaveraBtn = find.byKey(const Key('use_appearance_talavera_daylight'));
    await tester.scrollUntilVisible(talaveraBtn, 260);
    await tester.ensureVisible(talaveraBtn);
    await tester.pumpAndSettle();
    await tester.tap(talaveraBtn);
    await tester.pumpAndSettle();

    final talaveraCtx = tester.element(find.byType(Scaffold).last);
    final talaveraColors = LoteriaThemeColors.of(talaveraCtx);
    expect(talaveraColors.displayFontFamily, equals('EBGaramond'));
    expect(talaveraColors.buttonShape(), isA<TalaveraTileBorder>());

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tabla'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tabla_grid')), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'First-launch interactive onboarding tour runs hands-on Gritón & Tabla demos and persists completion',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final storage = InMemorySettingsStorage(initialHasSeenOnboarding: false);

    await tester.pumpWidget(
      LoteriaApp(
        deckLoader: DeckLoader(bundle: _WorkspaceAssetBundle()),
        settingsStorage: storage,
        audioService: NoopAudioService(),
        wakelockService: const NoopWakelockService(),
        tvCastService: NoopTvCastService(),
        randomSeed: 7,
      ),
    );
    await tester.pumpAndSettle();

    // Auto-opens on first launch.
    expect(find.byKey(const Key('onboarding_tour_page')), findsOneWidget);
    expect(find.text('Welcome to Loteria MX'), findsOneWidget);

    // Slide 2: Hands-on Gritón tap-to-deal micro-demo.
    await tester.tap(find.byKey(const Key('onboarding_next_button')));
    await tester.pumpAndSettle();
    expect(find.text('Meet El Gritón (Caller)'), findsOneWidget);
    expect(find.text('Try it: Tap or swipe left to deal!'), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding_demo_card')));
    await tester.pumpAndSettle();
    expect(
      find.text('Nice! Tap or swipe again for the next card.'),
      findsOneWidget,
    );

    // Slide 3: Hands-on Tabla win micro-demo.
    await tester.tap(find.byKey(const Key('onboarding_next_button')));
    await tester.pumpAndSettle();
    expect(find.text('Mark Your Tabla & Win'), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding_demo_win_cell')));
    await tester.pumpAndSettle();
    expect(find.text('¡Lotería! Winning Línea verified ✓'), findsOneWidget);

    // Slide 4 -> Slide 5 -> Finish.
    await tester.tap(find.byKey(const Key('onboarding_next_button')));
    await tester.pumpAndSettle();
    expect(find.text('Play Together Anywhere'), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding_next_button')));
    await tester.pumpAndSettle();
    expect(find.text('Make Every Round Yours'), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding_finish_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('onboarding_tour_page')), findsNothing);
    expect(await storage.loadHasSeenOnboarding(), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Settings opens How to Play reference page and replays tour',
      (WidgetTester tester) async {
    await _pumpLoteriaApp(tester);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    final howToTile = find.byKey(const Key('settings_how_to_play_tile'));
    await tester.scrollUntilVisible(
      howToTile,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(howToTile);
    await tester.pumpAndSettle();
    await tester.tap(howToTile);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('how_to_play_page')), findsOneWidget);
    expect(find.text('Interactive Walkthrough'), findsOneWidget);
    expect(find.text('HOW A ROUND WORKS'), findsOneWidget);

    await tester.tap(find.byKey(const Key('replay_onboarding_tour_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('onboarding_tour_page')), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding_skip_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('onboarding_tour_page')), findsNothing);
    expect(find.byKey(const Key('how_to_play_page')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'LoteriaCardWidget disables softWrap on card banner so multi-word titles like La Maceta never clip',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 248,
              child: LoteriaCardWidget(
                cardNumber: 52,
                title: 'La Maceta',
                imagePath: 'assets/decks/classic/52.webp',
                themeStyle: DeckThemeStyle.classic,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final bannerText = tester.widget<Text>(find.text('LA MACETA'));
    expect(bannerText.textAlign, equals(TextAlign.start));
    expect(bannerText.maxLines, isNull);
    expect(bannerText.softWrap, isFalse);
    expect(bannerText.overflow, equals(TextOverflow.visible));
    expect(bannerText.textScaler, equals(TextScaler.noScaling));
    expect(tester.takeException(), isNull);
  });
}
