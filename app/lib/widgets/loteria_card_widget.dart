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

                    // 3. Themed Inner Border + Corner Accents
                    Padding(
                      padding: EdgeInsets.all(frameInset),
                      child: CustomPaint(
                        painter: _CardBorderPainter(
                          outerColor: themeStyle.outerBorderColor,
                          innerColor: themeStyle.innerBorderColor,
                          accentColor: themeStyle.cornerAccentColor,
                          strokeWidth: (w * 0.01).clamp(1.0, 3.0),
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
                          child: Text(
                            title.toUpperCase(),
                            maxLines: 1,
                            textAlign: TextAlign.center,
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
                          child: Icon(
                            themeStyle.tokenIcon,
                            color: themeStyle.tokenIconColor,
                            size: w * 0.2,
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

class _CardBorderPainter extends CustomPainter {
  final Color outerColor;
  final Color innerColor;
  final Color accentColor;
  final double strokeWidth;

  _CardBorderPainter({
    required this.outerColor,
    required this.innerColor,
    required this.accentColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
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

  @override
  bool shouldRepaint(covariant _CardBorderPainter oldDelegate) =>
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.outerColor != outerColor ||
      oldDelegate.innerColor != innerColor ||
      oldDelegate.accentColor != accentColor;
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
