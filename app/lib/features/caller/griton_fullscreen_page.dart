import 'package:flutter/material.dart';

import '../../core/game_controller.dart';
import '../../widgets/loteria_card_widget.dart';
import 'called_history_sheet.dart';
import 'griton_card_back.dart';

/// Distraction-free full-screen Gritón calling view synced live to
/// [GameController]. Tap the card or press **Next** to advance.
class GritonFullscreenPage extends StatelessWidget {
  const GritonFullscreenPage({
    super.key,
    required this.controller,
  });

  final GameController controller;

  Future<void> _handleReshuffle(BuildContext context) async {
    if (!controller.isRoundInProgress) {
      controller.reshuffleRound();
      return;
    }
    final confirmed = await confirmReshuffleDialog(context);
    if (confirmed) {
      controller.reshuffleRound();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        final card = controller.currentCard;
        final colorScheme = Theme.of(context).colorScheme;
        final paddedId = card?.id.toString().padLeft(2, '0');

        return Scaffold(
          backgroundColor: colorScheme.surfaceContainerLowest,
          appBar: AppBar(
            backgroundColor: colorScheme.surfaceContainerLowest,
            title: Text(
              '${controller.drawnCount} / ${controller.totalCards} Called',
            ),
            actions: [
              IconButton(
                key: const Key('fullscreen_history_button'),
                tooltip: 'Called Cards History',
                onPressed: controller.drawnCards.isEmpty
                    ? null
                    : () => showCalledHistorySheet(
                          context,
                          drawnCards: controller.drawnCards,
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
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Center(
                      child: card == null
                          ? GritonCardBack(
                              key: const Key('fullscreen_card_back'),
                              deckName: controller.deck.name,
                              deckStyle: controller.deckStyle,
                              totalCards: controller.totalCards,
                              onTap: controller.hasNextCard
                                  ? controller.drawNext
                                  : null,
                            )
                          : LoteriaCardWidget(
                              key: const Key('fullscreen_card_widget'),
                              cardNumber: card.id,
                              title: card.name,
                              imagePath: card.imagePath,
                              fallbackImagePath:
                                  controller.fallbackImagePathForCard(card.id),
                              themeStyle: controller.deckStyle,
                              onTap: controller.hasNextCard
                                  ? controller.drawNext
                                  : null,
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ValueListenableBuilder<double>(
                    valueListenable: controller.autoDrawProgress,
                    builder: (BuildContext context, double progress, _) {
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: controller.isAutoPlaying ? progress : 0.0,
                          minHeight: 4,
                          backgroundColor: colorScheme.surfaceContainerHigh,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  if (card != null) ...[
                    Text(
                      '#$paddedId — ${card.name}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      card.dicho,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontStyle: FontStyle.italic,
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ] else
                    Text(
                      'Ready to call (${controller.remainingCount} remaining)',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          key: const Key('fullscreen_play_pause_button'),
                          onPressed: controller.isDeckExhausted
                              ? null
                              : controller.toggleAutoPlay,
                          icon: Icon(
                            controller.isAutoPlaying
                                ? Icons.pause
                                : Icons.play_arrow,
                          ),
                          label: Text(
                            controller.isAutoPlaying ? 'Pause' : 'Auto Play',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          key: const Key('fullscreen_next_button'),
                          onPressed: controller.hasNextCard
                              ? controller.drawNext
                              : () => _handleReshuffle(context),
                          icon: Icon(
                            controller.hasNextCard
                                ? Icons.skip_next
                                : Icons.refresh,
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
        );
      },
    );
  }
}
