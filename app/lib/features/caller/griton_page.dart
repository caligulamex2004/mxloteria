import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/game_controller.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/loteria_card_widget.dart';
import 'called_history_sheet.dart';
import 'griton_card_back.dart';
import 'griton_fullscreen_page.dart';

/// Main **Gritón** (caller) tab with manual draw, Play/Pause auto-draw timer,
/// subtle 220ms card transitions, haptics, recent cards strip, and full-screen
/// charcoal spotlight mode.
class GritonPage extends StatelessWidget {
  const GritonPage({
    super.key,
    required this.controller,
  });

  final GameController controller;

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

  void _openFullscreen(BuildContext context) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) =>
            GritonFullscreenPage(controller: controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        final card = controller.currentCard;
        final colorScheme = Theme.of(context).colorScheme;
        final recentCards = controller.drawnCards.reversed.toList();

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Compact status header row
              Row(
                children: [
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      '${controller.remainingCount} / ${controller.totalCards} left',
                      style: const TextStyle(
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Chip(
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          controller.activeDeckTheme.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('griton_fullscreen_button'),
                    tooltip: 'Full Screen',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _openFullscreen(context),
                    icon: const Icon(Icons.fullscreen),
                  ),
                  IconButton(
                    key: const Key('griton_reshuffle_button'),
                    tooltip: 'New Round',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _handleReshuffle(context),
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Main spotlight card area with subtle 220ms draw transition
              Expanded(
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
                        child: SlideTransition(position: slide, child: child),
                      );
                    },
                    child: card == null
                        ? GritonCardBack(
                            key: const Key('griton_card_back'),
                            deckName: controller.deck.name,
                            deckStyle: controller.deckStyle,
                            totalCards: controller.totalCards,
                            onTap: controller.hasNextCard
                                ? _drawWithHaptics
                                : null,
                          )
                        : Container(
                            key: ValueKey<int>(card.id),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.deepInk
                                      .withValues(alpha: 0.14),
                                  blurRadius: 24,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: LoteriaCardWidget(
                              key: const Key('griton_active_card'),
                              cardNumber: card.id,
                              title: card.name,
                              imagePath: card.imagePath,
                              fallbackImagePath:
                                  controller.fallbackImagePathForCard(card.id),
                              themeStyle: controller.deckStyle,
                              onTap: controller.hasNextCard
                                  ? _drawWithHaptics
                                  : null,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Auto-draw countdown progress bar
              ValueListenableBuilder<double>(
                valueListenable: controller.autoDrawProgress,
                builder: (BuildContext context, double progress, _) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      key: const Key('griton_countdown_bar'),
                      value: controller.isAutoPlaying ? progress : 0.0,
                      minHeight: 3.5,
                      backgroundColor: AppTheme.linenMat,
                      color: AppTheme.vermilion,
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              // Card caption + controls card
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (card != null) ...[
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '#${card.id.toString().padLeft(2, '0')} — ${card.name}',
                                style: AppTheme.displaySerif(
                                  context,
                                  fontSize: 19,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (controller.settings.audioMode !=
                                AudioMode.mute)
                              IconButton(
                                key: const Key('griton_replay_audio_button'),
                                tooltip: 'Replay Call',
                                visualDensity: VisualDensity.compact,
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
                        ),
                        const SizedBox(height: 3),
                        Text(
                          card.dicho,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                fontStyle: FontStyle.italic,
                                color: colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ] else ...[
                        Text(
                          controller.isAutoPlaying
                              ? '¡Corre y se va corriendo!'
                              : 'Ready to Call',
                          style: AppTheme.displaySerif(
                            context,
                            fontSize: 19,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          controller.isAutoPlaying
                              ? 'Starting the round…'
                              : 'Tap Next or Play to draw the first card.',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.tonalIcon(
                              key: const Key('griton_play_pause_button'),
                              onPressed: controller.isDeckExhausted
                                  ? null
                                  : _toggleAutoPlayWithHaptics,
                              icon: Icon(
                                controller.isAutoPlaying
                                    ? Icons.pause
                                    : Icons.play_arrow,
                                size: 20,
                              ),
                              label: Text(
                                controller.isAutoPlaying
                                    ? 'Pause'
                                    : 'Play (${controller.settings.drawInterval.inSeconds}s)',
                                style: const TextStyle(
                                  fontFeatures: AppTheme.tabularFigures,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.icon(
                              key: const Key('griton_next_button'),
                              onPressed: controller.hasNextCard
                                  ? _drawWithHaptics
                                  : () => _handleReshuffle(context),
                              icon: Icon(
                                controller.hasNextCard
                                    ? Icons.skip_next
                                    : Icons.refresh,
                                size: 20,
                              ),
                              label: Text(
                                controller.hasNextCard ? 'Next' : 'New Round',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Recent called cards strip
              _RecentCardsStrip(
                recentCards: recentCards,
                onViewAll: recentCards.isEmpty
                    ? null
                    : () => showCalledHistorySheet(
                          context,
                          drawnCards: controller.drawnCards,
                        ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RecentCardsStrip extends StatelessWidget {
  const _RecentCardsStrip({
    required this.recentCards,
    required this.onViewAll,
  });

  final List<LoteriaCard> recentCards;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          InkWell(
            key: const Key('griton_history_button'),
            onTap: onViewAll,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.history,
                    size: 16,
                    color: onViewAll == null
                        ? colorScheme.onSurfaceVariant.withValues(alpha: 0.45)
                        : colorScheme.primary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Recent',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: onViewAll == null
                              ? colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.45)
                              : colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: recentCards.isEmpty
                ? Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'No cards called yet',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                  )
                : ListView.separated(
                    key: const Key('griton_recent_list'),
                    scrollDirection: Axis.horizontal,
                    itemCount: recentCards.length.clamp(0, 12),
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (BuildContext context, int index) {
                      final item = recentCards[index];
                      return ActionChip(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        label: Text(
                          '#${item.id.toString().padLeft(2, '0')} ${item.name}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                        onPressed: onViewAll,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
