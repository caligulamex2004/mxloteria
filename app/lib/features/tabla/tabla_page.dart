import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/game_controller.dart';
import '../../core/tabla_generator.dart';
import '../../core/win_pattern_validator.dart';
import '../../theme/app_theme.dart';
import '../../widgets/loteria_card_widget.dart';
import 'print_tablas_sheet.dart';

const double _kCardAspectRatio = 2 / 3;

/// Interactive **Tabla** tab synced to [GameController]'s active round.
///
/// Features:
/// - Compact "Now Calling" bar with Play/Pause/Next mini-controls
/// - Warm linen tabletop mat (`#EFE7D8`) framing the 4×4 grid
/// - Tactile tap-to-mark frijolitos with haptic feedback
/// - Hybrid win UX: Ochre Gold winning-cell highlights + **"¡Lotería!"** claim
class TablaPage extends StatelessWidget {
  const TablaPage({
    super.key,
    required this.controller,
  });

  final GameController controller;

  void _toggleMarkWithHaptics(int cardId) {
    HapticFeedback.lightImpact();
    controller.toggleMark(cardId);
  }

  void _clearMarksWithHaptics() {
    HapticFeedback.selectionClick();
    controller.clearMarks();
  }

  void _shuffleTablaWithHaptics() {
    HapticFeedback.selectionClick();
    controller.shuffleTabla();
  }

