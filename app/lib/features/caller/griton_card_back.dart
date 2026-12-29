import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/deck_theme_style.dart';
import '../../theme/app_theme.dart';
import '../../widgets/loteria_card_widget.dart';

/// Festive, deck-bespoke 2:3 stacked-deck card back displayed in Gritón and
/// Full Screen before the first card of a round is drawn.
///
/// Designed to feel like a freshly shuffled Mexican Lotería deck sitting on the
/// family table, ready for fiesta night:
/// - Layered peeking cards behind the top card for a tactile "ready to deal"
///   stack silhouette
/// - Rich deck-tailored backdrop (Heritage Fiesta Crimson & Antique Gold for
///   Clásica, Ofrenda Indigo & Marigold for Día de Muertos, Arena Burst with
///   Triple Ring Ropes for Lucha Libre, Electric Arcade Indigo for Retro 8-Bit)
/// - Hand-drawn 24-ray feria sunburst, 5-flag notched **papel picado** bunting
///   garland with diamond cutouts, and corner fiesta sparkles
/// - Glowing double-ringed [DeckTokenEmblem] medallion, **"¡CORRE Y SE VA!"**
///   celebratory eyebrow, and an inviting **"Tap or Swipe to Deal"** CTA pill
class GritonCardBack extends StatelessWidget {
  const GritonCardBack({
    super.key,
    required this.deckName,
    required this.deckStyle,
    required this.totalCards,
    this.onTap,
  });

  final String deckName;
  final DeckThemeStyle deckStyle;
  final int totalCards;
  final VoidCallback? onTap;

