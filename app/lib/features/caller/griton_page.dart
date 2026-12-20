import 'package:flutter/material.dart';

import '../../core/game_controller.dart';
import '../../models/loteria_card.dart';
import '../../widgets/loteria_card_widget.dart';
import 'called_history_sheet.dart';
import 'griton_card_back.dart';
import 'griton_fullscreen_page.dart';

/// Main **Gritón** (caller) tab with manual draw, Play/Pause auto-draw timer,
/// countdown progress bar, recent cards strip, and full-screen mode.
class GritonPage extends StatelessWidget {
  const GritonPage({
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

  void _openFullscreen(BuildContext context) {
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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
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
              const SizedBox(height: 8),
              // Main spotlight card area
              Expanded(
                child: Center(
                  child: card == null
                      ? GritonCardBack(
                          key: const Key('griton_card_back'),
                          deckName: controller.deck.name,
                          deckStyle: controller.deckStyle,
                          totalCards: controller.totalCards,
                          onTap: controller.hasNextCard
                              ? controller.drawNext
                              : null,
                        )
                      : LoteriaCardWidget(
                          key: const Key('griton_active_card'),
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
              const SizedBox(height: 10),
              // Auto-draw countdown progress bar
              ValueListenableBuilder<double>(
                valueListenable: controller.autoDrawProgress,
                builder: (BuildContext context, double progress, _) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      key: const Key('griton_countdown_bar'),
                      value: controller.isAutoPlaying ? progress : 0.0,
                      minHeight: 4,
                      backgroundColor: colorScheme.surfaceContainerHigh,
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              // Card info + controls card
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (card != null) ...[
                        Text(
                          '#${card.id.toString().padLeft(2, '0')} — ${card.name}',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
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
                          'Ready to Call',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tap Next or Auto Play to draw the first card.',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.tonalIcon(
                              key: const Key('griton_play_pause_button'),
                              onPressed: controller.isDeckExhausted
                                  ? null
                                  : controller.toggleAutoPlay,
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
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.icon(
                              key: const Key('griton_next_button'),
                              onPressed: controller.hasNextCard
                                  ? controller.drawNext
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
                          style: const TextStyle(fontSize: 12),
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
