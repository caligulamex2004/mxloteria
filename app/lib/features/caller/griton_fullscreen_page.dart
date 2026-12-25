import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/game_controller.dart';
import '../../models/game_settings.dart';
import '../../services/tv_cast_server.dart';
import '../../theme/app_theme.dart';
import '../../widgets/loteria_card_widget.dart';
import 'called_history_sheet.dart';
import 'griton_card_back.dart';
import 'tv_cast_sheet.dart';

/// Distraction-free full-screen Gritón calling view on a neutral **Warm
/// Charcoal Spotlight (`#181512`)** so the active card glows across a room.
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        final card = controller.currentCard;
        final isRapidFire = controller.isRapidFire;
        final paddedId = card?.id.toString().padLeft(2, '0');

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: AppTheme.charcoalSpotlight,
            appBar: AppBar(
              backgroundColor: AppTheme.charcoalSpotlight,
              foregroundColor: AppTheme.alabasterCanvas,
              shape: const Border(),
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      '${controller.drawnCount} / ${controller.totalCards} Called',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: null,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.alabasterCanvas,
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
                      decoration: BoxDecoration(
                        color: AppTheme.vermilion,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.bolt,
                            size: 13,
                            color: AppTheme.paperWhite,
                          ),
                          SizedBox(width: 2),
                          Text(
                            '¡PILAS!',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                              color: AppTheme.paperWhite,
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
                          ? Icons.present_to_all
                          : Icons.present_to_all_outlined,
                      color: castStatus.isRunning ? AppTheme.vermilion : null,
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
                              backgroundColor: AppTheme.ochreGold,
                              textColor: AppTheme.deepInk,
                              child: icon,
                            )
                          : icon,
                    );
                  },
                ),
                if (!isRapidFire)
                  IconButton(
                    key: const Key('fullscreen_history_button'),
                    tooltip: 'Called Cards History',
                    onPressed: controller.drawnCards.isEmpty
                        ? null
                        : () => showCalledHistorySheet(
                              context,
                              drawnCards: controller.drawnCards,
                              themeStyle: controller.deckStyle,
                              fallbackImagePathForCard:
                                  controller.fallbackImagePathForCard,
                            ),
                    icon: const Icon(Icons.history),
                  ),
                IconButton(
                  key: const Key('fullscreen_reshuffle_button'),
                  tooltip: 'New Round',
                  onPressed: () => _handleReshuffle(context),
                  icon: const Icon(Icons.refresh),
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
                    const SizedBox(height: 12),
                    // Sleek floating dark-glass theater dock
                    Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: AppTheme.charcoalSurface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppTheme.alabasterCanvas.withValues(alpha: 0.12),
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
                                  ? const LinearProgressIndicator(
                                      minHeight: 3.5,
                                      backgroundColor: AppTheme.charcoalSurface,
                                      color: AppTheme.vermilion,
                                    )
                                  : ColoredBox(
                                      color: AppTheme.vermilion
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
                                  backgroundColor: AppTheme.charcoalSpotlight,
                                  color: AppTheme.vermilion,
                                );
                              },
                            ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 10, 12, 11),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        card != null
                                            ? '#$paddedId — ${card.name}'
                                            : controller.isAutoPlaying
                                                ? '¡Corre y se va corriendo!'
                                                : 'Ready to Call',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTheme.displaySerif(
                                          context,
                                          fontSize: 20,
                                          color: AppTheme.alabasterCanvas,
                                        ),
                                      ),
                                    ),
                                    if (card != null &&
                                        !isRapidFire &&
                                        controller.effectiveAudioMode !=
                                            AudioMode.mute) ...[
                                      const SizedBox(width: 2),
                                      IconButton(
                                        key: const Key(
                                          'fullscreen_replay_audio_button',
                                        ),
                                        tooltip: 'Replay Call',
                                        padding: EdgeInsets.zero,
                                        constraints:
                                            const BoxConstraints.tightFor(
                                          width: 36,
                                          height: 36,
                                        ),
                                        visualDensity: VisualDensity.compact,
                                        color: AppTheme.alabasterCanvas,
                                        onPressed: () {
                                          HapticFeedback.selectionClick();
                                          controller.replayCurrentCardAudio();
                                        },
                                        icon: const Icon(
                                          Icons.volume_up_outlined,
                                          size: 20,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(width: 6),
                                    FilledButton.icon(
                                      key: const Key(
                                        'fullscreen_play_pause_button',
                                      ),
                                      style: FilledButton.styleFrom(
                                        minimumSize: const Size(0, 40),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                        ),
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                        visualDensity: VisualDensity.compact,
                                        backgroundColor:
                                            controller.isAutoPlaying
                                                ? AppTheme.charcoalSpotlight
                                                : AppTheme.vermilion,
                                        foregroundColor: AppTheme.paperWhite,
                                        side: controller.isAutoPlaying
                                            ? BorderSide(
                                                color: AppTheme.alabasterCanvas
                                                    .withValues(alpha: 0.24),
                                              )
                                            : BorderSide.none,
                                      ),
                                      onPressed: controller.isDeckExhausted
                                          ? () => _handleReshuffle(context)
                                          : _toggleAutoPlayWithHaptics,
                                      icon: Icon(
                                        controller.isDeckExhausted
                                            ? Icons.refresh
                                            : controller.isAutoPlaying
                                                ? Icons.pause
                                                : Icons.play_arrow,
                                        size: 19,
                                      ),
                                      label: Text(
                                        controller.isDeckExhausted
                                            ? 'New Round'
                                            : controller.isAutoPlaying
                                                ? 'Pause'
                                                : isRapidFire
                                                    ? 'Play (¡Pilas!)'
                                                    : 'Auto Play',
                                      ),
                                    ),
                                  ],
                                ),
                                if (card != null && !isRapidFire) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    card.dicho,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          fontStyle: FontStyle.italic,
                                          color: AppTheme.charcoalMutedText,
                                        ),
                                  ),
                                ] else if (card == null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    controller.isAutoPlaying
                                        ? 'Starting the round…'
                                        : 'Tap or swipe card to draw (${controller.remainingCount} left)',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: AppTheme.charcoalMutedText,
                                        ),
                                  ),
                                ],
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