  _CardBackPalette _resolvePalette() {
    if (deckStyle == DeckThemeStyle.classic) {
      return const _CardBackPalette(
        topColor: Color(0xFFBC2A31),
        bottomColor: Color(0xFF771319),
        outerFrame: Color(0xFFF3C45B),
        innerFrame: Color(0xFFFDF3DC),
        accentGold: Color(0xFFF6C65B),
        rayColor: Color(0xFFF8CF72),
        inkOnBack: Color(0xFFFFF8EB),
        ctaBg: Color(0xFFF5C150),
        ctaFg: Color(0xFF2B140C),
        backCardLeft: Color(0xFFF4E6CC),
        backCardRight: Color(0xFF1F4E79),
        buntingColors: <Color>[
          Color(0xFFF4B942), // Marigold gold
          Color(0xFF1BA8B8), // Fiesta turquoise
          Color(0xFFE12B7A), // Papel-picado magenta
          Color(0xFF2E9E6E), // Agave green
          Color(0xFFF4B942), // Marigold gold
        ],
      );
    }

    if (deckStyle == DeckThemeStyle.diaDeMuertos) {
      return const _CardBackPalette(
        topColor: Color(0xFF2A1B52),
        bottomColor: Color(0xFF130B29),
        outerFrame: Color(0xFFF0B43B),
        innerFrame: Color(0xFFE86A33),
        accentGold: Color(0xFFF6BE44),
        rayColor: Color(0xFFF5B83D),
        inkOnBack: Color(0xFFFFF5E4),
        ctaBg: Color(0xFFF2B63D),
        ctaFg: Color(0xFF1E1108),
        backCardLeft: Color(0xFF42216B),
        backCardRight: Color(0xFFD96B27),
        buntingColors: <Color>[
          Color(0xFFF5A623), // Cempasúchil marigold
          Color(0xFFE12B7A), // Mexican pink
          Color(0xFF34C3B6), // Turquoise calavera
          Color(0xFFF5A623), // Marigold
          Color(0xFF9B51E0), // Ofrenda violet
        ],
      );
    }

    if (deckStyle == DeckThemeStyle.luchaLibre) {
      return const _CardBackPalette(
        topColor: Color(0xFF18308A),
        bottomColor: Color(0xFF0A1440),
        outerFrame: Color(0xFF1BA8B8),
        innerFrame: Color(0xFFD62828),
        accentGold: Color(0xFFF4B942),
        rayColor: Color(0xFF1FD1E6),
        inkOnBack: Color(0xFFFFFBF2),
        ctaBg: Color(0xFFF4B942),
        ctaFg: Color(0xFF0D1B4C),
        backCardLeft: Color(0xFFD62828),
        backCardRight: Color(0xFF1BA8B8),
        buntingColors: <Color>[
          Color(0xFF1E9E5A), // Bandera green
          Color(0xFFFFFBF2), // Crisp white
          Color(0xFFD62828), // Arena red
          Color(0xFFF4B942), // Championship gold
          Color(0xFFE12B7A), // Hot magenta
        ],
      );
    }

    if (deckStyle == DeckThemeStyle.retro8Bit) {
      return const _CardBackPalette(
        topColor: Color(0xFF1E2978),
        bottomColor: Color(0xFF0E123B),
        outerFrame: Color(0xFF39E6F5),
        innerFrame: Color(0xFFFFD447),
        accentGold: Color(0xFFFFD447),
        rayColor: Color(0xFF39E6F5),
        inkOnBack: Color(0xFFF8FCFF),
        ctaBg: Color(0xFFFFD447),
        ctaFg: Color(0xFF0E123B),
        backCardLeft: Color(0xFF28B8C7),
        backCardRight: Color(0xFFE12B7A),
        buntingColors: <Color>[
          Color(0xFFFF4D6D), // Arcade crimson
          Color(0xFFFFD447), // 8-bit gold coin
          Color(0xFF39E6F5), // CRT cyan
          Color(0xFF38D989), // 1-UP green
          Color(0xFFFF4D6D), // Arcade crimson
        ],
      );
    }

    if (deckStyle == DeckThemeStyle.mayaAztec) {
      return const _CardBackPalette(
        topColor: Color(0xFF19644B),
        bottomColor: Color(0xFF0B2E23),
        outerFrame: Color(0xFFE2AD3C),
        innerFrame: Color(0xFFF4E2BC),
        accentGold: Color(0xFFF2BE49),
        rayColor: Color(0xFFF4C558),
        inkOnBack: Color(0xFFFFF7E6),
        ctaBg: Color(0xFFE6B13D),
        ctaFg: Color(0xFF11261E),
        backCardLeft: Color(0xFFEFE0BE),
        backCardRight: Color(0xFF1E7E9C),
        buntingColors: <Color>[
          Color(0xFFE6B13D), // Burnished temple gold
          Color(0xFF1E7E9C), // Maya blue
          Color(0xFFC23338), // Cochineal crimson
          Color(0xFF2FA376), // Imperial jade
          Color(0xFFE6B13D), // Burnished temple gold
        ],
      );
    }

    if (deckStyle == DeckThemeStyle.landmarks) {
      return const _CardBackPalette(
        topColor: Color(0xFF1E436A),
        bottomColor: Color(0xFF0E223A),
        outerFrame: Color(0xFFD99A2B),
        innerFrame: Color(0xFFF6EBD9),
        accentGold: Color(0xFFF3C665),
        rayColor: Color(0xFFD99A2B),
        inkOnBack: Color(0xFFFFF8EC),
        ctaBg: Color(0xFFC1492E),
        ctaFg: Color(0xFFFFF8EC),
        backCardLeft: Color(0xFFF6EBD9),
        backCardRight: Color(0xFFC1492E),
        buntingColors: <Color>[
          Color(0xFFC1492E), // Sun-baked terracotta
          Color(0xFFD99A2B), // Brass compass gold
          Color(0xFF1E8B9E), // Caribbean turquoise
          Color(0xFF2E8B57), // Sierra pine green
          Color(0xFFC1492E), // Sun-baked terracotta
        ],
      );
    }

    if (deckStyle == DeckThemeStyle.regionalFood) {
      return const _CardBackPalette(
        topColor: Color(0xFFB53B1E),
        bottomColor: Color(0xFF631C0D),
        outerFrame: Color(0xFFE9A82B),
        innerFrame: Color(0xFFFDF3E1),
        accentGold: Color(0xFFFFD166),
        rayColor: Color(0xFFF2B643),
        inkOnBack: Color(0xFFFFF8EC),
        ctaBg: Color(0xFF1F6F50),
        ctaFg: Color(0xFFFFF8EC),
        backCardLeft: Color(0xFFFDF3E1),
        backCardRight: Color(0xFF1F6F50),
        buntingColors: <Color>[
          Color(0xFF1F6F50), // Fresh cilantro green
          Color(0xFFF4B63F), // Tortilla corn gold
          Color(0xFF1D62A6), // Talavera kitchen cobalt
          Color(0xFFE63946), // Salsa roja crimson
          Color(0xFF1F6F50), // Fresh cilantro green
        ],
      );
    }

    final topColor = Color.lerp(
      deckStyle.backgroundColor,
      deckStyle.outerBorderColor,
      0.24,
    )!;
    final bottomColor = Color.lerp(
      deckStyle.backgroundColor,
      Colors.black,
      0.28,
    )!;
    return _CardBackPalette(
      topColor: topColor,
      bottomColor: bottomColor,
      outerFrame: deckStyle.outerBorderColor,
      innerFrame: deckStyle.innerBorderColor,
      accentGold: deckStyle.cornerAccentColor,
      rayColor: deckStyle.cornerAccentColor,
      inkOnBack: const Color(0xFFFFF9EE),
      ctaBg: deckStyle.cornerAccentColor,
      ctaFg: const Color(0xFF1E1610),
      backCardLeft: Color.lerp(topColor, Colors.white, 0.25)!,
      backCardRight: deckStyle.outerBorderColor,
      buntingColors: <Color>[
        deckStyle.cornerAccentColor,
        deckStyle.outerBorderColor,
        const Color(0xFFE12B7A),
        const Color(0xFF2E9E6E),
        deckStyle.cornerAccentColor,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = _resolvePalette();
    final useDeckFrameColors =
        deckStyle.frameStyle == CardFrameStyle.luchaRing;

    return GestureDetector(
      onTap: onTap,
      child: AspectRatio(
        aspectRatio: 2 / 3,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final w = constraints.maxWidth;
            final stackInset = (w * 0.045).clamp(6.0, 16.0);
            final cardWidth = w - stackInset * 2;
            final outerRadius = (cardWidth * 0.055).clamp(10.0, 20.0);
            final frameInset = (cardWidth * 0.052).clamp(8.0, 18.0);

            return Padding(
              padding: EdgeInsets.all(stackInset),
              child: Stack(
                fit: StackFit.expand,
                clipBehavior: Clip.none,
                children: [
                  // Peeking shuffled card #1 (left tilt)
                  Transform.translate(
                    offset: Offset(-stackInset * 0.55, stackInset * 0.28),
                    child: Transform.rotate(
                      angle: -4.2 * math.pi / 180,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: palette.backCardLeft,
                          borderRadius: BorderRadius.circular(outerRadius),
                          border: Border.all(
                            color: palette.outerFrame.withValues(alpha: 0.72),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.22),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Peeking shuffled card #2 (right tilt)
                  Transform.translate(
                    offset: Offset(stackInset * 0.55, stackInset * 0.36),
                    child: Transform.rotate(
                      angle: 3.8 * math.pi / 180,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: palette.backCardRight,
                          borderRadius: BorderRadius.circular(outerRadius),
                          border: Border.all(
                            color: palette.accentGold.withValues(alpha: 0.75),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.24),
                              blurRadius: 12,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Main Hero Fiesta Card Back
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(outerRadius),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[palette.topColor, palette.bottomColor],
                      ),
                      border: Border.all(
                        color: palette.outerFrame,
                        width: (cardWidth * 0.016).clamp(1.8, 3.8),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.36),
                          blurRadius: cardWidth * 0.085,
                          offset: Offset(0, cardWidth * 0.032),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(outerRadius - 1.5),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Vintage feria sunburst, papel picado bunting & sparkles
                          CustomPaint(
                            painter: _FestiveCardBackPainter(
                              rayColor: palette.rayColor,
                              buntingColors: palette.buntingColors,
                              sparkleColor: palette.accentGold,
                              inset: frameInset,
                            ),
                          ),
                          // Warm radial halo centered behind the medallion
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                center: const Alignment(0, -0.14),
                                radius: 0.72,
                                colors: <Color>[
                                  palette.accentGold.withValues(alpha: 0.24),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                          // Deck-matching inner perimeter frame (gilded double or Lucha ring ropes)
                          Padding(
                            padding: EdgeInsets.all(frameInset),
                            child: CustomPaint(
                              painter: CardBorderPainter(
                                outerColor: useDeckFrameColors
                                    ? deckStyle.outerBorderColor
                                    : palette.outerFrame,
                                innerColor: useDeckFrameColors
                                    ? deckStyle.innerBorderColor
                                    : palette.innerFrame.withValues(alpha: 0.72),
                                accentColor: useDeckFrameColors
                                    ? deckStyle.cornerAccentColor
                                    : palette.accentGold,
                                strokeWidth:
                                    (cardWidth * 0.011).clamp(1.2, 2.8),
                                frameStyle: deckStyle.frameStyle,
                              ),
                            ),
                          ),
                          // Centered medallion, festive callout & inviting CTA pill
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              cardWidth * 0.12,
                              cardWidth * 0.21,
                              cardWidth * 0.12,
                              cardWidth * 0.11,
                            ),
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      // Gilded double-ringed deck emblem medallion
                                      Container(
                                        padding: const EdgeInsets.all(5),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: palette.accentGold
                                                .withValues(alpha: 0.72),
                                            width: 1.8,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: palette.accentGold
                                                  .withValues(alpha: 0.28),
                                              blurRadius: 18,
                                              spreadRadius: 2,
                                            ),
                                          ],
                                        ),
                                        child: Container(
                                          width: 78,
                                          height: 78,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: deckStyle.tokenColor,
                                            border: Border.all(
                                              color: palette.accentGold,
                                              width: 3,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black
                                                    .withValues(alpha: 0.35),
                                                blurRadius: 12,
                                                offset: const Offset(0, 4),
                                              ),
                                            ],
                                          ),
                                          child: Center(
                                            child: DeckTokenEmblem(
                                              kind: deckStyle.tokenKind,
                                              color: deckStyle.tokenIconColor,
                                              cutoutColor: deckStyle.tokenColor,
                                              size: 46,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 15),
                                      Text(
                                        '¡CORRE Y SE VA!',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: palette.accentGold,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 2.0,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'LOTERÍA MEXICANA',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: palette.inkOnBack,
                                          fontFamily:
                                              AppTheme.displaySerifFamily,
                                          fontFamilyFallback:
                                              AppTheme.displaySerifFallback,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.2,
                                          fontSize: 18.5,
                                          shadows: [
                                            Shadow(
                                              color: Colors.black
                                                  .withValues(alpha: 0.35),
                                              blurRadius: 6,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.black
                                              .withValues(alpha: 0.24),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          border: Border.all(
                                            color: palette.accentGold
                                                .withValues(alpha: 0.65),
                                          ),
                                        ),
                                        child: Text(
                                          '$deckName • $totalCards Cards',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: palette.inkOnBack,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 18),
                                      // Tactile inviting fiesta CTA pill
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 7,
                                        ),
                                        decoration: BoxDecoration(
                                          color: palette.ctaBg,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black
                                                  .withValues(alpha: 0.28),
                                              blurRadius: 8,
                                              offset: const Offset(0, 3),
                                            ),
                                          ],
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.touch_app_rounded,
                                              size: 15,
                                              color: palette.ctaFg,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              'Tap or Swipe to Deal',
                                              style: TextStyle(
                                                color: palette.ctaFg,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 0.2,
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
                          ),
                        ],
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
  }
}

@immutable
class _CardBackPalette {
  const _CardBackPalette({
    required this.topColor,
    required this.bottomColor,
    required this.outerFrame,
    required this.innerFrame,
    required this.accentGold,
    required this.rayColor,
    required this.inkOnBack,
    required this.ctaBg,
    required this.ctaFg,
    required this.backCardLeft,
    required this.backCardRight,
    required this.buntingColors,
  });

  final Color topColor;
  final Color bottomColor;
  final Color outerFrame;
  final Color innerFrame;
  final Color accentGold;
  final Color rayColor;
  final Color inkOnBack;
  final Color ctaBg;
  final Color ctaFg;
  final Color backCardLeft;
  final Color backCardRight;
  final List<Color> buntingColors;
}

class _FestiveCardBackPainter extends CustomPainter {
  const _FestiveCardBackPainter({
    required this.rayColor,
    required this.buntingColors,
    required this.sparkleColor,
    required this.inset,
  });

  final Color rayColor;
  final List<Color> buntingColors;
  final Color sparkleColor;
  final double inset;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.39);
    final maxRadius =
        math.sqrt(size.width * size.width + size.height * size.height);

    // 1. Subtle 24-ray vintage Mexican feria sunburst
    const rayCount = 24;
    final rayPaint = Paint()
      ..color = rayColor.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
    final step = (math.pi * 2) / rayCount;
    for (var i = 0; i < rayCount; i += 2) {
      final startAngle = i * step;
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(
          center.dx + math.cos(startAngle) * maxRadius,
          center.dy + math.sin(startAngle) * maxRadius,
        )
        ..lineTo(
          center.dx + math.cos(startAngle + step * 0.85) * maxRadius,
          center.dy + math.sin(startAngle + step * 0.85) * maxRadius,
        )
        ..close();
      canvas.drawPath(path, rayPaint);
    }

    // 2. Festive Papel Picado bunting garland draped across top inner edge
    final leftX = inset * 1.45;
    final rightX = size.width - inset * 1.45;
    final span = rightX - leftX;
    if (span > 40) {
      final topY = inset * 1.35;
      final sag = size.height * 0.042;
      final flagHeight = size.height * 0.068;

      // Garland string
      final stringPaint = Paint()
        ..color = sparkleColor.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      final stringPath = Path()
        ..moveTo(leftX, topY)
        ..quadraticBezierTo(
          size.width * 0.5,
          topY + sag * 2,
          rightX,
          topY,
        );
      canvas.drawPath(stringPath, stringPaint);

      // 5 notched papel picado flags hanging along the quadratic curve
      const flagCount = 5;
      for (var i = 0; i < flagCount; i++) {
        final t0 = (i + 0.08) / flagCount;
        final t1 = (i + 0.92) / flagCount;
        final tm = (t0 + t1) * 0.5;
        final p0 = _quadPoint(leftX, rightX, topY, sag, t0);
        final p1 = _quadPoint(leftX, rightX, topY, sag, t1);
        final pm = _quadPoint(leftX, rightX, topY, sag, tm);
        final flagW = (p1.dx - p0.dx).abs();

        final flagPath = Path()
          ..moveTo(p0.dx, p0.dy)
          ..lineTo(p1.dx, p1.dy)
          ..lineTo(p1.dx - flagW * 0.08, p1.dy + flagHeight)
          ..lineTo(pm.dx, pm.dy + flagHeight * 0.76)
          ..lineTo(p0.dx + flagW * 0.08, p0.dy + flagHeight)
          ..close();

        final color = buntingColors[i % buntingColors.length];
        canvas.drawPath(
          flagPath,
          Paint()
            ..color = color.withValues(alpha: 0.92)
            ..style = PaintingStyle.fill,
        );

        // Tiny diamond cutout in the center of each papel picado flag
        final holeCenter = Offset(pm.dx, pm.dy + flagHeight * 0.42);
        final r = (flagW * 0.14).clamp(2.0, 4.5);
        final hole = Path()
          ..moveTo(holeCenter.dx, holeCenter.dy - r)
          ..lineTo(holeCenter.dx + r, holeCenter.dy)
          ..lineTo(holeCenter.dx, holeCenter.dy + r)
          ..lineTo(holeCenter.dx - r, holeCenter.dy)
          ..close();
        canvas.drawPath(
          hole,
          Paint()
            ..color = Colors.black.withValues(alpha: 0.24)
            ..style = PaintingStyle.fill,
        );
      }
    }

    // 3. Four delicate 4-point fiesta stars accenting the inner frame
    final starPaint = Paint()
      ..color = sparkleColor.withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;
    final starRadius = (size.width * 0.024).clamp(4.0, 7.5);
    final starPositions = <Offset>[
      Offset(size.width * 0.19, size.height * 0.30),
      Offset(size.width * 0.81, size.height * 0.30),
      Offset(size.width * 0.18, size.height * 0.76),
      Offset(size.width * 0.82, size.height * 0.76),
    ];
    for (final pos in starPositions) {
      _drawFourPointStar(canvas, pos, starRadius, starPaint);
    }
  }

  Offset _quadPoint(
    double leftX,
    double rightX,
    double topY,
    double sag,
    double t,
  ) {
    final u = 1 - t;
    final x = leftX + (rightX - leftX) * t;
    final y = u * u * topY + 2 * u * t * (topY + sag * 2) + t * t * topY;
    return Offset(x, y);
  }

  void _drawFourPointStar(
    Canvas canvas,
    Offset c,
    double r,
    Paint paint,
  ) {
    final inner = r * 0.32;
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + inner, c.dy - inner)
      ..lineTo(c.dx + r, c.dy)
      ..lineTo(c.dx + inner, c.dy + inner)
      ..lineTo(c.dx, c.dy + r)
      ..lineTo(c.dx - inner, c.dy + inner)
      ..lineTo(c.dx - r, c.dy)
      ..lineTo(c.dx - inner, c.dy - inner)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _FestiveCardBackPainter oldDelegate) {
    return oldDelegate.rayColor != rayColor ||
        oldDelegate.sparkleColor != sparkleColor ||
        oldDelegate.inset != inset ||
        oldDelegate.buntingColors != buntingColors;
  }
}
