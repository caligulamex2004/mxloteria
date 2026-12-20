import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/game_controller.dart';
import '../../core/tabla_generator.dart';
import '../../core/win_pattern_validator.dart';
import '../../widgets/loteria_card_widget.dart';

const double _kCardAspectRatio = 2 / 3;

/// Interactive **Tabla** tab synced to [GameController]'s active round.
///
/// Features:
/// - Compact "Now Calling" bar with Play/Pause/Next mini-controls
/// - Responsive 4×4 grid where players can tap any card to place a frijolito
/// - Hybrid win UX: subtly highlights valid winning cells and provides a
///   **"¡Lotería!"** button to verify/declare a win or flag uncalled marks
class TablaPage extends StatelessWidget {
  const TablaPage({
    super.key,
    required this.controller,
  });

  final GameController controller;

  Future<void> _handleClaimLoteria(BuildContext context) async {
    final result = controller.claimLoteria();
    if (!context.mounted) {
      return;
    }

    if (result.isWinner) {
      await _showWinnerDialog(context, result);
    } else {
      await _showNotYetDialog(context, result);
    }
  }

  Future<void> _showWinnerDialog(
    BuildContext context,
    WinValidationResult result,
  ) {
    final patternNames = result.matches
        .map((WinMatch m) => m.pattern.label)
        .toSet()
        .join(', ');
    final primaryCardNames = result.primaryMatch!.cardIds
        .map((int id) => controller.deck.cardById(id)?.name ?? '#$id')
        .join(' • ');

    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          key: const Key('loteria_win_dialog'),
          icon: Icon(
            Icons.emoji_events,
            size: 40,
            color: Theme.of(context).colorScheme.primary,
          ),
          title: const Text('¡Lotería!'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Winning pattern: $patternNames',
                style: const TextStyle(fontWeight: FontWeight.w700),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                primaryCardNames,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Keep Playing'),
            ),
            FilledButton(
              key: const Key('play_again_button'),
              onPressed: () {
                Navigator.of(context).pop();
                controller.reshuffleRound(newTabla: true);
              },
              child: const Text('Play Again'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showNotYetDialog(
    BuildContext context,
    WinValidationResult result,
  ) {
    final activePatterns = controller.settings.enabledWinPatterns
        .map((p) => p.label)
        .join(', ');
    final uncalledNames = result.invalidMarkedCardIds
        .map((int id) => controller.deck.cardById(id)?.name ?? '#$id')
        .toList();

    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          key: const Key('loteria_invalid_dialog'),
          icon: Icon(
            Icons.info_outline,
            size: 36,
            color: Theme.of(context).colorScheme.secondary,
          ),
          title: const Text('Not a Win Yet'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (uncalledNames.isNotEmpty) ...[
                const Text(
                  'Marked cards not called by Gritón yet:',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(uncalledNames.join(', ')),
                const SizedBox(height: 12),
              ],
              Text(
                'Complete one of the active win patterns using called cards: $activePatterns.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Got It'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        final validation = controller.tablaValidation;
        final winningCardIds = <int>{
          for (final match in validation.matches) ...match.cardIds,
        };
        final colorScheme = Theme.of(context).colorScheme;
        final tabla = controller.tabla;
        final markedCardIds = controller.markedCardIds;

        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Column(
            children: [
              // Compact live "Now Calling" bar synced to Gritón
              _NowCallingBar(controller: controller),
              const SizedBox(height: 8),
              // Responsive 4×4 Tabla board
              Expanded(
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    const spacing = 6.0;
                    const gridSize = Tabla.gridSize;
                    final totalGap = spacing * (gridSize - 1);

                    final maxCellHeight =
                        (constraints.maxHeight - totalGap - 12) / gridSize;
                    final maxCellWidthFromHeight =
                        maxCellHeight * _kCardAspectRatio;
                    final maxCellWidthFromWidth =
                        (constraints.maxWidth - totalGap - 12) / gridSize;

                    final cellWidth = math
                        .min(maxCellWidthFromHeight, maxCellWidthFromWidth)
                        .clamp(24.0, double.infinity);
                    final cellHeight = cellWidth / _kCardAspectRatio;
                    final boardWidth = cellWidth * gridSize + totalGap;
                    final boardHeight = cellHeight * gridSize + totalGap;

                    return Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: boardWidth + 12,
                        height: boardHeight + 12,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: validation.isWinner
                                ? colorScheme.primary
                                : colorScheme.outlineVariant,
                            width: validation.isWinner ? 2.5 : 1.5,
                          ),
                          boxShadow: validation.isWinner
                              ? [
                                  BoxShadow(
                                    color: colorScheme.primary
                                        .withValues(alpha: 0.28),
                                    blurRadius: 16,
                                  ),
                                ]
                              : null,
                        ),
                        child: GridView.builder(
                          key: const Key('tabla_grid'),
                          physics: const NeverScrollableScrollPhysics(),
                          padding: EdgeInsets.zero,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: gridSize,
                            crossAxisSpacing: spacing,
                            mainAxisSpacing: spacing,
                            childAspectRatio: _kCardAspectRatio,
                          ),
                          itemCount: Tabla.cellCount,
                          itemBuilder: (BuildContext context, int index) {
                            final card = tabla.cells[index];
                            final isMarked = markedCardIds.contains(card.id);
                            final isWinningCell =
                                winningCardIds.contains(card.id);

                            return Semantics(
                              button: true,
                              selected: isMarked,
                              label:
                                  '${card.name}, card ${card.id}${isMarked ? ', marked' : ''}',
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  LoteriaCardWidget(
                                    key: Key('tabla_cell_${card.id}'),
                                    cardNumber: card.id,
                                    title: card.name,
                                    imagePath: card.imagePath,
                                    fallbackImagePath: controller
                                        .fallbackImagePathForCard(card.id),
                                    themeStyle: controller.deckStyle,
                                    isMarked: isMarked,
                                    onTap: () => controller.toggleMark(card.id),
                                  ),
                                  if (isWinningCell)
                                    IgnorePointer(
                                      child: DecoratedBox(
                                        key: Key('winning_ring_${card.id}'),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border: Border.all(
                                            color: colorScheme.primary,
                                            width: 2.5,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              // Bottom action bar: counter, clear, new tabla, and "¡Lotería!" claim
              Row(
                children: [
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text('${markedCardIds.length}/${Tabla.cellCount}'),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    key: const Key('clear_frijolitos_button'),
                    tooltip: 'Clear Frijolitos',
                    onPressed:
                        markedCardIds.isEmpty ? null : controller.clearMarks,
                    icon: const Icon(Icons.cleaning_services_outlined),
                  ),
                  IconButton(
                    key: const Key('shuffle_tabla_button'),
                    tooltip: 'New Tabla',
                    onPressed: controller.shuffleTabla,
                    icon: const Icon(Icons.shuffle),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      key: const Key('claim_loteria_button'),
                      style: validation.isWinner
                          ? FilledButton.styleFrom(
                              backgroundColor: colorScheme.primary,
                              foregroundColor: colorScheme.onPrimary,
                            )
                          : FilledButton.styleFrom(
                              backgroundColor:
                                  colorScheme.surfaceContainerHigh,
                              foregroundColor: colorScheme.onSurface,
                            ),
                      onPressed: markedCardIds.isEmpty
                          ? null
                          : () => _handleClaimLoteria(context),
                      icon: Icon(
                        validation.isWinner
                            ? Icons.emoji_events
                            : Icons.verified_outlined,
                        size: 20,
                      ),
                      label: const Text(
                        '¡Lotería!',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NowCallingBar extends StatelessWidget {
  const _NowCallingBar({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final card = controller.currentCard;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      key: const Key('tabla_now_calling_bar'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
            child: Row(
              children: [
                Icon(
                  Icons.campaign,
                  size: 18,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        card == null
                            ? 'Ready to Call'
                            : 'Now Calling: #${card.id.toString().padLeft(2, '0')} ${card.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      Text(
                        card == null
                            ? '${controller.remainingCount} cards remaining'
                            : '${controller.drawnCount}/${controller.totalCards} called • ${card.dicho}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const Key('tabla_play_pause_button'),
                  tooltip: controller.isAutoPlaying ? 'Pause Gritón' : 'Play Gritón',
                  visualDensity: VisualDensity.compact,
                  onPressed: controller.isDeckExhausted
                      ? null
                      : controller.toggleAutoPlay,
                  icon: Icon(
                    controller.isAutoPlaying ? Icons.pause : Icons.play_arrow,
                  ),
                ),
                IconButton(
                  key: const Key('tabla_next_card_button'),
                  tooltip: 'Call Next Card',
                  visualDensity: VisualDensity.compact,
                  onPressed: controller.hasNextCard ? controller.drawNext : null,
                  icon: const Icon(Icons.skip_next),
                ),
              ],
            ),
          ),
          ValueListenableBuilder<double>(
            valueListenable: controller.autoDrawProgress,
            builder: (BuildContext context, double progress, _) {
              return LinearProgressIndicator(
                value: controller.isAutoPlaying ? progress : 0.0,
                minHeight: 2.5,
                backgroundColor: Colors.transparent,
              );
            },
          ),
        ],
      ),
    );
  }
}