  Future<void> _handleClaimLoteria(BuildContext context) async {
    final result = controller.claimLoteria();
    if (!context.mounted) {
      return;
    }

    if (result.isWinner) {
      HapticFeedback.mediumImpact();
      await _showWinnerDialog(context, result);
    } else {
      HapticFeedback.selectionClick();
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
                HapticFeedback.mediumImpact();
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
            color: Theme.of(context).colorScheme.primary,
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
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            children: [
              // Compact live "Now Calling" bar synced to Gritón
              _NowCallingBar(controller: controller),
              const SizedBox(height: 10),
              // Responsive 4×4 Tabla framed on a soft warm linen tabletop mat
              Expanded(
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    const spacing = 6.0;
                    const matPadding = 8.0;
                    const gridSize = Tabla.gridSize;
                    final totalGap = spacing * (gridSize - 1);

                    final maxCellHeight =
                        (constraints.maxHeight - totalGap - matPadding * 2) /
                            gridSize;
                    final maxCellWidthFromHeight =
                        maxCellHeight * _kCardAspectRatio;
                    final maxCellWidthFromWidth =
                        (constraints.maxWidth - totalGap - matPadding * 2) /
                            gridSize;

                    final cellWidth = math
                        .min(maxCellWidthFromHeight, maxCellWidthFromWidth)
                        .clamp(24.0, double.infinity);
                    final cellHeight = cellWidth / _kCardAspectRatio;
                    final boardWidth = cellWidth * gridSize + totalGap;
                    final boardHeight = cellHeight * gridSize + totalGap;

                    return Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: boardWidth + matPadding * 2,
                        height: boardHeight + matPadding * 2,
                        padding: const EdgeInsets.all(matPadding),
                        decoration: BoxDecoration(
                          color: AppTheme.linenMat,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: validation.isWinner
                                ? AppTheme.ochreGold
                                : AppTheme.hairlineBorder,
                            width: validation.isWinner ? 2.5 : 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: validation.isWinner
                                  ? AppTheme.ochreGold.withValues(alpha: 0.25)
                                  : AppTheme.deepInk.withValues(alpha: 0.07),
                              blurRadius: validation.isWinner ? 20 : 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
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
                                    onTap: () =>
                                        _toggleMarkWithHaptics(card.id),
                                  ),
                                  if (isWinningCell)
                                    IgnorePointer(
                                      child: DecoratedBox(
                                        key: Key('winning_ring_${card.id}'),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border: Border.all(
                                            color: AppTheme.ochreGold,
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
                    label: Text(
                      '${markedCardIds.length}/${Tabla.cellCount}',
                      style: const TextStyle(
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    key: const Key('clear_frijolitos_button'),
                    tooltip: 'Clear Frijolitos',
                    visualDensity: VisualDensity.compact,
                    onPressed:
                        markedCardIds.isEmpty ? null : _clearMarksWithHaptics,
                    icon: const Icon(Icons.cleaning_services_outlined),
                  ),
                  IconButton(
                    key: const Key('shuffle_tabla_button'),
                    tooltip: 'New Tabla',
                    visualDensity: VisualDensity.compact,
                    onPressed: _shuffleTablaWithHaptics,
                    icon: const Icon(Icons.shuffle),
                  ),
                  IconButton(
                    key: const Key('print_tablas_button'),
                    tooltip: 'Print Tablas',
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      showPrintTablasSheet(context, controller: controller);
                    },
                    icon: const Icon(Icons.print_outlined),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: FilledButton.icon(
                      key: const Key('claim_loteria_button'),
                      style: validation.isWinner
                          ? FilledButton.styleFrom(
                              backgroundColor: AppTheme.ochreGold,
                              foregroundColor: AppTheme.paperWhite,
                            )
                          : FilledButton.styleFrom(
                              backgroundColor: colorScheme.primary,
                              foregroundColor: colorScheme.onPrimary,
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
                      label: Text(
                        '¡Lotería!',
                        style: AppTheme.displaySerif(
                          context,
                          fontSize: 16,
                          color: markedCardIds.isEmpty
                              ? colorScheme.onSurface.withValues(alpha: 0.38)
                              : AppTheme.paperWhite,
                        ),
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
    final isRapidFire = controller.isRapidFire;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      key: const Key('tabla_now_calling_bar'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 7, 6, 7),
            child: Row(
              children: [
                Icon(
                  isRapidFire ? Icons.bolt : Icons.campaign,
                  size: 18,
                  color: isRapidFire ? AppTheme.vermilion : colorScheme.primary,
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
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                      ),
                      Text(
                        card == null
                            ? isRapidFire
                                ? '¡Ponte las pilas! • ${controller.remainingCount} cards remaining'
                                : '${controller.remainingCount} cards remaining'
                            : isRapidFire
                                ? '${controller.drawnCount}/${controller.totalCards} called • ¡Ponte las pilas!'
                                : '${controller.drawnCount}/${controller.totalCards} called • ${card.dicho}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const Key('tabla_play_pause_button'),
                  tooltip:
                      controller.isAutoPlaying ? 'Pause Gritón' : 'Play Gritón',
                  visualDensity: VisualDensity.compact,
                  onPressed: controller.isDeckExhausted
                      ? null
                      : () {
                          HapticFeedback.selectionClick();
                          controller.toggleAutoPlay();
                        },
                  icon: Icon(
                    controller.isAutoPlaying ? Icons.pause : Icons.play_arrow,
                  ),
                ),
                IconButton(
                  key: const Key('tabla_next_card_button'),
                  tooltip: 'Call Next Card',
                  visualDensity: VisualDensity.compact,
                  onPressed: controller.hasNextCard
                      ? () {
                          HapticFeedback.lightImpact();
                          controller.drawNext();
                        }
                      : null,
                  icon: const Icon(Icons.skip_next),
                ),
              ],
            ),
          ),
          if (isRapidFire)
            controller.isAutoPlaying
                ? const LinearProgressIndicator(
                    minHeight: 2.5,
                    backgroundColor: Colors.transparent,
                    color: AppTheme.vermilion,
                  )
                : const SizedBox(height: 2.5)
          else
            ValueListenableBuilder<double>(
              valueListenable: controller.autoDrawProgress,
              builder: (BuildContext context, double progress, _) {
                return LinearProgressIndicator(
                  value: controller.isAutoPlaying ? progress : 0.0,
                  minHeight: 2.5,
                  backgroundColor: Colors.transparent,
                  color: AppTheme.vermilion,
                );
              },
            ),
        ],
      ),
    );
  }
}
