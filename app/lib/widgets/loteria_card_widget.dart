import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/deck_theme_style.dart';

class LoteriaCardWidget extends StatelessWidget {
  final int cardNumber;
  final String title;
  final String imagePath;
  final String? fallbackImagePath;
  final DeckThemeStyle themeStyle;
  final bool isMarked;
  final VoidCallback? onTap;

  const LoteriaCardWidget({
    super.key,
    required this.cardNumber,
    required this.title,
    required this.imagePath,
    this.fallbackImagePath,
    this.themeStyle = DeckThemeStyle.classic,
    this.isMarked = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AspectRatio(
        aspectRatio: 2 / 3,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final outerRadius = w * 0.05;
            final frameInset = w * 0.045;

            return Container(
              decoration: BoxDecoration(
                color: themeStyle.backgroundColor,
                borderRadius: BorderRadius.circular(outerRadius),
                border: Border.all(
                  color: themeStyle.outerBorderColor,
                  width: (w * 0.015).clamp(1.0, 4.0),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: w * 0.06,
                    offset: Offset(0, w * 0.02),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(outerRadius - 1),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // 1. Raw Artwork Layer
                    Image.asset(
                      imagePath,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) {
                        final fallback = fallbackImagePath;
                        if (fallback != null && fallback != imagePath) {
                          return Image.asset(
                            fallback,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _PlaceholderArtwork(
                              cardNumber: cardNumber,
                              width: w,
                              backgroundColor: themeStyle.backgroundColor,
                              accentColor: themeStyle.outerBorderColor,
                            ),
                          );
                        }
                        return _PlaceholderArtwork(
                          cardNumber: cardNumber,
                          width: w,
                          backgroundColor: themeStyle.backgroundColor,
                          accentColor: themeStyle.outerBorderColor,
                        );
                      },
                    ),

                    // 2. Subtle vignette so borders & banner stay legible
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.2),
                            Colors.transparent,
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.4),
                          ],
                          stops: const [0.0, 0.2, 0.72, 1.0],
                        ),
                      ),
                    ),

                    // 3. Themed Inner Border + Corner Accents (or Lucha Ring Ropes + Posts)
                    Padding(
                      padding: EdgeInsets.all(frameInset),
                      child: CustomPaint(
                        painter: CardBorderPainter(
                          outerColor: themeStyle.outerBorderColor,
                          innerColor: themeStyle.innerBorderColor,
                          accentColor: themeStyle.cornerAccentColor,
                          strokeWidth: (w * 0.01).clamp(1.0, 3.0),
                          frameStyle: themeStyle.frameStyle,
                        ),
                      ),
                    ),

                    // 4. Top-Left Card Number Badge
                    Positioned(
                      top: frameInset * 1.45,
                      left: frameInset * 1.45,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: w * 0.035,
                          vertical: w * 0.012,
                        ),
                        decoration: BoxDecoration(
                          color: themeStyle.badgeBackgroundColor.withValues(
                            alpha: 0.92,
                          ),
                          borderRadius: BorderRadius.circular(w * 0.025),
                          border: Border.all(
                            color: themeStyle.outerBorderColor,
                            width: (w * 0.008).clamp(0.8, 2.0),
                          ),
                        ),
                        child: Text(
                          '$cardNumber',
                          softWrap: false,
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(
                            color: themeStyle.badgeTextColor,
                            fontSize: (w * 0.075).clamp(9.0, 34.0),
                            fontWeight: FontWeight.w800,
                            fontFamily: themeStyle.fontFamily,
                            height: 1.0,
                          ),
                        ),
                      ),
                    ),

                    // 5. Bottom Title Banner
                    Positioned(
                      left: frameInset * 1.3,
                      right: frameInset * 1.3,
                      bottom: frameInset * 1.3,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: w * 0.03,
                          vertical: w * 0.025,
                        ),
                        decoration: BoxDecoration(
                          color: themeStyle.bannerBackgroundColor,
                          borderRadius: BorderRadius.circular(w * 0.02),
                          border: Border.all(
                            color: themeStyle.outerBorderColor,
                            width: (w * 0.01).clamp(1.0, 2.5),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.35),
                              blurRadius: w * 0.03,
                              offset: Offset(0, w * 0.01),
                            ),
                          ],
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.center,
                          child: Text(
                            title.toUpperCase(),
                            // Keep TextAlign.start + no maxLines inside
                            // FittedBox: non-start alignment with infinite
                            // maxWidth forces TextPainter to re-layout at a
                            // finite maxIntrinsicLineExtent, which can wrap
                            // multi-word titles like "LA MACETA" at sub-pixel
                            // boundaries and drop the second word when
                            // maxLines: 1 is set. FittedBox handles centering.
                            softWrap: false,
                            overflow: TextOverflow.visible,
                            textScaler: TextScaler.noScaling,
                            textAlign: TextAlign.start,
                            style: TextStyle(
                              color: themeStyle.bannerTextColor,
                              fontSize: (w * 0.085).clamp(10.0, 38.0),
                              fontWeight: FontWeight.w900,
                              letterSpacing: w * 0.006,
                              fontFamily: themeStyle.fontFamily,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // 6. Optional Frijolito / Marked Token Overlay
                    if (isMarked)
                      Container(
                        color: Colors.black.withValues(alpha: 0.28),
                        alignment: Alignment.center,
                        child: Container(
                          width: w * 0.36,
                          height: w * 0.36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: themeStyle.tokenColor.withValues(
                              alpha: 0.94,
                            ),
                            border: Border.all(
                              color: themeStyle.tokenBorderColor,
                              width: (w * 0.02).clamp(1.5, 4.0),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.5),
                                blurRadius: w * 0.05,
                              ),
                            ],
                          ),
                          child: Center(
                            child: DeckTokenEmblem(
                              kind: themeStyle.tokenKind,
                              color: themeStyle.tokenIconColor,
                              cutoutColor: themeStyle.tokenColor,
                              size: w * 0.23,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Paints either the traditional double-line Lotería border with 4 corner
/// diamonds or the Lucha Libre triple green-white-red ring ropes + 4 circular
/// gold turnbuckle posts. Shared by [LoteriaCardWidget] and `GritonCardBack`.
class CardBorderPainter extends CustomPainter {
  final Color outerColor;
  final Color innerColor;
  final Color accentColor;
  final double strokeWidth;
  final CardFrameStyle frameStyle;

  CardBorderPainter({
    required this.outerColor,
    required this.innerColor,
    required this.accentColor,
    required this.strokeWidth,
    this.frameStyle = CardFrameStyle.classicDouble,
  });

  static const Color _ringRopeGreen = Color(0xFF009B4D);
  static const Color _ringRopeWhite = Color(0xFFFFFFFF);
  static const Color _ringRopeRed = Color(0xFFE63946);
  static const Color _ringPostRim = Color(0xFF0D1B4C);

  @override
  void paint(Canvas canvas, Size size) {
    if (frameStyle == CardFrameStyle.luchaRing) {
      _paintLuchaRing(canvas, size);
      return;
    }
    if (frameStyle == CardFrameStyle.mesoamericanGreca) {
      _paintMesoamericanGreca(canvas, size);
      return;
    }
    if (frameStyle == CardFrameStyle.vintagePostcard) {
      _paintVintagePostcard(canvas, size);
      return;
    }
    if (frameStyle == CardFrameStyle.talaveraKitchen) {
      _paintTalaveraKitchen(canvas, size);
      return;
    }

    final outerPaint = Paint()
      ..color = outerColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final innerPaint = Paint()
      ..color = innerColor.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * 0.6;

    final accentFill = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;

    final outerRect = Rect.fromLTWH(0, 0, size.width, size.height);
    final innerRect = outerRect.deflate(strokeWidth * 2.5);

    canvas.drawRect(outerRect, outerPaint);
    canvas.drawRect(innerRect, innerPaint);

    final cornerSize = size.width * 0.055;
    final corners = [
      const Offset(0, 0),
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ];

    for (final c in corners) {
      final path = Path()
        ..moveTo(c.dx, c.dy - cornerSize)
        ..lineTo(c.dx + cornerSize, c.dy)
        ..lineTo(c.dx, c.dy + cornerSize)
        ..lineTo(c.dx - cornerSize, c.dy)
        ..close();

      canvas.drawPath(path, accentFill);
      canvas.drawPath(path, outerPaint);
    }
  }

  void _paintVintagePostcard(Canvas canvas, Size size) {
    final outerRect = Rect.fromLTWH(0, 0, size.width, size.height);
    final innerInset = (strokeWidth * 2.3).clamp(2.4, 7.5);
    final innerRect = outerRect.deflate(innerInset);

    // Outer terracotta travel-poster rim
    canvas.drawRect(
      outerRect,
      Paint()
        ..color = outerColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth * 1.15,
    );

    // Inner Pacific indigo hairline with Art Deco notched corners
    final notch = (size.width * 0.052).clamp(4.0, 14.0);
    final notchedPath = Path()
      ..moveTo(innerRect.left + notch, innerRect.top)
      ..lineTo(innerRect.right - notch, innerRect.top)
      ..lineTo(innerRect.right, innerRect.top + notch)
      ..lineTo(innerRect.right, innerRect.bottom - notch)
      ..lineTo(innerRect.right - notch, innerRect.bottom)
      ..lineTo(innerRect.left + notch, innerRect.bottom)
      ..lineTo(innerRect.left, innerRect.bottom - notch)
      ..lineTo(innerRect.left, innerRect.top + notch)
      ..close();
    canvas.drawPath(
      notchedPath,
      Paint()
        ..color = innerColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = (strokeWidth * 0.85).clamp(0.9, 2.4),
    );

    // Brass 4-point Art Deco compass stars tucked into all 4 corners
    final starOuter = (size.width * 0.042).clamp(3.0, 11.0);
    final starInner = starOuter * 0.34;
    final starFill = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;
    final starRim = Paint()
      ..color = innerColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (strokeWidth * 0.45).clamp(0.6, 1.3);

    final corners = <Offset>[
      const Offset(0, 0),
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ];
    for (final c in corners) {
      final star = Path();
      for (var i = 0; i < 8; i++) {
        final angle = -math.pi / 2 + i * (math.pi / 4);
        final r = i.isEven ? starOuter : starInner;
        final x = c.dx + math.cos(angle) * r;
        final y = c.dy + math.sin(angle) * r;
        if (i == 0) {
          star.moveTo(x, y);
        } else {
          star.lineTo(x, y);
        }
      }
      star.close();
      canvas.drawPath(star, starFill);
      canvas.drawPath(star, starRim);
    }
  }

  void _paintTalaveraKitchen(Canvas canvas, Size size) {
    final outerRect = Rect.fromLTWH(0, 0, size.width, size.height);
    final innerInset = (strokeWidth * 2.4).clamp(2.6, 7.5);
    final innerRect = outerRect.deflate(innerInset);

    // Outer chile-guajillo terracotta rim
    canvas.drawRect(
      outerRect,
      Paint()
        ..color = outerColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth * 1.15,
    );

    // Inner cilantro-green ceramic glaze frame
    canvas.drawRect(
      innerRect,
      Paint()
        ..color = innerColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = (strokeWidth * 0.85).clamp(0.9, 2.4),
    );

    // 4 miniature Talavera azulejo corner tiles (cream square + terracotta
    // diamond + sunlit marigold center dot)
    final tileSize = (size.width * 0.068).clamp(4.5, 16.0);
    final half = tileSize * 0.5;
    final tileFill = Paint()
      ..color = const Color(0xFFFDF3E1)
      ..style = PaintingStyle.fill;
    final tileBorder = Paint()
      ..color = innerColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (strokeWidth * 0.55).clamp(0.7, 1.5);
    final diamondFill = Paint()
      ..color = outerColor
      ..style = PaintingStyle.fill;
    final centerDotFill = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;

    final corners = <Offset>[
      const Offset(0, 0),
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ];
    for (final c in corners) {
      final tileRect = Rect.fromCenter(center: c, width: tileSize, height: tileSize);
      canvas.drawRect(tileRect, tileFill);
      canvas.drawRect(tileRect, tileBorder);

      final d = half * 0.66;
      final diamond = Path()
        ..moveTo(c.dx, c.dy - d)
        ..lineTo(c.dx + d, c.dy)
        ..lineTo(c.dx, c.dy + d)
        ..lineTo(c.dx - d, c.dy)
        ..close();
      canvas.drawPath(diamond, diamondFill);
      canvas.drawCircle(c, (half * 0.28).clamp(1.0, 3.2), centerDotFill);
    }
  }

  void _paintLuchaRing(Canvas canvas, Size size) {
    final ropeWidth = (strokeWidth * 1.05).clamp(1.1, 3.2);
    final ropeStep = ropeWidth * 1.45;
    final outerRect = Rect.fromLTWH(0, 0, size.width, size.height);
    final middleRect = outerRect.deflate(ropeStep);
    final innerRect = outerRect.deflate(ropeStep * 2);

    // Subtle dark backing under ropes so the white middle rope pops crisply.
    final shadowPaint = Paint()
      ..color = _ringPostRim.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = ropeWidth * 1.7;
    canvas.drawRect(outerRect, shadowPaint);
    canvas.drawRect(middleRect, shadowPaint);
    canvas.drawRect(innerRect, shadowPaint);

    // Triple Mexican wrestling ring ropes: Green (outer), White (mid), Red (inner)
    canvas.drawRect(
      outerRect,
      Paint()
        ..color = _ringRopeGreen
        ..style = PaintingStyle.stroke
        ..strokeWidth = ropeWidth,
    );
    canvas.drawRect(
      middleRect,
      Paint()
        ..color = _ringRopeWhite
        ..style = PaintingStyle.stroke
        ..strokeWidth = ropeWidth,
    );
    canvas.drawRect(
      innerRect,
      Paint()
        ..color = _ringRopeRed
        ..style = PaintingStyle.stroke
        ..strokeWidth = ropeWidth,
    );

    // 4 circular corner turnbuckle ring posts centered on the middle rope corners
    final postRadius = (size.width * 0.048).clamp(2.8, 12.5);
    final postCorners = <Offset>[
      middleRect.topLeft,
      middleRect.topRight,
      middleRect.bottomLeft,
      middleRect.bottomRight,
    ];
    final postFill = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;
    final postRim = Paint()
      ..color = _ringPostRim
      ..style = PaintingStyle.stroke
      ..strokeWidth = (ropeWidth * 0.75).clamp(1.0, 2.2);
    final postCenterDot = Paint()
      ..color = _ringRopeRed
      ..style = PaintingStyle.fill;

    for (final c in postCorners) {
      canvas.drawCircle(c, postRadius, postFill);
      canvas.drawCircle(c, postRadius, postRim);
      canvas.drawCircle(c, postRadius * 0.36, postCenterDot);
    }
  }

  /// Paints a carved Mesoamerican step-fret (*Xicalcoliuhqui* / *Greca*)
  /// border in Imperial Jade, Burnished Temple Gold, and Obsidian hairline
  /// accents with authentic stepped corner fret medallions.
  void _paintMesoamericanGreca(Canvas canvas, Size size) {
    final outerRect = Rect.fromLTWH(0, 0, size.width, size.height);
    final band = (strokeWidth * 1.3).clamp(1.3, 3.6);
    final innerRect = outerRect.deflate(band * 2.1);

    // Subtle obsidian carved groove behind outer & inner rules
    final obsidianShadow = Paint()
      ..color = const Color(0xFF1A1613).withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = band * 1.45;
    canvas.drawRect(outerRect, obsidianShadow);

    // Imperial jade outer carved band + burnished gold inner rule
    final jadeOuter = Paint()
      ..color = outerColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = band;
    final goldInner = Paint()
      ..color = innerColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (band * 0.72).clamp(0.9, 2.4);

    canvas.drawRect(outerRect, jadeOuter);
    canvas.drawRect(innerRect, goldInner);

    // Mid-edge small carved jade-and-gold stepped temple glyphs
    final midAccent = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;
    final stepSize = (size.width * 0.024).clamp(2.2, 7.0);
    for (final pt in <Offset>[
      Offset(size.width * 0.5, 0),
      Offset(size.width * 0.5, size.height),
      Offset(0, size.height * 0.5),
      Offset(size.width, size.height * 0.5),
    ]) {
      canvas.drawRect(
        Rect.fromCenter(center: pt, width: stepSize * 2.1, height: stepSize),
        Paint()..color = outerColor,
      );
      canvas.drawRect(
        Rect.fromCenter(
          center: pt,
          width: stepSize * 1.1,
          height: stepSize * 0.55,
        ),
        midAccent,
      );
    }

    // 4 stepped Mesoamerican Greca corner blocks
    final cornerOuter = (size.width * 0.088).clamp(5.0, 22.0);
    final cornerMid = cornerOuter * 0.62;
    final cornerCore = cornerOuter * 0.28;
    final blockFill = Paint()
      ..color = outerColor
      ..style = PaintingStyle.fill;
    final goldTrim = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (band * 0.62).clamp(0.8, 2.0);
    final coreFill = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;

    final cornerRects = <Rect>[
      Rect.fromLTWH(-band * 0.3, -band * 0.3, cornerOuter, cornerOuter),
      Rect.fromLTWH(
        size.width - cornerOuter + band * 0.3,
        -band * 0.3,
        cornerOuter,
        cornerOuter,
      ),
      Rect.fromLTWH(
        -band * 0.3,
        size.height - cornerOuter + band * 0.3,
        cornerOuter,
        cornerOuter,
      ),
      Rect.fromLTWH(
        size.width - cornerOuter + band * 0.3,
        size.height - cornerOuter + band * 0.3,
        cornerOuter,
        cornerOuter,
      ),
    ];

    for (final rect in cornerRects) {
      canvas.drawRect(rect, blockFill);
      canvas.drawRect(rect, goldTrim);
      final midRect = Rect.fromCenter(
        center: rect.center,
        width: cornerMid,
        height: cornerMid,
      );
      canvas.drawRect(midRect, goldTrim);
      final coreRect = Rect.fromCenter(
        center: rect.center,
        width: cornerCore,
        height: cornerCore,
      );
      canvas.drawRect(coreRect, coreFill);
    }
  }

  @override
  bool shouldRepaint(covariant CardBorderPainter oldDelegate) =>
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.outerColor != outerColor ||
      oldDelegate.innerColor != innerColor ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.frameStyle != frameStyle;
}

class _PlaceholderArtwork extends StatelessWidget {
  final int cardNumber;
  final double width;
  final Color backgroundColor;
  final Color accentColor;

  const _PlaceholderArtwork({
    required this.cardNumber,
    required this.width,
    required this.backgroundColor,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: backgroundColor,
      alignment: Alignment.center,
      child: Text(
        '#$cardNumber',
        style: TextStyle(
          color: accentColor.withValues(alpha: 0.25),
          fontSize: width * 0.25,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

/// Renders the unified deck token vector (`bean`, `marigold`, or `star`) on a
/// 24×24 unit grid that matches the Party Play web client's SVG paths 1:1.
class DeckTokenEmblem extends StatelessWidget {
  const DeckTokenEmblem({
    super.key,
    required this.kind,
    required this.color,
    required this.cutoutColor,
    required this.size,
  });

  final DeckTokenKind kind;
  final Color color;
  final Color cutoutColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DeckTokenPainter(
          kind: kind,
          color: color,
          cutoutColor: cutoutColor,
        ),
      ),
    );
  }
}

class _DeckTokenPainter extends CustomPainter {
  const _DeckTokenPainter({
    required this.kind,
    required this.color,
    required this.cutoutColor,
  });

  final DeckTokenKind kind;
  final Color color;
  final Color cutoutColor;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 24.0;
    canvas.save();
    canvas.scale(scale, scale);

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final detailPaint = Paint()
      ..color = cutoutColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    switch (kind) {
      case DeckTokenKind.bean:
        // Stylized pinto bean (frijolito) silhouette matching play.js SVG.
        final beanPath = Path()
          ..moveTo(15.8, 4.2)
          ..cubicTo(19.6, 5.2, 21.0, 9.5, 19.0, 14.3)
          ..cubicTo(17.0, 18.9, 12.1, 21.2, 8.1, 19.7)
          ..cubicTo(4.9, 18.5, 3.8, 15.0, 5.3, 11.7)
          ..cubicTo(6.2, 9.7, 8.2, 8.7, 9.6, 7.3)
          ..cubicTo(10.9, 5.9, 12.4, 3.3, 15.8, 4.2)
          ..close();
        canvas.drawPath(beanPath, fillPaint);

        // Concave hilum notch & subtle pinto speckles
        final hilumPaint = Paint()
          ..color = cutoutColor.withValues(alpha: 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round
          ..isAntiAlias = true;
        final hilum = Path()
          ..moveTo(10.6, 8.5)
          ..quadraticBezierTo(9.2, 10.6, 10.4, 12.8);
        canvas.drawPath(hilum, hilumPaint);
        canvas.drawCircle(const Offset(15.2, 9.3), 1.15, detailPaint);
        canvas.drawCircle(const Offset(13.8, 14.8), 1.35, detailPaint);
        canvas.drawCircle(const Offset(9.4, 15.6), 0.95, detailPaint);

      case DeckTokenKind.marigold:
        // Five-petal cempasúchil marigold matching play.js SVG.
        for (var i = 0; i < 5; i++) {
          final angle = -math.pi / 2 + i * (2 * math.pi / 5);
          final cx = 12.0 + math.cos(angle) * 5.2;
          final cy = 12.0 + math.sin(angle) * 5.2;
          canvas.drawCircle(Offset(cx, cy), 4.1, fillPaint);
        }
        canvas.drawCircle(const Offset(12.0, 12.0), 4.2, fillPaint);
        canvas.drawCircle(const Offset(12.0, 12.0), 2.55, detailPaint);

      case DeckTokenKind.star:
        // Five-point championship star matching play.js SVG.
        final starPath = Path();
        for (var i = 0; i < 10; i++) {
          final angle = -math.pi / 2 + i * (math.pi / 5);
          final r = i.isEven ? 9.4 : 4.1;
          final x = 12.0 + math.cos(angle) * r;
          final y = 12.0 + math.sin(angle) * r;
          if (i == 0) {
            starPath.moveTo(x, y);
          } else {
            starPath.lineTo(x, y);
          }
        }
        starPath.close();
        canvas.drawPath(starPath, fillPaint);

      case DeckTokenKind.mask:
        // Stylized Mexican Lucha Libre mask silhouette matching play.js SVG.
        final maskPath = Path()
          ..moveTo(12.0, 2.5)
          ..cubicTo(16.6, 2.5, 19.6, 6.0, 19.4, 11.2)
          ..cubicTo(19.2, 15.8, 16.5, 21.0, 12.0, 21.2)
          ..cubicTo(7.5, 21.0, 4.8, 15.8, 4.6, 11.2)
          ..cubicTo(4.4, 6.0, 7.4, 2.5, 12.0, 2.5)
          ..close();
        canvas.drawPath(maskPath, fillPaint);

        // Forehead diamond emblem
        final crest = Path()
          ..moveTo(12.0, 4.6)
          ..lineTo(13.8, 6.8)
          ..lineTo(12.0, 8.8)
          ..lineTo(10.2, 6.8)
          ..close();
        canvas.drawPath(crest, detailPaint);

        // Winged almond eye cutouts
        final leftEye = Path()
          ..moveTo(6.6, 10.6)
          ..quadraticBezierTo(8.6, 9.3, 10.6, 11.0)
          ..quadraticBezierTo(8.8, 12.6, 6.6, 10.6)
          ..close();
        final rightEye = Path()
          ..moveTo(17.4, 10.6)
          ..quadraticBezierTo(15.4, 9.3, 13.4, 11.0)
          ..quadraticBezierTo(15.2, 12.6, 17.4, 10.6)
          ..close();
        canvas.drawPath(leftEye, detailPaint);
        canvas.drawPath(rightEye, detailPaint);

        // Open mouth oval cutout
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(12.0, 16.5), width: 5.2, height: 3.0),
          detailPaint,
        );

      case DeckTokenKind.coin:
        // Stepped 8-bit arcade gold coin silhouette matching play.js SVG.
        final pixelPaint = Paint()
          ..color = color
          ..style = PaintingStyle.fill
          ..isAntiAlias = false;
        final shinePaint = Paint()
          ..color = const Color(0xFFFFF5D6)
          ..style = PaintingStyle.fill
          ..isAntiAlias = false;
        // Outer stepped octagonal rim (2px pixel grid on 24x24)
        canvas.drawRect(const Rect.fromLTWH(8, 2, 8, 2), pixelPaint);
        canvas.drawRect(const Rect.fromLTWH(6, 4, 2, 2), pixelPaint);
        canvas.drawRect(const Rect.fromLTWH(16, 4, 2, 2), pixelPaint);
        canvas.drawRect(const Rect.fromLTWH(4, 6, 2, 12), pixelPaint);
        canvas.drawRect(const Rect.fromLTWH(18, 6, 2, 12), pixelPaint);
        canvas.drawRect(const Rect.fromLTWH(6, 18, 2, 2), pixelPaint);
        canvas.drawRect(const Rect.fromLTWH(16, 18, 2, 2), pixelPaint);
        canvas.drawRect(const Rect.fromLTWH(8, 20, 8, 2), pixelPaint);
        // Vertical arcade coin slot + bright pixel glint
        canvas.drawRect(const Rect.fromLTWH(11, 7, 2, 10), pixelPaint);
        canvas.drawRect(const Rect.fromLTWH(8, 6, 2, 4), shinePaint);
        canvas.drawRect(const Rect.fromLTWH(10, 6, 2, 2), shinePaint);

      case DeckTokenKind.jadeSun:
        // Carved Mesoamerican Jade Sun Medallion matching play.js SVG.
        // 8 triangular solar rays radiating around the central temple sun ring
        for (var i = 0; i < 8; i++) {
          final a = -math.pi / 2 + i * (math.pi / 4);
          final tipX = 12.0 + math.cos(a) * 10.1;
          final tipY = 12.0 + math.sin(a) * 10.1;
          final leftX = 12.0 + math.cos(a - 0.24) * 6.4;
          final leftY = 12.0 + math.sin(a - 0.24) * 6.4;
          final rightX = 12.0 + math.cos(a + 0.24) * 6.4;
          final rightY = 12.0 + math.sin(a + 0.24) * 6.4;
          final ray = Path()
            ..moveTo(tipX, tipY)
            ..lineTo(leftX, leftY)
            ..lineTo(rightX, rightY)
            ..close();
          canvas.drawPath(ray, fillPaint);
        }
        // Central carved solar disc with nested jade cutout ring + golden core
        canvas.drawCircle(const Offset(12.0, 12.0), 6.2, fillPaint);
        canvas.drawCircle(const Offset(12.0, 12.0), 4.0, detailPaint);
        canvas.drawCircle(const Offset(12.0, 12.0), 2.3, fillPaint);

      case DeckTokenKind.compassStamp:
        // Vintage Travel Passport Compass Rose matching play.js SVG.
        final ringPaint = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4;
        canvas.drawCircle(const Offset(12.0, 12.0), 9.2, ringPaint);
        // 8-point compass rose (long cardinal N/E/S/W points, shorter diagonals)
        final compass = Path();
        for (var i = 0; i < 16; i++) {
          final a = -math.pi / 2 + i * (math.pi / 8);
          final double r;
          if (i % 4 == 0) {
            r = 8.4; // Cardinal tips
          } else if (i % 2 == 0) {
            r = 5.4; // Diagonal tips
          } else {
            r = 2.6; // Inner valleys
          }
          final x = 12.0 + math.cos(a) * r;
          final y = 12.0 + math.sin(a) * r;
          if (i == 0) {
            compass.moveTo(x, y);
          } else {
            compass.lineTo(x, y);
          }
        }
        compass.close();
        canvas.drawPath(compass, fillPaint);
        canvas.drawCircle(const Offset(12.0, 12.0), 1.9, detailPaint);

      case DeckTokenKind.chilePepper:
        // Stylized curved Mexican Chile Pepper with stem matching play.js SVG.
        final pepper = Path()
          ..moveTo(15.2, 6.2)
          ..cubicTo(17.9, 6.9, 18.8, 10.2, 17.0, 14.1)
          ..cubicTo(15.1, 18.0, 10.6, 20.4, 5.4, 19.6)
          ..cubicTo(4.6, 19.5, 4.5, 18.4, 5.3, 18.0)
          ..cubicTo(8.5, 16.5, 10.6, 14.3, 11.4, 11.4)
          ..cubicTo(12.0, 9.2, 12.6, 5.6, 15.2, 6.2)
          ..close();
        canvas.drawPath(pepper, fillPaint);

        // Curved top stem + little calyx cap
        final stemPaint = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.65
          ..strokeCap = StrokeCap.round;
        final stem = Path()
          ..moveTo(15.2, 6.2)
          ..quadraticBezierTo(16.4, 3.8, 18.6, 3.4);
        canvas.drawPath(stem, stemPaint);

        // Crisp specular glint along the curved pepper body
        final glint = Path()
          ..moveTo(14.5, 9.2)
          ..quadraticBezierTo(14.0, 13.0, 10.6, 15.8);
        canvas.drawPath(
          glint,
          Paint()
            ..color = cutoutColor.withValues(alpha: 0.72)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.25
            ..strokeCap = StrokeCap.round,
        );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DeckTokenPainter oldDelegate) {
    return oldDelegate.kind != kind ||
        oldDelegate.color != color ||
        oldDelegate.cutoutColor != cutoutColor;
  }
}
