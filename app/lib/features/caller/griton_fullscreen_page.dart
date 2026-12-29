import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/game_controller.dart';
import '../../models/game_settings.dart';
import '../../models/loteria_card.dart';
import '../../services/tv_cast_server.dart';
import '../../theme/app_theme.dart';
import '../../widgets/loteria_card_widget.dart';
import 'called_history_sheet.dart';
import 'griton_card_back.dart';
import 'tv_cast_sheet.dart';

/// Distraction-free full-screen Gritón calling view on each theme's tailored
/// dark theater spotlight so the active card glows across a room.
///
/// Features:
/// - Tap or swipe-left on the hero card to draw the next card
/// - Automatic horizontal visual thumbnail strip of previously called cards
///   (tap any thumbnail to open full Called History; hidden in ¡Ponte las pilas!)
/// - Extra-large 54px tactile **Auto Play / Pause** and **Replay** buttons
///   designed for comfortable tapping by players of all ages
class GritonFullscreenPage extends StatefulWidget {
  const GritonFullscreenPage({
    super.key,
    required this.controller,
  });

  final GameController controller;

  @override
  State<GritonFullscreenPage> createState() => _GritonFullscreenPageState();
}

class _GritonFullscreenPageState extends State<GritonFullscreenPage> {
  GameController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    controller.setFullscreenSpotlightActive(true);
  }

  @override
  void dispose() {
    controller.setFullscreenSpotlightActive(false);
    super.dispose();
  }

  void _drawWithHaptics() {
    HapticFeedback.lightImpact();
    controller.drawNext();
  }

  void _toggleAutoPlayWithHaptics() {
    HapticFeedback.selectionClick();
    controller.toggleAutoPlay();
  }

  Future<void> _handleReshuffle(BuildContext context) async {
    if (!controller.isRoundInProgress) {
      HapticFeedback.selectionClick();
      controller.reshuffleRound();
      return;
    }
    final confirmed = await confirmReshuffleDialog(context);
    if (confirmed) {
      HapticFeedback.mediumImpact();
      controller.reshuffleRound();
    }
  }

  void _openHistorySheet(BuildContext context) {
    if (controller.isRapidFire || controller.drawnCards.isEmpty) {
      return;
    }
    HapticFeedback.selectionClick();
    showCalledHistorySheet(
      context,
      drawnCards: controller.drawnCards,
      themeStyle: controller.deckStyle,
      fallbackImagePathForCard: controller.fallbackImagePathForCard,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        final card = controller.currentCard;
        final isRapidFire = controller.isRapidFire;
        final paddedId = card?.id.toString().padLeft(2, '0');
        final themeColors = LoteriaThemeColors.of(context);
        final icons = themeColors.icons;
        // Previously called cards only (excludes the giant active card on screen).
        final previousCards = controller.drawnCards.length > 1
            ? controller.drawnCards.reversed.skip(1).toList(growable: false)
            : const <LoteriaCard>[];
        final showReplayButton =
            !isRapidFire && controller.effectiveAudioMode != AudioMode.mute;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: themeColors.spotlightBg,
            appBar: AppBar(
              backgroundColor: themeColors.spotlightBg,
              foregroundColor: themeColors.spotlightInk,
              shape: const Border(),
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      '${controller.drawnCount} / ${controller.totalCards} Called',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: null,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: themeColors.spotlightInk,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                  if (isRapidFire) ...[
                    const SizedBox(width: 8),
                    Container(
                      key: const Key('fullscreen_rapid_fire_badge'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: ShapeDecoration(
                        color: themeColors.festiveSlot(
                          3,
                          fallback: themeColors.accent,
                        ),
                        shape: themeColors.pillShape(),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            icons.rapidFire,
                            size: 13,
                            color: themeColors.hasFestivePalette
                                ? const Color(0xFF1D0802)
                                : themeColors.onAccent,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '¡PILAS!',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                              color: themeColors.hasFestivePalette
                                  ? const Color(0xFF1D0802)
                                  : themeColors.onAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                ValueListenableBuilder<TvCastStatus>(
                  valueListenable: controller.tvCastStatus,
                  builder: (BuildContext context, TvCastStatus castStatus, _) {
                    final icon = Icon(
                      castStatus.isRunning
                          ? icons.bigScreenActive
                          : icons.bigScreen,
                      color: castStatus.isRunning ? themeColors.accent : null,
                    );
                    return IconButton(
                      key: const Key('fullscreen_tv_cast_button'),
                      tooltip: castStatus.isRunning
                          ? 'Big Screen & Party Play Live'
                          : 'Big Screen & Party Play',
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        showTvCastSheet(context, controller: controller);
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
                  key: const Key('fullscreen_reshuffle_button'),
                  tooltip: 'New Round',
                  onPressed: () => _handleReshuffle(context),
                  icon: Icon(icons.refresh),
                ),
              ],
            ),
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Maximized spotlight card stage: tap or swipe-left to draw
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onHorizontalDragEnd: (DragEndDetails details) {
                          if ((details.primaryVelocity ?? 0) < -250 &&
                              controller.hasNextCard) {
                            _drawWithHaptics();
                          }
                        },
                        child: Center(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            transitionBuilder:
                                (Widget child, Animation<double> animation) {
                              final slide = Tween<Offset>(
                                begin: const Offset(0, 0.035),
                                end: Offset.zero,
                              ).animate(animation);
                              return FadeTransition(
                                opacity: animation,
                                child: SlideTransition(
                                  position: slide,
                                  child: child,
                                ),
                              );
                            },
                            child: card == null
                                ? GritonCardBack(
                                    key: const Key('fullscreen_card_back'),
                                    deckName: controller.deck.name,
                                    deckStyle: controller.deckStyle,
                                    totalCards: controller.totalCards,
                                    onTap: controller.hasNextCard
                                        ? _drawWithHaptics
                                        : null,
                                  )
                                : KeyedSubtree(
                                    key: ValueKey<int>(card.id),
                                    child: LoteriaCardWidget(
                                      key: const Key('fullscreen_card_widget'),
                                      cardNumber: card.id,
                                      title: card.name,
                                      imagePath: card.imagePath,
                                      fallbackImagePath: controller
                                          .fallbackImagePathForCard(card.id),
                                      themeStyle: controller.deckStyle,
                                      onTap: controller.hasNextCard
                                          ? _drawWithHaptics
                                          : null,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                    // Automatic visual Recently Called thumbnail strip (hidden before card #2 & in ¡Ponte las pilas!)
                    if (!isRapidFire && previousCards.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _FullscreenRecentStrip(
                        previousCards: previousCards,
                        controller: controller,
                        themeColors: themeColors,
                        onOpenHistory: () => _openHistorySheet(context),
                      ),
                    ],
                    const SizedBox(height: 10),
                    // Floating dark-glass theater dock with big 54px tactile buttons
                    Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: ShapeDecoration(
                        color: themeColors.spotlightSurface,
                        shape: themeColors.cardShape(
                          borderColor: themeColors.shapeStyle ==
                                  ThemeShapeStyle.carvedStoneBevel
                              ? themeColors.secondaryAccent
                                  .withValues(alpha: 0.68)
                              : themeColors.spotlightInk
                                  .withValues(alpha: 0.16),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isRapidFire)
                            SizedBox(
                              height: 3.5,
                              child: controller.isAutoPlaying
                                  ? LinearProgressIndicator(
                                      minHeight: 3.5,
                                      backgroundColor:
                                          themeColors.spotlightSurface,
                                      color: themeColors.accent,
                                    )
                                  : ColoredBox(
                                      color: themeColors.accent
                                          .withValues(alpha: 0.25),
                                    ),
                            )
                          else
                            ValueListenableBuilder<double>(
                              valueListenable: controller.autoDrawProgress,
                              builder:
                                  (BuildContext context, double progress, _) {
                                return LinearProgressIndicator(
                                  value:
                                      controller.isAutoPlaying ? progress : 0.0,
                                  minHeight: 3.5,
                                  backgroundColor: themeColors.spotlightBg,
                                  color: themeColors.accent,
                                );
                              },
                            ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 11, 14, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  card != null
                                      ? '#$paddedId — ${card.name}'
                                      : controller.isAutoPlaying
                                          ? '¡Corre y se va corriendo!'
                                          : 'Ready to Call',
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.displaySerif(
                                    context,
                                    fontSize: 21,
                                    color: themeColors.spotlightInk,
                                  ),
                                ),
                                if (card != null && !isRapidFire) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    card.dicho,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          fontStyle: FontStyle.italic,
                                          color: themeColors.spotlightMutedInk,
                                        ),
                                  ),
                                ] else if (card == null) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    controller.isAutoPlaying
                                        ? 'Starting the round…'
                                        : 'Tap or swipe card to draw (${controller.remainingCount} left)',
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: themeColors.spotlightMutedInk,
                                        ),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      flex: 2,
                                      child: FilledButton.icon(
                                        key: const Key(
                                          'fullscreen_play_pause_button',
                                        ),
                                        style: FilledButton.styleFrom(
                                          minimumSize: const Size(0, 54),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                          ),
                                          shape: themeColors.buttonShape(
                                            side: controller.isAutoPlaying
                                                ? BorderSide(
                                                    color: (themeColors
                                                                .shapeStyle ==
                                                            ThemeShapeStyle
                                                                .carvedStoneBevel
                                                        ? themeColors
                                                            .secondaryAccent
                                                        : themeColors
                                                            .spotlightInk)
                                                        .withValues(
                                                            alpha: themeColors
                                                                        .shapeStyle ==
                                                                    ThemeShapeStyle
                                                                        .carvedStoneBevel
                                                                ? 0.78
                                                                : 0.28),
                                                    width: 1.5,
                                                  )
                                                : themeColors.shapeStyle ==
                                                        ThemeShapeStyle
                                                            .carvedStoneBevel
                                                    ? BorderSide(
                                                        color: themeColors
                                                            .secondaryAccent
                                                            .withValues(
                                                                alpha: 0.85),
                                                        width: 1.5,
                                                      )
                                                    : BorderSide.none,
                                          ),
                                          backgroundColor:
                                              controller.isDeckExhausted &&
                                                      themeColors
                                                          .hasFestivePalette
                                                  ? themeColors.festiveSlot(
                                                      5,
                                                      fallback:
                                                          themeColors.accent,
                                                    )
                                                  : controller.isAutoPlaying
                                                      ? themeColors.spotlightBg
                                                      : themeColors.accent,
                                          foregroundColor:
                                              controller.isDeckExhausted &&
                                                      themeColors
                                                          .hasFestivePalette
                                                  ? const Color(0xFF071B12)
                                                  : controller.isAutoPlaying
                                                      ? themeColors.spotlightInk
                                                      : themeColors.onAccent,
                                          textStyle: TextStyle(
                                            fontFamily:
                                                themeColors.displayFontFamily,
                                            fontFamilyFallback:
                                                AppTheme.displaySerifFallback,
                                            fontSize: themeColors.shapeStyle ==
                                                    ThemeShapeStyle
                                                        .carvedStoneBevel
                                                ? 15.5
                                                : 17,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        onPressed: controller.isDeckExhausted
                                            ? () => _handleReshuffle(context)
                                            : _toggleAutoPlayWithHaptics,
                                        icon: Icon(
                                          controller.isDeckExhausted
                                              ? icons.refresh
                                              : controller.isAutoPlaying
                                                  ? icons.pause
                                                  : icons.play,
                                          size: 24,
                                        ),
                                        label: Text(
                                          controller.isDeckExhausted
                                              ? 'New Round'
                                              : controller.isAutoPlaying
                                                  ? 'Pause'
                                                  : isRapidFire
                                                      ? 'Play (¡Pilas!)'
                                                      : 'Auto Play',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                    if (showReplayButton) ...[
                                      const SizedBox(width: 10),
                                      Expanded(
                                        flex: 1,
                                        child: OutlinedButton.icon(
                                          key: const Key(
                                            'fullscreen_replay_audio_button',
                                          ),
                                          style: OutlinedButton.styleFrom(
                                            minimumSize: const Size(0, 54),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                            ),
                                            shape: themeColors.buttonShape(
                                              side: BorderSide(
                                                color: (themeColors
                                                            .hasFestivePalette
                                                        ? themeColors
                                                            .festiveSlot(
                                                            2,
                                                            fallback:
                                                                themeColors
                                                                    .spotlightInk,
                                                          )
                                                        : themeColors
                                                                    .shapeStyle ==
                                                                ThemeShapeStyle
                                                                    .carvedStoneBevel
                                                            ? themeColors
                                                                .secondaryAccent
                                                            : themeColors
                                                                .spotlightInk)
                                                    .withValues(
                                                  alpha: card == null
                                                      ? 0.26
                                                      : themeColors
                                                                  .hasFestivePalette ||
                                                              themeColors
                                                                      .shapeStyle ==
                                                                  ThemeShapeStyle
                                                                      .carvedStoneBevel
                                                          ? 0.78
                                                          : 0.32,
                                                ),
                                                width: 1.4,
                                              ),
                                            ),
                                            foregroundColor: themeColors
                                                    .hasFestivePalette
                                                ? themeColors.festiveSlot(
                                                    2,
                                                    fallback: themeColors
                                                        .spotlightInk,
                                                  )
                                                : themeColors.spotlightInk,
                                            disabledForegroundColor: themeColors
                                                .spotlightInk
                                                .withValues(alpha: 0.35),
                                            side: BorderSide(
                                              color: (themeColors
                                                          .hasFestivePalette
                                                      ? themeColors.festiveSlot(
                                                          2,
                                                          fallback: themeColors
                                                              .spotlightInk,
                                                        )
                                                      : themeColors
                                                                  .shapeStyle ==
                                                              ThemeShapeStyle
                                                                  .carvedStoneBevel
                                                          ? themeColors
                                                              .secondaryAccent
                                                          : themeColors
                                                              .spotlightInk)
                                                  .withValues(
                                                alpha: card == null
                                                    ? 0.26
                                                    : themeColors
                                                                .hasFestivePalette ||
                                                            themeColors
                                                                    .shapeStyle ==
                                                                ThemeShapeStyle
                                                                    .carvedStoneBevel
                                                        ? 0.78
                                                        : 0.32,
                                              ),
                                              width: 1.4,
                                            ),
                                            textStyle: TextStyle(
                                              fontFamily:
                                                  themeColors.displayFontFamily,
                                              fontFamilyFallback:
                                                  AppTheme.displaySerifFallback,
                                              fontSize: themeColors
                                                          .shapeStyle ==
                                                      ThemeShapeStyle
                                                          .carvedStoneBevel
                                                  ? 13.0
                                                  : 14.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          onPressed: card == null
                                              ? null
                                              : () {
                                                  HapticFeedback
                                                      .selectionClick();
                                                  controller
                                                      .replayCurrentCardAudio();
                                                },
                                          icon: Icon(
                                            icons.replayAudio,
                                            size: 20,
                                          ),
                                          label: const Text(
                                            'Replay',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FullscreenRecentStrip extends StatelessWidget {
  const _FullscreenRecentStrip({
    required this.previousCards,
    required this.controller,
    required this.themeColors,
    required this.onOpenHistory,
  });

  final List<LoteriaCard> previousCards;
  final GameController controller;
  final LoteriaThemeColors themeColors;
  final VoidCallback onOpenHistory;

  @override
  Widget build(BuildContext context) {
    final deckStyle = controller.deckStyle;

    return SizedBox(
      key: const Key('fullscreen_recent_strip'),
      height: 58,
      child: Row(
        children: [
          Material(
            color: themeColors.spotlightSurface,
            shape: themeColors.pillShape(
              borderColor: themeColors.hasFestivePalette
                  ? themeColors
                      .festiveSlot(1, fallback: themeColors.spotlightInk)
                      .withValues(alpha: 0.65)
                  : themeColors.shapeStyle == ThemeShapeStyle.carvedStoneBevel
                      ? themeColors.secondaryAccent.withValues(alpha: 0.72)
                      : themeColors.spotlightInk.withValues(alpha: 0.16),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: const Key('fullscreen_recent_open_history'),
              customBorder: themeColors.pillShape(),
              onTap: onOpenHistory,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      themeColors.icons.history,
                      size: 17,
                      color: themeColors.hasFestivePalette
                          ? themeColors.festiveSlot(
                              1,
                              fallback: themeColors.spotlightInk,
                            )
                          : themeColors.shapeStyle ==
                                  ThemeShapeStyle.carvedStoneBevel
                              ? themeColors.secondaryAccent
                              : themeColors.spotlightInk,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Recent',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: themeColors.spotlightMutedInk,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: previousCards.length,
              separatorBuilder: (_, _) => const SizedBox(width: 7),
              itemBuilder: (BuildContext context, int index) {
                final prev = previousCards[index];
                final padded = prev.id.toString().padLeft(2, '0');
                return GestureDetector(
                  key: Key('fullscreen_recent_thumb_${prev.id}'),
                  onTap: onOpenHistory,
                  child: Container(
                    width: 38,
                    height: 57,
                    decoration: BoxDecoration(
                      color: deckStyle.backgroundColor,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: index == 0
                            ? themeColors.secondaryAccent
                            : deckStyle.outerBorderColor,
                        width: index == 0 ? 1.8 : 1.2,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4.5),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            prev.imagePath,
                            fit: BoxFit.cover,
                            cacheWidth: 110,
                            errorBuilder: (_, _, _) {
                              final fallback =
                                  controller.fallbackImagePathForCard(prev.id);
                              if (fallback != null &&
                                  fallback != prev.imagePath) {
                                return Image.asset(
                                  fallback,
                                  fit: BoxFit.cover,
                                  cacheWidth: 110,
                                  errorBuilder: (_, _, _) => Center(
                                    child: Text(
                                      padded,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: deckStyle.outerBorderColor,
                                      ),
                                    ),
                                  ),
                                );
                              }
                              return Center(
                                child: Text(
                                  padded,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: deckStyle.outerBorderColor,
                                  ),
                                ),
                              );
                            },
                          ),
                          Positioned(
                            top: 2,
                            left: 2,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: deckStyle.badgeBackgroundColor
                                    .withValues(alpha: 0.9),
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: Text(
                                padded,
                                style: TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.w900,
                                  color: deckStyle.badgeTextColor,
                                  fontFeatures: AppTheme.tabularFigures,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
