import 'package:material_ui/material_ui.dart';

import '../../models/game_settings.dart';
import '../../theme/app_theme.dart';

/// Compact 4×4 visual diagram illustrating a [WinPattern] on a Lotería tabla.
class WinPatternMiniGrid extends StatelessWidget {
  const WinPatternMiniGrid({
    super.key,
    required this.pattern,
    required this.isSelected,
    this.size = 34,
  });

  final WinPattern pattern;
  final bool isSelected;
  final double size;

  static Set<int> highlightedCellsFor(WinPattern pattern) {
    return switch (pattern) {
      WinPattern.anyLine => const <int>{4, 5, 6, 7},
      WinPattern.horizontal => const <int>{4, 5, 6, 7},
      WinPattern.vertical => const <int>{1, 5, 9, 13},
      WinPattern.diagonal => const <int>{0, 5, 10, 15},
      WinPattern.fourCorners => const <int>{0, 3, 12, 15},
      WinPattern.centerSquare => const <int>{5, 6, 9, 10},
      WinPattern.anySquare2x2 => const <int>{0, 1, 4, 5},
      WinPattern.xPattern => const <int>{0, 3, 5, 6, 9, 10, 12, 15},
      WinPattern.fullBoard => const <int>{
          0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15,
        },
    };
  }

  static String shortDescriptionFor(WinPattern pattern) {
    return switch (pattern) {
      WinPattern.anyLine => 'Row, column, or diagonal',
      WinPattern.horizontal => 'Any horizontal row',
      WinPattern.vertical => 'Any vertical column',
      WinPattern.diagonal => 'Either corner diagonal',
      WinPattern.fourCorners => 'All 4 outer corners',
      WinPattern.centerSquare => 'Inner 2×2 square',
      WinPattern.anySquare2x2 => 'Any 2×2 square block',
      WinPattern.xPattern => 'Both diagonals',
      WinPattern.fullBoard => 'All 16 cards (Tabla Llena)',
    };
  }

  @override
  Widget build(BuildContext context) {
    final themeColors = LoteriaThemeColors.of(context);
    final isCarvedGold =
        themeColors.shapeStyle == ThemeShapeStyle.carvedStoneBevel;
    final highlighted = highlightedCellsFor(pattern);
    final activeCellColor = isCarvedGold
        ? (isSelected
            ? themeColors.secondaryAccent
            : themeColors.accent.withValues(alpha: 0.72))
        : (isSelected ? themeColors.accent : themeColors.secondaryAccent);
    final idleCellColor = isCarvedGold
        ? themeColors.softSurface
        : (isSelected
            ? themeColors.accent
                .withValues(alpha: themeColors.isDark ? 0.24 : 0.14)
            : themeColors.border);

    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(3),
      decoration: ShapeDecoration(
        color: isCarvedGold
            ? themeColors.canvas
            : isSelected
                ? themeColors.accent
                    .withValues(alpha: themeColors.isDark ? 0.14 : 0.06)
                : themeColors.mat.withValues(alpha: 0.65),
        shape: isCarvedGold
            ? BeveledRectangleBorder(
                borderRadius: BorderRadius.circular(4),
                side: BorderSide(
                  color: isSelected
                      ? themeColors.secondaryAccent
                      : themeColors.border.withValues(alpha: 0.6),
                  width: isSelected ? 1.3 : 1.0,
                ),
              )
            : RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
                side: BorderSide(
                  color: isSelected
                      ? themeColors.accent.withValues(alpha: 0.48)
                      : themeColors.border,
                ),
              ),
      ),
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: 16,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          mainAxisSpacing: 2,
          crossAxisSpacing: 2,
        ),
        itemBuilder: (BuildContext context, int index) {
          final isLit = highlighted.contains(index);
          return DecoratedBox(
            decoration: BoxDecoration(
              color: isLit ? activeCellColor : idleCellColor,
              borderRadius: BorderRadius.circular(1.5),
            ),
          );
        },
      ),
    );
  }
}
