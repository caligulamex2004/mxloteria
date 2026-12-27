import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/game_controller.dart';
import '../../core/tabla_generator.dart';
import '../../core/win_pattern_validator.dart';
import '../../models/loteria_card.dart';
import '../../theme/app_theme.dart';
import '../../widgets/loteria_card_widget.dart';
import '../../widgets/loteria_winner_dialog.dart';
import '../caller/called_history_sheet.dart';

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

  Future<void> _handleShuffleTabla(BuildContext context) async {
    if (controller.isRoundInProgress || controller.markedCardIds.isNotEmpty) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) {
          return AlertDialog(
            key: const Key('confirm_shuffle_tabla_dialog'),
            title: const Text('Deal a New Tabla?'),
            content: const Text(
              'This replaces your current 4×4 board and clears your placed frijolitos.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                key: const Key('confirm_shuffle_tabla_button'),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('New Tabla'),
              ),
            ],
          );
        },
      );
      if (confirmed != true || !context.mounted) {
        return;
      }
    }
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
    final winningCards = result.primaryMatch!.cardIds
        .map(controller.deck.cardById)
        .whereType<LoteriaCard>()
        .toList(growable: false);
    final fallbackCardNames = result.primaryMatch!.cardIds
        .map((int id) => controller.deck.cardById(id)?.name ?? '#$id')
        .toList(growable: false);

    return showLoteriaWinnerDialog(
      context,
      dialogKey: const Key('loteria_win_dialog'),
      summaryLabel: 'Winning pattern: $patternNames',
      winningCards: winningCards,
      fallbackCardNames: fallbackCardNames,
      deckStyle: controller.deckStyle,
      fallbackImagePathForCard: controller.fallbackImagePathForCard,
      newRoundLabel: 'Play Again',
      newRoundKey: const Key('play_again_button'),
      onKeepPlaying: () {},
      onNewRound: () => controller.reshuffleRound(newTabla: true),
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
        final themeColors = LoteriaThemeColors.of(context);
        final icons = themeColors.icons;
        final tabla = controller.tabla;
        final markedCardIds = controller.markedCardIds;

        return Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
          child: Column(
            children: [
              // Compact live "Now Calling" bar synced to Gritón
              _NowCallingBar(controller: controller),
              const SizedBox(height: 6),
              // Responsive 4×4 Tabla framed on a soft warm linen tabletop mat
              Expanded(
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    const spacing = 5.0;
                    const matPadding = 6.0;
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
                        decoration: ShapeDecoration(
                          color: themeColors.mat,
                          shape: themeColors.tablaMatShape(
                            borderColor: validation.isWinner
                                ? themeColors.secondaryAccent
                                : themeColors.hasFestivePalette
                                    ? themeColors
                                        .festiveSlot(
                                          2,
                                          fallback: themeColors.border,
                                        )
                                        .withValues(alpha: 0.55)
                                    : themeColors.border,
                            borderWidth: validation.isWinner
                                ? 2.5
                                : math.max(1.2, themeColors.borderWidth),
                          ),
                          shadows: [
                            BoxShadow(
                              color: validation.isWinner
                                  ? themeColors.secondaryAccent
                                      .withValues(alpha: 0.28)
                                  : Colors.black.withValues(
                                      alpha: themeColors.isDark ? 0.30 : 0.07,
                                    ),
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
                                            color: themeColors.secondaryAccent,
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
              const SizedBox(height: 8),
              // Bottom action bar: accessible labeled Clear & Shuffle + "¡Lotería!" claim
              Row(
                children: [
                  OutlinedButton.icon(
                    key: const Key('clear_frijolitos_button'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 46),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      foregroundColor: themeColors.hasFestivePalette
                          ? themeColors.festiveSlot(2, fallback: themeColors.ink)
                          : null,
                      side: themeColors.hasFestivePalette
                          ? BorderSide(
                              color: themeColors
                                  .festiveSlot(2, fallback: themeColors.border)
                                  .withValues(
                                    alpha: markedCardIds.isEmpty ? 0.3 : 0.78,
                                  ),
                              width: 1.5,
                            )
                          : null,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed:
                        markedCardIds.isEmpty ? null : _clearMarksWithHaptics,
                    icon: Icon(
                      icons.clear,
                      size: 16,
                    ),
                    label: const Text('Clear'),
                  ),
                  const SizedBox(width: 6),
                  OutlinedButton.icon(
                    key: const Key('shuffle_tabla_button'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 46),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      foregroundColor: themeColors.hasFestivePalette
                          ? themeColors.festiveSlot(4, fallback: themeColors.ink)
                          : null,
                      side: themeColors.hasFestivePalette
                          ? BorderSide(
                              color: themeColors
                                  .festiveSlot(4, fallback: themeColors.border)
                                  .withValues(alpha: 0.78),
                              width: 1.5,
                            )
                          : null,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () => _handleShuffleTabla(context),
                    icon: Icon(icons.shuffle, size: 16),
                    label: const Text('Shuffle'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      key: const Key('claim_loteria_button'),
                      style: validation.isWinner
                          ? FilledButton.styleFrom(
                              minimumSize: const Size(0, 46),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              backgroundColor: themeColors.secondaryAccent,
                              foregroundColor: themeColors.onSecondaryAccent,
                            )
                          : FilledButton.styleFrom(
                              minimumSize: const Size(0, 46),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              backgroundColor: colorScheme.primary,
                              foregroundColor: colorScheme.onPrimary,
                            ),
                      onPressed: markedCardIds.isEmpty
                          ? null
                          : () => _handleClaimLoteria(context),
                      icon: Icon(
                        validation.isWinner
                            ? icons.trophy
                            : icons.verified,
                        size: 20,
                      ),
                      label: Text(
                        '¡Lotería!',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.displaySerif(
                          context,
                          fontSize: 16,
                          color: markedCardIds.isEmpty
                              ? colorScheme.onSurface.withValues(alpha: 0.38)
                              : validation.isWinner
                                  ? themeColors.onSecondaryAccent
                                  : colorScheme.onPrimary,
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
    final canOpenHistory = !isRapidFire && controller.drawnCards.isNotEmpty;
    final colorScheme = Theme.of(context).colorScheme;
    final themeColors = LoteriaThemeColors.of(context);
    final icons = themeColors.icons;
    final deckStyle = controller.deckStyle;

    return Card(
      key: const Key('tabla_now_calling_bar'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 5, 4, 5),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    key: const Key('tabla_now_calling_history_tap'),
                    borderRadius: BorderRadius.circular(8),
                    onTap: canOpenHistory
                        ? () {
                            HapticFeedback.selectionClick();
                            showCalledHistorySheet(
                              context,
                              drawnCards: controller.drawnCards,
                              themeStyle: deckStyle,
                              fallbackImagePathForCard:
                                  controller.fallbackImagePathForCard,
                            );
                          }
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 2,
                        vertical: 2,
                      ),
                      child: Row(
                        children: [
                          Container(
                            key: const Key('tabla_now_calling_thumb'),
                            width: 32,
                            height: 48,
                            decoration: BoxDecoration(
                              color: deckStyle.backgroundColor,
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color: isRapidFire
                                    ? themeColors.accent
                                    : deckStyle.outerBorderColor,
                                width: 1.4,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(3.6),
                              child: card == null
                                  ? Center(
                                      child: DeckTokenEmblem(
                                        kind: deckStyle.tokenKind,
                                        color: deckStyle.cornerAccentColor,
                                        cutoutColor: deckStyle.backgroundColor,
                                        size: 16,
                                      ),
                                    )
                                  : Image.asset(
                                      card.imagePath,
                                      fit: BoxFit.cover,
                                      cacheWidth: 110,
                                      errorBuilder: (_, _, _) {
                                        final fallback = controller
                                            .fallbackImagePathForCard(card.id);
                                        if (fallback != null &&
                                            fallback != card.imagePath) {
                                          return Image.asset(
                                            fallback,
                                            fit: BoxFit.cover,
                                            cacheWidth: 110,
                                            errorBuilder: (_, _, _) => Center(
                                              child: Text(
                                                '#${card.id}',
                                                style: TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w800,
                                                  color: deckStyle
                                                      .outerBorderColor,
                                                ),
                                              ),
                                            ),
                                          );
                                        }
                                        return Center(
                                          child: Text(
                                            '#${card.id}',
                                            style: TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w800,
                                              color: deckStyle.outerBorderColor,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    if (isRapidFire) ...[
                                      Icon(
                                        icons.rapidFire,
                                        size: 15,
                                        color: themeColors.accent,
                                      ),
                                      const SizedBox(width: 3),
                                    ],
                                    Expanded(
                                      child: Text(
                                        card == null
                                            ? 'Ready to Call'
                                            : '#${card.id.toString().padLeft(2, '0')} ${card.name}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              fontFeatures:
                                                  AppTheme.tabularFigures,
                                            ),
                                      ),
                                    ),
                                    if (canOpenHistory) ...[
                                      const SizedBox(width: 4),
                                      Icon(
                                        icons.history,
                                        size: 15,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  card == null
                                      ? isRapidFire
                                          ? '¡Ponte las pilas! • ${controller.remainingCount} left'
                                          : '${controller.remainingCount} cards remaining'
                                      : isRapidFire
                                          ? '${controller.drawnCount}/${controller.totalCards} called • ¡Ponte las pilas!'
                                          : '${controller.drawnCount}/${controller.totalCards} called • ${card.dicho}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                        fontFeatures: AppTheme.tabularFigures,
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
                    controller.isAutoPlaying ? icons.pause : icons.play,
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
                ? LinearProgressIndicator(
                    minHeight: 2.5,
                    backgroundColor: Colors.transparent,
                    color: themeColors.accent,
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
                  color: themeColors.accent,
                );
              },
            ),
        ],
      ),
    );
  }
}
