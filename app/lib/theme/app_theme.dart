import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/app_appearance_theme.dart';

/// Geometric shape personality for each Mexican heritage app theme.
enum ThemeShapeStyle {
  /// Papel & Tinta: classic soft editorial bookbinders' rounded rectangles.
  editorialSoft,

  /// Espresso & Ink: sleek architectural bistro rectangles & tailored tags.
  bistroTailored,

  /// Talavera Daylight: crisp hand-painted Puebla ceramic tile corners.
  ceramicTile,

  /// Jade Oaxaca: 45°-chamfered carved Mesoamerican stone blocks (zero pills).
  carvedStoneBevel,

  /// Noche de Fiesta: hanging scalloped papel picado flags & festive curves.
  fiestaPill,
}

/// Custom [OutlinedBorder] shaped like a hanging Mexican **papel picado**
/// banner: a crisp straight top edge (as if strung along a fiesta cord) with
/// a gently scalloped hand-cut bottom hem and optional delicate side *calado*
/// corner accents.
class PapelPicadoBorder extends OutlinedBorder {
  const PapelPicadoBorder({
    super.side = BorderSide.none,
    this.topRadius = 3.5,
    this.scallopDepth = 3.2,
    this.scallopSpan = 13.0,
    this.showCutouts = true,
  });

  final double topRadius;
  final double scallopDepth;
  final double scallopSpan;
  final bool showCutouts;

  @override
  OutlinedBorder copyWith({
    BorderSide? side,
    double? topRadius,
    double? scallopDepth,
    double? scallopSpan,
    bool? showCutouts,
  }) {
    return PapelPicadoBorder(
      side: side ?? this.side,
      topRadius: topRadius ?? this.topRadius,
      scallopDepth: scallopDepth ?? this.scallopDepth,
      scallopSpan: scallopSpan ?? this.scallopSpan,
      showCutouts: showCutouts ?? this.showCutouts,
    );
  }

  @override
  ShapeBorder scale(double t) {
    return PapelPicadoBorder(
      side: side.scale(t),
      topRadius: topRadius * t,
      scallopDepth: scallopDepth * t,
      scallopSpan: math.max(4.0, scallopSpan * t),
      showCutouts: showCutouts,
    );
  }

  Path _buildPath(Rect rect) {
    if (rect.width <= 0 || rect.height <= 0) {
      return Path()..addRect(rect);
    }
    final r = math.min(topRadius, math.min(rect.width * 0.2, rect.height * 0.25));
    final d = math.min(scallopDepth, rect.height * 0.16);
    final yScallopBase = rect.bottom - d;
    final count = (rect.width / scallopSpan).round().clamp(3, 18);
    final segW = rect.width / count;

    final path = Path()
      ..moveTo(rect.left + r, rect.top)
      ..lineTo(rect.right - r, rect.top)
      ..quadraticBezierTo(rect.right, rect.top, rect.right, rect.top + r)
      ..lineTo(rect.right, yScallopBase);

    // Scalloped hanging bottom hem: stays strictly inside [rect] while curving
    // smoothly down to rect.bottom at each scallop apex.
    for (var i = 0; i < count; i++) {
      final x0 = rect.right - i * segW;
      final x1 = rect.right - (i + 1) * segW;
      final xm = (x0 + x1) * 0.5;
      path.quadraticBezierTo(xm, yScallopBase + d * 2.0, x1, yScallopBase);
    }

    path
      ..lineTo(rect.left, rect.top + r)
      ..quadraticBezierTo(rect.left, rect.top, rect.left + r, rect.top)
      ..close();
    return path;
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    final inset = side.strokeInset;
    final inner = inset > 0 ? rect.deflate(inset) : rect;
    return _buildPath(inner);
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _buildPath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (rect.isEmpty) {
      return;
    }

    // Subtle hanging fiesta string highlight along the top edge & tiny corner
    // calado diamond accents on full-sized buttons (never overlapping labels).
    if (showCutouts && rect.width >= 68 && rect.height >= 34) {
      final highlightColor = side.style == BorderStyle.solid && side.width > 0
          ? side.color.withValues(alpha: 0.72)
          : Colors.white.withValues(alpha: 0.28);
      canvas.drawLine(
        Offset(rect.left + topRadius + 2, rect.top + 1.5),
        Offset(rect.right - topRadius - 2, rect.top + 1.5),
        Paint()
          ..color = highlightColor
          ..strokeWidth = 1.0,
      );

      final diamondPaint = Paint()
        ..color = side.style == BorderStyle.solid && side.width > 0
            ? side.color.withValues(alpha: 0.45)
            : Colors.white.withValues(alpha: 0.22);
      final cy = rect.top + (rect.height - scallopDepth) * 0.5;
      const ds = 2.4;
      for (final cx in <double>[rect.left + 5.0, rect.right - 5.0]) {
        final diamond = Path()
          ..moveTo(cx, cy - ds)
          ..lineTo(cx + ds, cy)
          ..lineTo(cx, cy + ds)
          ..lineTo(cx - ds, cy)
          ..close();
        canvas.drawPath(diamond, diamondPaint);
      }
    }

    if (side.style == BorderStyle.solid && side.width > 0) {
      final strokeRect = rect.deflate(side.strokeInset);
      canvas.drawPath(
        _buildPath(strokeRect),
        side.toPaint(),
      );
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is PapelPicadoBorder &&
        other.side == side &&
        other.topRadius == topRadius &&
        other.scallopDepth == scallopDepth &&
        other.scallopSpan == scallopSpan &&
        other.showCutouts == showCutouts;
  }

  @override
  int get hashCode =>
      Object.hash(side, topRadius, scallopDepth, scallopSpan, showCutouts);
}

/// Custom [OutlinedBorder] evoking a kiln-fired Puebla **Talavera** (*azulejo*)
/// ceramic tile: crisp `4px` tile corners, a subtle glossy porcelain top-edge
/// sheen and bottom glaze shade, a delicate hand-painted inner glaze frame,
/// and 4 miniature corner *azulejo* flourishes.
class TalaveraTileBorder extends OutlinedBorder {
  const TalaveraTileBorder({
    super.side = BorderSide.none,
    this.radius = 4.0,
    this.innerLineColor,
    this.cornerAccentColor,
    this.showInnerFrame = true,
    this.showGlazeSheen = true,
  });

  final double radius;
  final Color? innerLineColor;
  final Color? cornerAccentColor;
  final bool showInnerFrame;
  final bool showGlazeSheen;

  @override
  OutlinedBorder copyWith({
    BorderSide? side,
    double? radius,
    Color? innerLineColor,
    Color? cornerAccentColor,
    bool? showInnerFrame,
    bool? showGlazeSheen,
  }) {
    return TalaveraTileBorder(
      side: side ?? this.side,
      radius: radius ?? this.radius,
      innerLineColor: innerLineColor ?? this.innerLineColor,
      cornerAccentColor: cornerAccentColor ?? this.cornerAccentColor,
      showInnerFrame: showInnerFrame ?? this.showInnerFrame,
      showGlazeSheen: showGlazeSheen ?? this.showGlazeSheen,
    );
  }

  @override
  ShapeBorder scale(double t) {
    return TalaveraTileBorder(
      side: side.scale(t),
      radius: radius * t,
      innerLineColor: innerLineColor,
      cornerAccentColor: cornerAccentColor,
      showInnerFrame: showInnerFrame,
      showGlazeSheen: showGlazeSheen,
    );
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    final inset = side.strokeInset;
    final inner = inset > 0 ? rect.deflate(inset) : rect;
    return Path()
      ..addRRect(RRect.fromRectAndRadius(inner, Radius.circular(radius)));
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    return Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (rect.isEmpty) {
      return;
    }

    // Subtle kiln-fired glossy porcelain rim bevel (top/left specular sheen +
    // bottom/right cobalt glaze depth) so buttons feel like tactile ceramic tiles.
    if (showGlazeSheen && rect.width >= 20 && rect.height >= 16) {
      final inset = math.max(1.1, side.width * 0.7);
      final topY = rect.top + inset;
      final bottomY = rect.bottom - inset;
      final leftX = rect.left + inset;
      final rightX = rect.right - inset;
      final cornerPad = math.min(radius, rect.width * 0.2);

      canvas.drawLine(
        Offset(rect.left + cornerPad, topY),
        Offset(rect.right - cornerPad, topY),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.44)
          ..strokeWidth = 1.2,
      );
      canvas.drawLine(
        Offset(leftX, rect.top + cornerPad),
        Offset(leftX, rect.bottom - cornerPad),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.24)
          ..strokeWidth = 0.8,
      );
      canvas.drawLine(
        Offset(rect.left + cornerPad, bottomY),
        Offset(rect.right - cornerPad, bottomY),
        Paint()
          ..color = const Color(0xFF0E2B54).withValues(alpha: 0.22)
          ..strokeWidth = 1.2,
      );
      canvas.drawLine(
        Offset(rightX, rect.top + cornerPad),
        Offset(rightX, rect.bottom - cornerPad),
        Paint()
          ..color = const Color(0xFF0E2B54).withValues(alpha: 0.14)
          ..strokeWidth = 0.8,
      );
    }

    // Hand-painted Puebla inner glaze hairline + 4-corner azulejo flourishes
    // tucked cleanly inside the corner margin (never overlapping text/icons).
    if (showInnerFrame && rect.width >= 56 && rect.height >= 34) {
      final frameColor = innerLineColor ??
          (side.style == BorderStyle.solid && side.width > 0
              ? side.color.withValues(alpha: 0.35)
              : const Color(0xFFF3C45B).withValues(alpha: 0.55));
      final innerRect = rect.deflate(3.4);
      final innerR = math.max(1.0, radius - 1.5);
      canvas.drawRRect(
        RRect.fromRectAndRadius(innerRect, Radius.circular(innerR)),
        Paint()
          ..color = frameColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.85,
      );

      final dotColor = cornerAccentColor ?? frameColor;
      final dotPaint = Paint()..color = dotColor;
      const ds = 1.75;
      final corners = <Offset>[
        Offset(innerRect.left + 1.8, innerRect.top + 1.8),
        Offset(innerRect.right - 1.8, innerRect.top + 1.8),
        Offset(innerRect.left + 1.8, innerRect.bottom - 1.8),
        Offset(innerRect.right - 1.8, innerRect.bottom - 1.8),
      ];
      for (final c in corners) {
        final diamond = Path()
          ..moveTo(c.dx, c.dy - ds)
          ..lineTo(c.dx + ds, c.dy)
          ..lineTo(c.dx, c.dy + ds)
          ..lineTo(c.dx - ds, c.dy)
          ..close();
        canvas.drawPath(diamond, dotPaint);
      }
    }

    if (side.style == BorderStyle.solid && side.width > 0) {
      final strokeRect = rect.deflate(side.strokeInset);
      canvas.drawRRect(
        RRect.fromRectAndRadius(strokeRect, Radius.circular(radius)),
        side.toPaint(),
      );
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is TalaveraTileBorder &&
        other.side == side &&
        other.radius == radius &&
        other.innerLineColor == innerLineColor &&
        other.cornerAccentColor == cornerAccentColor &&
        other.showInnerFrame == showInnerFrame &&
        other.showGlazeSheen == showGlazeSheen;
  }

  @override
  int get hashCode => Object.hash(
        side,
        radius,
        innerLineColor,
        cornerAccentColor,
        showInnerFrame,
        showGlazeSheen,
      );
}

/// Subtle signature chrome ornament painted along AppBars & tabletop frames.
enum ThemeCraftAccent {
  editorialHairline,
  bistroBrassRule,
  talaveraDoubleGlaze,
  oaxacaGrecaCarving,
  fiestaGlowRibbon,
}

/// Theme-matched Material icon family (Outlined, Sharp, or Rounded) preserving
/// universal recognizability while reinforcing each theme's geometry.
@immutable
class LoteriaThemeIcons {
  const LoteriaThemeIcons._({
    required this.griton,
    required this.gritonSelected,
    required this.tabla,
    required this.tablaSelected,
    required this.settings,
    required this.settingsSelected,
    required this.play,
    required this.pause,
    required this.refresh,
    required this.replayAudio,
    required this.history,
    required this.fullscreen,
    required this.bigScreen,
    required this.bigScreenActive,
    required this.rapidFire,
    required this.speed,
    required this.audioDicho,
    required this.audioName,
    required this.audioMute,
    required this.dropdown,
    required this.clear,
    required this.shuffle,
    required this.print,
    required this.trophy,
    required this.verified,
    required this.decks,
    required this.appearance,
    required this.matchSystem,
    required this.chevronRight,
  });

  final IconData griton;
  final IconData gritonSelected;
  final IconData tabla;
  final IconData tablaSelected;
  final IconData settings;
  final IconData settingsSelected;
  final IconData play;
  final IconData pause;
  final IconData refresh;
  final IconData replayAudio;
  final IconData history;
  final IconData fullscreen;
  final IconData bigScreen;
  final IconData bigScreenActive;
  final IconData rapidFire;
  final IconData speed;
  final IconData audioDicho;
  final IconData audioName;
  final IconData audioMute;
  final IconData dropdown;
  final IconData clear;
  final IconData shuffle;
  final IconData print;
  final IconData trophy;
  final IconData verified;
  final IconData decks;
  final IconData appearance;
  final IconData matchSystem;
  final IconData chevronRight;

  /// Fine-ink outlined icons for Papel & Tinta, Espresso & Ink, and Talavera.
  static const LoteriaThemeIcons editorial = LoteriaThemeIcons._(
    griton: Icons.campaign_outlined,
    gritonSelected: Icons.campaign,
    tabla: Icons.grid_view_outlined,
    tablaSelected: Icons.grid_view,
    settings: Icons.settings_outlined,
    settingsSelected: Icons.settings,
    play: Icons.play_arrow,
    pause: Icons.pause,
    refresh: Icons.refresh,
    replayAudio: Icons.volume_up_outlined,
    history: Icons.history,
    fullscreen: Icons.fullscreen,
    bigScreen: Icons.present_to_all_outlined,
    bigScreenActive: Icons.present_to_all,
    rapidFire: Icons.bolt,
    speed: Icons.timer_outlined,
    audioDicho: Icons.record_voice_over_outlined,
    audioName: Icons.volume_up_outlined,
    audioMute: Icons.volume_off_outlined,
    dropdown: Icons.keyboard_arrow_down,
    clear: Icons.cleaning_services_outlined,
    shuffle: Icons.shuffle,
    print: Icons.print_outlined,
    trophy: Icons.emoji_events,
    verified: Icons.verified_outlined,
    decks: Icons.style_outlined,
    appearance: Icons.palette_outlined,
    matchSystem: Icons.brightness_auto_outlined,
    chevronRight: Icons.chevron_right,
  );

  /// Chiseled angular sharp icons for Jade Oaxaca carved stone blocks.
  static const LoteriaThemeIcons sharp = LoteriaThemeIcons._(
    griton: Icons.campaign_sharp,
    gritonSelected: Icons.campaign_sharp,
    tabla: Icons.grid_view_sharp,
    tablaSelected: Icons.grid_view_sharp,
    settings: Icons.settings_sharp,
    settingsSelected: Icons.settings_sharp,
    play: Icons.play_arrow_sharp,
    pause: Icons.pause_sharp,
    refresh: Icons.refresh_sharp,
    replayAudio: Icons.volume_up_sharp,
    history: Icons.history_sharp,
    fullscreen: Icons.fullscreen_sharp,
    bigScreen: Icons.present_to_all_sharp,
    bigScreenActive: Icons.present_to_all_sharp,
    rapidFire: Icons.bolt_sharp,
    speed: Icons.timer_sharp,
    audioDicho: Icons.record_voice_over_sharp,
    audioName: Icons.volume_up_sharp,
    audioMute: Icons.volume_off_sharp,
    dropdown: Icons.keyboard_arrow_down_sharp,
    clear: Icons.cleaning_services_sharp,
    shuffle: Icons.shuffle_sharp,
    print: Icons.print_sharp,
    trophy: Icons.emoji_events_sharp,
    verified: Icons.verified_sharp,
    decks: Icons.style_sharp,
    appearance: Icons.palette_sharp,
    matchSystem: Icons.brightness_auto_sharp,
    chevronRight: Icons.chevron_right_sharp,
  );

  /// Friendly chunky rounded icons for Noche de Fiesta.
  static const LoteriaThemeIcons rounded = LoteriaThemeIcons._(
    griton: Icons.campaign_rounded,
    gritonSelected: Icons.campaign_rounded,
    tabla: Icons.grid_view_rounded,
    tablaSelected: Icons.grid_view_rounded,
    settings: Icons.settings_rounded,
    settingsSelected: Icons.settings_rounded,
    play: Icons.play_arrow_rounded,
    pause: Icons.pause_rounded,
    refresh: Icons.refresh_rounded,
    replayAudio: Icons.volume_up_rounded,
    history: Icons.history_rounded,
    fullscreen: Icons.fullscreen_rounded,
    bigScreen: Icons.present_to_all_rounded,
    bigScreenActive: Icons.present_to_all_rounded,
    rapidFire: Icons.bolt_rounded,
    speed: Icons.timer_rounded,
    audioDicho: Icons.record_voice_over_rounded,
    audioName: Icons.volume_up_rounded,
    audioMute: Icons.volume_off_rounded,
    dropdown: Icons.keyboard_arrow_down_rounded,
    clear: Icons.cleaning_services_rounded,
    shuffle: Icons.shuffle_rounded,
    print: Icons.print_rounded,
    trophy: Icons.emoji_events_rounded,
    verified: Icons.verified_rounded,
    decks: Icons.style_rounded,
    appearance: Icons.palette_rounded,
    matchSystem: Icons.brightness_auto_rounded,
    chevronRight: Icons.chevron_right_rounded,
  );
}

/// Semantic theme color, typography, shape, icon, and surface-craft tokens
/// exposed via `ThemeExtension` so every screen, button, pill, tabletop mat,
/// dialog, and Full-Screen spotlight transforms cohesively across all 5 themes.
@immutable
class LoteriaThemeColors extends ThemeExtension<LoteriaThemeColors> {
  const LoteriaThemeColors({
    required this.isDark,
    required this.canvas,
    required this.surface,
    required this.mat,
    required this.softSurface,
    required this.border,
    required this.ink,
    required this.mutedInk,
    required this.accent,
    required this.onAccent,
    required this.accentContainer,
    required this.onAccentContainer,
    required this.secondaryAccent,
    required this.onSecondaryAccent,
    required this.spotlightBg,
    required this.spotlightSurface,
    required this.spotlightInk,
    required this.spotlightMutedInk,
    required this.stageStart,
    required this.stageEnd,
    required this.displayFontFamily,
    required this.displayFontWeight,
    required this.displayLetterSpacing,
    required this.shapeStyle,
    required this.craftAccent,
    required this.borderWidth,
    required this.craftLabel,
    this.festivePalette = const <Color>[],
  });

  final bool isDark;
  final Color canvas;
  final Color surface;
  final Color mat;
  final Color softSurface;
  final Color border;
  final Color ink;
  final Color mutedInk;
  final Color accent;
  final Color onAccent;
  final Color accentContainer;
  final Color onAccentContainer;
  final Color secondaryAccent;
  final Color onSecondaryAccent;
  final Color spotlightBg;
  final Color spotlightSurface;
  final Color spotlightInk;
  final Color spotlightMutedInk;
  final Color stageStart;
  final Color stageEnd;

  /// Bundled offline display font family (`Fraunces`, `DMSerifDisplay`,
  /// `EBGaramond`, `Cinzel`, `Fredoka`).
  final String displayFontFamily;
  final FontWeight displayFontWeight;
  final double displayLetterSpacing;

  /// Button, card, pill, and dialog geometric shape personality.
  final ThemeShapeStyle shapeStyle;

  /// Signature hairline/border ornament for AppBars & tabletop mats.
  final ThemeCraftAccent craftAccent;
  final double borderWidth;

  /// Short human-readable craft badge shown in Settings > Appearance.
  final String craftLabel;

  /// Optional expanded multi-color papel picado palette (used by
  /// **Noche de Fiesta** so buttons, pills, and the AppBar bunting shimmer
  /// across 6 authentic fiesta colors instead of a single pink hue).
  final List<Color> festivePalette;

  bool get hasFestivePalette => festivePalette.isNotEmpty;

  /// Picks a curated fiesta accent for secondary buttons/pills when the active
  /// theme defines a multi-color [festivePalette]; otherwise returns [fallback]
  /// untouched so single/dual-accent heritage themes keep their exact restraint.
  Color festiveSlot(int slot, {required Color fallback}) {
    if (festivePalette.isEmpty) {
      return fallback;
    }
    return festivePalette[slot % festivePalette.length];
  }

  LoteriaThemeIcons get icons => switch (shapeStyle) {
        ThemeShapeStyle.carvedStoneBevel => LoteriaThemeIcons.sharp,
        ThemeShapeStyle.fiestaPill => LoteriaThemeIcons.rounded,
        _ => LoteriaThemeIcons.editorial,
      };

  /// Corner radius for simple clips & splash masks.
  BorderRadius get cardBorderRadius => switch (shapeStyle) {
        ThemeShapeStyle.editorialSoft => BorderRadius.circular(14),
        ThemeShapeStyle.bistroTailored => BorderRadius.circular(12),
        ThemeShapeStyle.ceramicTile => BorderRadius.circular(6),
        ThemeShapeStyle.carvedStoneBevel => BorderRadius.circular(4),
        ThemeShapeStyle.fiestaPill => BorderRadius.circular(20),
      };

  BorderRadius get pillBorderRadius => switch (shapeStyle) {
        ThemeShapeStyle.editorialSoft => BorderRadius.circular(999),
        ThemeShapeStyle.bistroTailored => BorderRadius.circular(8),
        ThemeShapeStyle.ceramicTile => BorderRadius.circular(4),
        ThemeShapeStyle.carvedStoneBevel => BorderRadius.circular(2),
        ThemeShapeStyle.fiestaPill => BorderRadius.circular(999),
      };

  OutlinedBorder buttonShape({BorderSide side = BorderSide.none}) {
    return switch (shapeStyle) {
      ThemeShapeStyle.editorialSoft => RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: side,
        ),
      ThemeShapeStyle.bistroTailored => RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(9),
          side: side,
        ),
      ThemeShapeStyle.ceramicTile => TalaveraTileBorder(
          radius: 4.0,
          side: side,
          innerLineColor: side.style == BorderStyle.solid && side.width > 0
              ? accent.withValues(alpha: 0.28)
              : secondaryAccent.withValues(alpha: 0.62),
          cornerAccentColor: side.style == BorderStyle.solid && side.width > 0
              ? secondaryAccent.withValues(alpha: 0.78)
              : const Color(0xFFF6CE71).withValues(alpha: 0.9),
          showInnerFrame: true,
          showGlazeSheen: true,
        ),
      ThemeShapeStyle.carvedStoneBevel => BeveledRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: side,
        ),
      ThemeShapeStyle.fiestaPill => PapelPicadoBorder(
          side: side,
          topRadius: 3.5,
          scallopDepth: 3.2,
          scallopSpan: 13.0,
          showCutouts: true,
        ),
    };
  }

  OutlinedBorder cardShape({Color? borderColor, double? borderWidth}) {
    final side = BorderSide(
      color: borderColor ?? border,
      width: borderWidth ?? this.borderWidth,
    );
    return switch (shapeStyle) {
      ThemeShapeStyle.editorialSoft => RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: side,
        ),
      ThemeShapeStyle.bistroTailored => RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: side,
        ),
      ThemeShapeStyle.ceramicTile => TalaveraTileBorder(
          radius: 5.0,
          side: side,
          innerLineColor: accent.withValues(alpha: 0.16),
          cornerAccentColor: secondaryAccent.withValues(alpha: 0.65),
          showInnerFrame: true,
          showGlazeSheen: true,
        ),
      ThemeShapeStyle.carvedStoneBevel => BeveledRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: side,
        ),
      ThemeShapeStyle.fiestaPill => RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: side,
        ),
    };
  }

  OutlinedBorder pillShape({Color? borderColor, double? borderWidth}) {
    final side = borderColor == null
        ? BorderSide.none
        : BorderSide(
            color: borderColor,
            width: borderWidth ?? this.borderWidth,
          );
    return switch (shapeStyle) {
      ThemeShapeStyle.editorialSoft => StadiumBorder(side: side),
      ThemeShapeStyle.bistroTailored => RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: side,
        ),
      ThemeShapeStyle.ceramicTile => TalaveraTileBorder(
          radius: 3.0,
          side: side,
          showInnerFrame: false,
          showGlazeSheen: true,
        ),
      ThemeShapeStyle.carvedStoneBevel => BeveledRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: side,
        ),
      ThemeShapeStyle.fiestaPill => PapelPicadoBorder(
          side: side,
          topRadius: 2.5,
          scallopDepth: 2.3,
          scallopSpan: 9.5,
          showCutouts: false,
        ),
    };
  }

  OutlinedBorder dialogShape({Color? borderColor, double? borderWidth}) {
    final side = BorderSide(
      color: borderColor ?? border,
      width: borderWidth ?? this.borderWidth,
    );
    return switch (shapeStyle) {
      ThemeShapeStyle.editorialSoft => RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: side,
        ),
      ThemeShapeStyle.bistroTailored => RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: side,
        ),
      ThemeShapeStyle.ceramicTile => TalaveraTileBorder(
          radius: 5.0,
          side: side,
          innerLineColor: accent.withValues(alpha: 0.22),
          cornerAccentColor: secondaryAccent.withValues(alpha: 0.75),
          showInnerFrame: true,
          showGlazeSheen: true,
        ),
      ThemeShapeStyle.carvedStoneBevel => BeveledRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: side,
        ),
      ThemeShapeStyle.fiestaPill => RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: side,
        ),
    };
  }

  OutlinedBorder tablaMatShape({
    required Color borderColor,
    required double borderWidth,
  }) {
    final side = BorderSide(color: borderColor, width: borderWidth);
    return switch (shapeStyle) {
      ThemeShapeStyle.editorialSoft => RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: side,
        ),
      ThemeShapeStyle.bistroTailored => RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: side,
        ),
      ThemeShapeStyle.ceramicTile => TalaveraTileBorder(
          radius: 5.0,
          side: side,
          innerLineColor: accent.withValues(alpha: 0.26),
          cornerAccentColor: secondaryAccent.withValues(alpha: 0.85),
          showInnerFrame: true,
          showGlazeSheen: true,
        ),
      ThemeShapeStyle.carvedStoneBevel => BeveledRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: side,
        ),
      ThemeShapeStyle.fiestaPill => RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: side,
        ),
    };
  }

  OutlinedBorder get navIndicatorShape => switch (shapeStyle) {
        ThemeShapeStyle.editorialSoft => const StadiumBorder(),
        ThemeShapeStyle.bistroTailored => RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ThemeShapeStyle.ceramicTile => TalaveraTileBorder(
            radius: 3.5,
            side: BorderSide(
              color: accent.withValues(alpha: 0.4),
              width: 1.0,
            ),
            showInnerFrame: false,
            showGlazeSheen: true,
          ),
        ThemeShapeStyle.carvedStoneBevel => BeveledRectangleBorder(
            borderRadius: BorderRadius.circular(7),
            side: BorderSide(
              color: secondaryAccent.withValues(alpha: 0.72),
              width: 1.2,
            ),
          ),
        ThemeShapeStyle.fiestaPill => const PapelPicadoBorder(
            topRadius: 3.0,
            scallopDepth: 2.6,
            scallopSpan: 10.5,
            showCutouts: false,
          ),
      };

  static LoteriaThemeColors of(BuildContext context) {
    return Theme.of(context).extension<LoteriaThemeColors>() ??
        AppTheme.colorsFor(AppAppearanceThemeId.papelYTinta);
  }

  @override
  LoteriaThemeColors copyWith({
    bool? isDark,
    Color? canvas,
    Color? surface,
    Color? mat,
    Color? softSurface,
    Color? border,
    Color? ink,
    Color? mutedInk,
    Color? accent,
    Color? onAccent,
    Color? accentContainer,
    Color? onAccentContainer,
    Color? secondaryAccent,
    Color? onSecondaryAccent,
    Color? spotlightBg,
    Color? spotlightSurface,
    Color? spotlightInk,
    Color? spotlightMutedInk,
    Color? stageStart,
    Color? stageEnd,
    String? displayFontFamily,
    FontWeight? displayFontWeight,
    double? displayLetterSpacing,
    ThemeShapeStyle? shapeStyle,
    ThemeCraftAccent? craftAccent,
    double? borderWidth,
    String? craftLabel,
    List<Color>? festivePalette,
  }) {
    return LoteriaThemeColors(
      isDark: isDark ?? this.isDark,
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      mat: mat ?? this.mat,
      softSurface: softSurface ?? this.softSurface,
      border: border ?? this.border,
      ink: ink ?? this.ink,
      mutedInk: mutedInk ?? this.mutedInk,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      accentContainer: accentContainer ?? this.accentContainer,
      onAccentContainer: onAccentContainer ?? this.onAccentContainer,
      secondaryAccent: secondaryAccent ?? this.secondaryAccent,
      onSecondaryAccent: onSecondaryAccent ?? this.onSecondaryAccent,
      spotlightBg: spotlightBg ?? this.spotlightBg,
      spotlightSurface: spotlightSurface ?? this.spotlightSurface,
      spotlightInk: spotlightInk ?? this.spotlightInk,
      spotlightMutedInk: spotlightMutedInk ?? this.spotlightMutedInk,
      stageStart: stageStart ?? this.stageStart,
      stageEnd: stageEnd ?? this.stageEnd,
      displayFontFamily: displayFontFamily ?? this.displayFontFamily,
      displayFontWeight: displayFontWeight ?? this.displayFontWeight,
      displayLetterSpacing: displayLetterSpacing ?? this.displayLetterSpacing,
      shapeStyle: shapeStyle ?? this.shapeStyle,
      craftAccent: craftAccent ?? this.craftAccent,
      borderWidth: borderWidth ?? this.borderWidth,
      craftLabel: craftLabel ?? this.craftLabel,
      festivePalette: festivePalette ?? this.festivePalette,
    );
  }

  @override
  LoteriaThemeColors lerp(ThemeExtension<LoteriaThemeColors>? other, double t) {
    if (other is! LoteriaThemeColors) {
      return this;
    }
    return LoteriaThemeColors(
      isDark: t < 0.5 ? isDark : other.isDark,
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      mat: Color.lerp(mat, other.mat, t)!,
      softSurface: Color.lerp(softSurface, other.softSurface, t)!,
      border: Color.lerp(border, other.border, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      mutedInk: Color.lerp(mutedInk, other.mutedInk, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentContainer: Color.lerp(accentContainer, other.accentContainer, t)!,
      onAccentContainer:
          Color.lerp(onAccentContainer, other.onAccentContainer, t)!,
      secondaryAccent: Color.lerp(secondaryAccent, other.secondaryAccent, t)!,
      onSecondaryAccent:
          Color.lerp(onSecondaryAccent, other.onSecondaryAccent, t)!,
      spotlightBg: Color.lerp(spotlightBg, other.spotlightBg, t)!,
      spotlightSurface:
          Color.lerp(spotlightSurface, other.spotlightSurface, t)!,
      spotlightInk: Color.lerp(spotlightInk, other.spotlightInk, t)!,
      spotlightMutedInk:
          Color.lerp(spotlightMutedInk, other.spotlightMutedInk, t)!,
      stageStart: Color.lerp(stageStart, other.stageStart, t)!,
      stageEnd: Color.lerp(stageEnd, other.stageEnd, t)!,
      displayFontFamily: t < 0.5 ? displayFontFamily : other.displayFontFamily,
      displayFontWeight: t < 0.5 ? displayFontWeight : other.displayFontWeight,
      displayLetterSpacing:
          displayLetterSpacing +
          (other.displayLetterSpacing - displayLetterSpacing) * t,
      shapeStyle: t < 0.5 ? shapeStyle : other.shapeStyle,
      craftAccent: t < 0.5 ? craftAccent : other.craftAccent,
      borderWidth: borderWidth + (other.borderWidth - borderWidth) * t,
      craftLabel: t < 0.5 ? craftLabel : other.craftLabel,
      festivePalette: t < 0.5 ? festivePalette : other.festivePalette,
    );
  }
}

/// Custom bottom border painted automatically along every standard [AppBar]
/// so each theme carries its own subtle craft signature:
/// - **Jade Oaxaca:** carved stepped *greca* motif band in jade & temple gold
/// - **Talavera Daylight:** Puebla ceramic cobalt + marigold double glaze rule
/// - **Noche de Fiesta:** glowing magenta-to-marigold fiesta ribbon
/// - **Papel & Tinta / Espresso & Ink:** crisp fine-print editorial hairline
class _ThemeAppBarCraftBorder extends ShapeBorder {
  const _ThemeAppBarCraftBorder(this.colors);

  final LoteriaThemeColors colors;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRect(rect);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRect(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final y = rect.bottom;
    switch (colors.craftAccent) {
      case ThemeCraftAccent.editorialHairline:
        canvas.drawLine(
          Offset(rect.left, y - 0.5),
          Offset(rect.right, y - 0.5),
          Paint()
            ..color = colors.border
            ..strokeWidth = 1.0,
        );
      case ThemeCraftAccent.bistroBrassRule:
        canvas.drawLine(
          Offset(rect.left, y - 1.5),
          Offset(rect.right, y - 1.5),
          Paint()
            ..color = colors.secondaryAccent.withValues(alpha: 0.35)
            ..strokeWidth = 1.0,
        );
        canvas.drawLine(
          Offset(rect.left, y - 0.5),
          Offset(rect.right, y - 0.5),
          Paint()
            ..color = colors.border
            ..strokeWidth = 1.0,
        );
      case ThemeCraftAccent.talaveraDoubleGlaze:
        // Puebla azulejo ceramic frieze: porcelain tile strip framed by fine
        // cobalt glaze lines with alternating cobalt & marigold tile diamonds.
        canvas.drawRect(
          Rect.fromLTWH(rect.left, y - 5.2, rect.width, 5.2),
          Paint()..color = colors.surface,
        );
        canvas.drawLine(
          Offset(rect.left, y - 5.2),
          Offset(rect.right, y - 5.2),
          Paint()
            ..color = colors.accent.withValues(alpha: 0.52)
            ..strokeWidth = 0.9,
        );
        final cobaltPaint = Paint()..color = colors.accent.withValues(alpha: 0.85);
        final goldPaint = Paint()
          ..color = colors.secondaryAccent.withValues(alpha: 0.9);
        const step = 12.0;
        final cy = y - 2.9;
        var i = 0;
        for (double x = rect.left + 6; x < rect.right - 6; x += step) {
          final r = i.isEven ? 1.55 : 1.2;
          final diamond = Path()
            ..moveTo(x, cy - r)
            ..lineTo(x + r, cy)
            ..lineTo(x, cy + r)
            ..lineTo(x - r, cy)
            ..close();
          canvas.drawPath(diamond, i.isEven ? cobaltPaint : goldPaint);
          i++;
        }
        canvas.drawLine(
          Offset(rect.left, y - 0.7),
          Offset(rect.right, y - 0.7),
          Paint()
            ..color = colors.accent.withValues(alpha: 0.88)
            ..strokeWidth = 1.4,
        );
      case ThemeCraftAccent.oaxacaGrecaCarving:
        // Carved jade-and-gold stepped stone frieze along the AppBar bottom edge
        canvas.drawRect(
          Rect.fromLTWH(rect.left, y - 4.0, rect.width, 4.0),
          Paint()..color = colors.mat,
        );
        canvas.drawLine(
          Offset(rect.left, y - 4.0),
          Offset(rect.right, y - 4.0),
          Paint()
            ..color = colors.border
            ..strokeWidth = 0.8,
        );
        final blockPaint = Paint()
          ..color = colors.secondaryAccent.withValues(alpha: 0.62);
        final jadeDot = Paint()..color = colors.accent.withValues(alpha: 0.72);
        const step = 18.0;
        for (double x = rect.left + 6; x < rect.right - 6; x += step) {
          canvas.drawRect(Rect.fromLTWH(x, y - 3.0, 7.0, 2.0), blockPaint);
          canvas.drawRect(Rect.fromLTWH(x + 9.5, y - 2.6, 3.0, 1.4), jadeDot);
        }
        canvas.drawLine(
          Offset(rect.left, y - 0.5),
          Offset(rect.right, y - 0.5),
          Paint()
            ..color = colors.accent.withValues(alpha: 0.55)
            ..strokeWidth = 1.0,
        );
      case ThemeCraftAccent.fiestaGlowRibbon:
        // Miniature 6-color hanging scalloped papel picado bunting strung
        // across the AppBar edge.
        final palette = colors.festivePalette.isNotEmpty
            ? colors.festivePalette
            : <Color>[colors.accent, colors.secondaryAccent];
        final cordY = y - 6.5;
        canvas.drawLine(
          Offset(rect.left, cordY),
          Offset(rect.right, cordY),
          Paint()
            ..color = colors.ink.withValues(alpha: 0.32)
            ..strokeWidth = 0.8,
        );
        const flagW = 14.0;
        const flagGap = 2.0;
        const step = flagW + flagGap;
        final cutoutPaint = Paint()..color = colors.canvas;
        var index = 0;
        for (double x = rect.left + 4; x < rect.right - 4; x += step) {
          final w = math.min(flagW, rect.right - x - 2);
          if (w < 6) {
            break;
          }
          final color = palette[index % palette.length];
          final flagPath = Path()
            ..moveTo(x, cordY + 0.4)
            ..lineTo(x + w, cordY + 0.4)
            ..lineTo(x + w, y - 1.8)
            ..quadraticBezierTo(x + w * 0.75, y + 0.4, x + w * 0.5, y - 1.5)
            ..quadraticBezierTo(x + w * 0.25, y + 0.4, x, y - 1.8)
            ..close();
          canvas.drawPath(
            flagPath,
            Paint()..color = color.withValues(alpha: 0.92),
          );
          // Tiny centered calado diamond punch-out
          final cx = x + w * 0.5;
          final cy = cordY + 3.0;
          final diamond = Path()
            ..moveTo(cx, cy - 1.2)
            ..lineTo(cx + 1.2, cy)
            ..lineTo(cx, cy + 1.2)
            ..lineTo(cx - 1.2, cy)
            ..close();
          canvas.drawPath(diamond, cutoutPaint);
          index++;
        }
    }
  }

  @override
  ShapeBorder scale(double t) => this;
}

/// App-wide visual themes for **Lotería Mexicana**.
///
/// Separate from card [DeckThemeStyle]s so each Appearance theme transforms
/// colors, typography, button/card/pill geometry, icon style, and subtle
/// Mexican craft chrome independently of the active Lotería card deck.
class AppTheme {
  const AppTheme._();

  static const String currentThemeName = 'Papel & Tinta';

  // Core Papel & Tinta warm editorial light tokens (default)
  static const Color alabasterCanvas = Color(0xFFFAF6F0);
  static const Color paperWhite = Color(0xFFFFFDF9);
  static const Color linenMat = Color(0xFFEFE7D8);
  static const Color softStone = Color(0xFFE8DFCE);
  static const Color hairlineBorder = Color(0xFFE2D8C7);

  // Typography ink tones
  static const Color deepInk = Color(0xFF1C1917);
  static const Color warmGraphite = Color(0xFF6B6259);

  // Restrained heritage accents
  static const Color vermilion = Color(0xFFB8292F);
  static const Color ochreGold = Color(0xFFC88A1E);
  static const Color cobalt = Color(0xFF1F3A5F);

  // Neutral warm charcoal spotlight for Papel & Tinta Full-Screen Gritón
  static const Color charcoalSpotlight = Color(0xFF181512);
  static const Color charcoalSurface = Color(0xFF26211D);
  static const Color charcoalMutedText = Color(0xFFB7AEA2);

  static const String displaySerifFamily = 'Fraunces';
  static const List<String> displaySerifFallback = <String>[
    'Georgia',
    'serif',
  ];

  /// Theme-aware display headline style ("Lotería Mexicana", card names,
  /// "¡Lotería!") using the active Appearance theme's bundled offline font.
  static TextStyle displaySerif(
    BuildContext context, {
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? letterSpacing,
  }) {
    final c = LoteriaThemeColors.of(context);
    return TextStyle(
      fontFamily: c.displayFontFamily,
      fontFamilyFallback: displaySerifFallback,
      fontSize: fontSize,
      fontWeight: fontWeight ?? c.displayFontWeight,
      color: color ?? Theme.of(context).colorScheme.onSurface,
      letterSpacing: letterSpacing ?? c.displayLetterSpacing,
    );
  }

  /// Display headline style explicitly bound to [themeId]'s own bundled font
  /// (used in Settings > Appearance cards so users see each font live).
  static TextStyle displayStyleForTheme(
    AppAppearanceThemeId themeId, {
    double? fontSize,
    Color? color,
  }) {
    final c = colorsFor(themeId);
    return TextStyle(
      fontFamily: c.displayFontFamily,
      fontFamilyFallback: displaySerifFallback,
      fontSize: fontSize,
      fontWeight: c.displayFontWeight,
      color: color,
      letterSpacing: c.displayLetterSpacing,
    );
  }

  /// Tabular numeric style for counters (`54 / 54`, `4/16`) so digits never
  /// jitter horizontally as numbers change.
  static const List<FontFeature> tabularFigures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static const LoteriaThemeColors _papelYTintaColors = LoteriaThemeColors(
    isDark: false,
    canvas: alabasterCanvas,
    surface: paperWhite,
    mat: linenMat,
    softSurface: softStone,
    border: hairlineBorder,
    ink: deepInk,
    mutedInk: warmGraphite,
    accent: vermilion,
    onAccent: paperWhite,
    accentContainer: Color(0xFFF6DFE0),
    onAccentContainer: Color(0xFF5A1115),
    secondaryAccent: ochreGold,
    onSecondaryAccent: paperWhite,
    spotlightBg: charcoalSpotlight,
    spotlightSurface: charcoalSurface,
    spotlightInk: alabasterCanvas,
    spotlightMutedInk: charcoalMutedText,
    stageStart: Color(0xFFF6EFE4),
    stageEnd: Color(0xFFE7DAC5),
    displayFontFamily: 'Fraunces',
    displayFontWeight: FontWeight.w700,
    displayLetterSpacing: -0.2,
    shapeStyle: ThemeShapeStyle.editorialSoft,
    craftAccent: ThemeCraftAccent.editorialHairline,
    borderWidth: 1.0,
    craftLabel: 'Editorial',
  );

  static const LoteriaThemeColors _espressoInkColors = LoteriaThemeColors(
    isDark: true,
    canvas: Color(0xFF151210),
    surface: Color(0xFF221D19),
    mat: Color(0xFF2C2520),
    softSurface: Color(0xFF352D27),
    border: Color(0xFF433830),
    ink: Color(0xFFF5EFE6),
    mutedInk: Color(0xFFB5A99B),
    accent: Color(0xFFE0484D),
    onAccent: Color(0xFFFFFBF7),
    accentContainer: Color(0xFF472023),
    onAccentContainer: Color(0xFFFFD6D7),
    secondaryAccent: Color(0xFFE4AA3C),
    onSecondaryAccent: Color(0xFF1C160C),
    spotlightBg: Color(0xFF0C0A09),
    spotlightSurface: Color(0xFF1C1714),
    spotlightInk: Color(0xFFF7F1E8),
    spotlightMutedInk: Color(0xFFB3A697),
    stageStart: Color(0xFF251F1A),
    stageEnd: Color(0xFF120E0C),
    displayFontFamily: 'DMSerifDisplay',
    displayFontWeight: FontWeight.w400,
    displayLetterSpacing: 0.1,
    shapeStyle: ThemeShapeStyle.bistroTailored,
    craftAccent: ThemeCraftAccent.bistroBrassRule,
    borderWidth: 1.2,
    craftLabel: 'Bistro',
  );

  static const LoteriaThemeColors _talaveraDaylightColors = LoteriaThemeColors(
    isDark: false,
    canvas: Color(0xFFF4F8FC),
    surface: Color(0xFFFFFFFF),
    mat: Color(0xFFE3ECF6),
    softSurface: Color(0xFFD6E3F1),
    border: Color(0xFF9CB6D6),
    ink: Color(0xFF142847),
    mutedInk: Color(0xFF526888),
    accent: Color(0xFF1D4F91),
    onAccent: Color(0xFFFFFFFF),
    accentContainer: Color(0xFFDCE8F8),
    onAccentContainer: Color(0xFF0E2B54),
    secondaryAccent: Color(0xFFD6891B),
    onSecondaryAccent: Color(0xFFFFFFFF),
    spotlightBg: Color(0xFF0E1B30),
    spotlightSurface: Color(0xFF192B47),
    spotlightInk: Color(0xFFF2F6FC),
    spotlightMutedInk: Color(0xFFA7B7CE),
    stageStart: Color(0xFFEAF1F9),
    stageEnd: Color(0xFFD3E1F0),
    displayFontFamily: 'EBGaramond',
    displayFontWeight: FontWeight.w700,
    displayLetterSpacing: 0.0,
    shapeStyle: ThemeShapeStyle.ceramicTile,
    craftAccent: ThemeCraftAccent.talaveraDoubleGlaze,
    borderWidth: 1.5,
    craftLabel: 'Ceramic Tile',
  );

  static const LoteriaThemeColors _jadeOaxacaColors = LoteriaThemeColors(
    isDark: true,
    canvas: Color(0xFF0E1312), // Deep volcanic obsidian with subtle jade cast
    surface: Color(0xFF171E1D), // Carved dark basalt-jade stone
    mat: Color(0xFF202A28), // Weathered temple stone
    softSurface: Color(0xFF2A3633), // Elevated stone slab
    border: Color(0xFFB58A3D), // Burnished temple gold-bronze rim on cards/buttons/pills
    ink: Color(0xFFF3F1EA), // Warm limestone ivory ink
    mutedInk: Color(0xFFB3AEA0), // Chiseled sandstone muted ink
    accent: Color(0xFF39B58C), // Royal carved Oaxacan jade jewel accent
    onAccent: Color(0xFF071A14),
    accentContainer: Color(0xFF17362D),
    onAccentContainer: Color(0xFFC5F4E3),
    secondaryAccent: Color(0xFFE2A84B), // Bright burnished temple gold
    onSecondaryAccent: Color(0xFF1D1508),
    spotlightBg: Color(0xFF0A0E0D),
    spotlightSurface: Color(0xFF141B1A),
    spotlightInk: Color(0xFFF4F1E8),
    spotlightMutedInk: Color(0xFFB0AA9C),
    stageStart: Color(0xFF1C2320),
    stageEnd: Color(0xFF0B0E0D),
    displayFontFamily: 'Cinzel',
    displayFontWeight: FontWeight.w700,
    displayLetterSpacing: 0.45,
    shapeStyle: ThemeShapeStyle.carvedStoneBevel,
    craftAccent: ThemeCraftAccent.oaxacaGrecaCarving,
    borderWidth: 1.5,
    craftLabel: 'Carved Stone',
  );

  static const LoteriaThemeColors _nocheDeFiestaColors = LoteriaThemeColors(
    isDark: true,
    canvas: Color(0xFF121024),
    surface: Color(0xFF1D1A36),
    mat: Color(0xFF262246),
    softSurface: Color(0xFF302B57),
    border: Color(0xFF47407A),
    ink: Color(0xFFF6F2FA),
    mutedInk: Color(0xFFB3ACC9),
    accent: Color(0xFFF4A929), // Warm Fiesta Marigold Gold (neutral festive primary)
    onAccent: Color(0xFF1A1104),
    accentContainer: Color(0xFF3D2C12),
    onAccentContainer: Color(0xFFFFE6B8),
    secondaryAccent: Color(0xFF22D3EE), // Fiesta Turquoise celebratory accent
    onSecondaryAccent: Color(0xFF061B20),
    spotlightBg: Color(0xFF0A0918),
    spotlightSurface: Color(0xFF17142D),
    spotlightInk: Color(0xFFF7F4FB),
    spotlightMutedInk: Color(0xFFADA5C4),
    stageStart: Color(0xFF221D42),
    stageEnd: Color(0xFF0E0C1D),
    displayFontFamily: 'Fredoka',
    displayFontWeight: FontWeight.w600,
    displayLetterSpacing: 0.15,
    shapeStyle: ThemeShapeStyle.fiestaPill,
    craftAccent: ThemeCraftAccent.fiestaGlowRibbon,
    borderWidth: 1.5,
    craftLabel: 'Papel Picado',
    festivePalette: <Color>[
      Color(0xFFF4A929), // 0: Cempasúchil (Warm Marigold Gold)
      Color(0xFFEE6055), // 1: Coral (Warm Fiesta Terracotta-Red)
      Color(0xFF22D3EE), // 2: Turquesa (Fiesta Turquoise)
      Color(0xFFFF7A2F), // 3: Naranja (Papel Picado Orange — Gritón tab)
      Color(0xFFB378FF), // 4: Morado (Fiesta Violet — Tabla tab)
      Color(0xFF34D399), // 5: Verde (Fiesta Emerald — Settings tab)
    ],
  );

  /// Returns the semantic [LoteriaThemeColors] palette & craft tokens for [id].
  static LoteriaThemeColors colorsFor(AppAppearanceThemeId id) {
    return switch (id) {
      AppAppearanceThemeId.papelYTinta => _papelYTintaColors,
      AppAppearanceThemeId.espressoInk => _espressoInkColors,
      AppAppearanceThemeId.talaveraDaylight => _talaveraDaylightColors,
      AppAppearanceThemeId.jadeOaxaca => _jadeOaxacaColors,
      AppAppearanceThemeId.nocheDeFiesta => _nocheDeFiestaColors,
    };
  }

  /// Default warm editorial light theme (**Papel & Tinta**).
  static ThemeData get papelYTinta =>
      themeDataFor(AppAppearanceThemeId.papelYTinta);

  /// Builds a complete Material 3 [ThemeData] for [id] with bespoke button,
  /// card, chip, dialog, nav-bar shapes, offline display typography, and
  /// signature AppBar craft ornament.
  static ThemeData themeDataFor(AppAppearanceThemeId id) {
    final c = colorsFor(id);
    final brightness = c.isDark ? Brightness.dark : Brightness.light;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: c.accent,
      onPrimary: c.onAccent,
      primaryContainer: c.accentContainer,
      onPrimaryContainer: c.onAccentContainer,
      secondary: c.ink,
      onSecondary: c.surface,
      secondaryContainer: c.mat,
      onSecondaryContainer: c.ink,
      tertiary: c.secondaryAccent,
      onTertiary: c.onSecondaryAccent,
      tertiaryContainer: c.isDark
          ? Color.lerp(c.surface, c.secondaryAccent, 0.2)!
          : Color.lerp(c.surface, c.secondaryAccent, 0.16)!,
      onTertiaryContainer: c.ink,
      error: c.isDark ? const Color(0xFFFFB4AB) : const Color(0xFFBA1A1A),
      onError: c.isDark ? const Color(0xFF690005) : const Color(0xFFFFFFFF),
      surface: c.canvas,
      onSurface: c.ink,
      surfaceContainerLowest: c.surface,
      surfaceContainerLow: Color.lerp(c.canvas, c.surface, 0.5)!,
      surfaceContainer: c.surface,
      surfaceContainerHigh: c.mat,
      surfaceContainerHighest: c.softSurface,
      onSurfaceVariant: c.mutedInk,
      outline: Color.lerp(c.border, c.mutedInk, 0.35)!,
      outlineVariant: c.border,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: c.spotlightBg,
      onInverseSurface: c.spotlightInk,
      inversePrimary: Color.lerp(c.accent, Colors.white, 0.45)!,
    );

    final baseTextTheme =
        c.isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme;
    final refinedTextTheme = baseTextTheme.copyWith(
      headlineSmall: baseTextTheme.headlineSmall?.copyWith(
        fontFamily: c.displayFontFamily,
        fontFamilyFallback: displaySerifFallback,
        fontWeight: c.displayFontWeight,
        color: c.ink,
        letterSpacing: c.displayLetterSpacing,
      ),
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        fontFamily: c.displayFontFamily,
        fontFamilyFallback: displaySerifFallback,
        fontWeight: c.displayFontWeight,
        color: c.ink,
        letterSpacing: c.displayLetterSpacing,
      ),
      titleMedium: baseTextTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: c.ink,
        letterSpacing: -0.1,
      ),
      titleSmall: baseTextTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: c.ink,
      ),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(color: c.ink),
      bodySmall: baseTextTheme.bodySmall?.copyWith(color: c.mutedInk),
      labelLarge: baseTextTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
    );

    final primaryButtonBorder =
        c.shapeStyle == ThemeShapeStyle.carvedStoneBevel
            ? BorderSide(
                color: c.secondaryAccent.withValues(alpha: 0.85),
                width: 1.5,
              )
            : BorderSide.none;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: c.canvas,
      textTheme: refinedTextTheme,
      extensions: <ThemeExtension<dynamic>>[c],
      dividerTheme: DividerThemeData(
        color: c.shapeStyle == ThemeShapeStyle.carvedStoneBevel
            ? c.border.withValues(alpha: 0.42)
            : c.border,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.canvas,
        foregroundColor: c.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: c.displayFontFamily,
          fontFamilyFallback: displaySerifFallback,
          fontSize: c.shapeStyle == ThemeShapeStyle.carvedStoneBevel ? 20 : 22,
          fontWeight: c.displayFontWeight,
          color: c.ink,
          letterSpacing: c.displayLetterSpacing,
        ),
        shape: _ThemeAppBarCraftBorder(c),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: c.cardShape(),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: c.dialogShape(),
        titleTextStyle: TextStyle(
          fontFamily: c.displayFontFamily,
          fontFamilyFallback: displaySerifFallback,
          fontSize: c.shapeStyle == ThemeShapeStyle.carvedStoneBevel ? 20 : 22,
          fontWeight: c.displayFontWeight,
          color: c.ink,
          letterSpacing: c.displayLetterSpacing,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: c.shapeStyle == ThemeShapeStyle.carvedStoneBevel
            ? const BeveledRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
              )
            : c.shapeStyle == ThemeShapeStyle.ceramicTile
                ? const RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(8)),
                  )
                : const RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(22)),
                  ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: c.cardShape(),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        selectedColor: colorScheme.primaryContainer,
        side: BorderSide(color: c.border, width: c.borderWidth),
        shape: c.pillShape(borderColor: c.border, borderWidth: c.borderWidth),
        labelStyle: TextStyle(
          color: c.ink,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        checkmarkColor: c.accent,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 46),
          shape: c.buttonShape(side: primaryButtonBorder),
          textStyle: TextStyle(
            fontFamily: c.shapeStyle == ThemeShapeStyle.carvedStoneBevel ||
                    c.shapeStyle == ThemeShapeStyle.fiestaPill
                ? c.displayFontFamily
                : null,
            fontWeight: FontWeight.w700,
            fontSize:
                c.shapeStyle == ThemeShapeStyle.carvedStoneBevel ? 13.5 : 15,
            letterSpacing:
                c.shapeStyle == ThemeShapeStyle.carvedStoneBevel ? 0.45 : 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          backgroundColor: c.shapeStyle == ThemeShapeStyle.ceramicTile ||
                  c.shapeStyle == ThemeShapeStyle.carvedStoneBevel
              ? c.surface
              : null,
          foregroundColor: c.ink,
          side: BorderSide(
            color: c.shapeStyle == ThemeShapeStyle.ceramicTile
                ? c.accent.withValues(alpha: 0.62)
                : c.shapeStyle == ThemeShapeStyle.carvedStoneBevel
                    ? c.secondaryAccent.withValues(alpha: 0.78)
                    : c.border,
            width: c.borderWidth,
          ),
          shape: c.buttonShape(
            side: BorderSide(
              color: c.shapeStyle == ThemeShapeStyle.ceramicTile
                  ? c.accent.withValues(alpha: 0.62)
                  : c.shapeStyle == ThemeShapeStyle.carvedStoneBevel
                      ? c.secondaryAccent.withValues(alpha: 0.78)
                      : c.border,
              width: c.borderWidth,
            ),
          ),
          textStyle: TextStyle(
            fontFamily: c.shapeStyle == ThemeShapeStyle.carvedStoneBevel
                ? c.displayFontFamily
                : null,
            fontWeight: FontWeight.w600,
            fontSize:
                c.shapeStyle == ThemeShapeStyle.carvedStoneBevel ? 13 : 14,
            letterSpacing:
                c.shapeStyle == ThemeShapeStyle.carvedStoneBevel ? 0.35 : 0.0,
          ),
        ),
      ),
      switchTheme: c.shapeStyle == ThemeShapeStyle.carvedStoneBevel
          ? SwitchThemeData(
              thumbColor: WidgetStateProperty.resolveWith(
                (Set<WidgetState> states) {
                  if (states.contains(WidgetState.selected)) {
                    return c.secondaryAccent;
                  }
                  return c.mutedInk;
                },
              ),
              trackColor: WidgetStateProperty.resolveWith(
                (Set<WidgetState> states) {
                  if (states.contains(WidgetState.selected)) {
                    return c.accent.withValues(alpha: 0.42);
                  }
                  return c.mat;
                },
              ),
              trackOutlineColor: WidgetStateProperty.resolveWith(
                (Set<WidgetState> states) {
                  if (states.contains(WidgetState.selected)) {
                    return c.secondaryAccent;
                  }
                  return c.border.withValues(alpha: 0.65);
                },
              ),
            )
          : null,
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (Set<WidgetState> states) {
              if (states.contains(WidgetState.selected)) {
                return c.isDark ? c.accent : c.ink;
              }
              return c.surface;
            },
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (Set<WidgetState> states) {
              if (states.contains(WidgetState.selected)) {
                return c.isDark ? c.onAccent : c.surface;
              }
              return c.ink;
            },
          ),
          side: WidgetStatePropertyAll<BorderSide>(
            BorderSide(color: c.border, width: c.borderWidth),
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(c.buttonShape()),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorShape: c.navIndicatorShape,
        indicatorColor: c.shapeStyle == ThemeShapeStyle.carvedStoneBevel
            ? c.secondaryAccent.withValues(alpha: 0.16)
            : c.accent.withValues(alpha: c.isDark ? 0.24 : 0.12),
        iconTheme: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(
              color: c.shapeStyle == ThemeShapeStyle.carvedStoneBevel
                  ? c.secondaryAccent
                  : c.accent,
              size: 24,
            );
          }
          return IconThemeData(color: c.mutedInk, size: 23);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (Set<WidgetState> states) {
            if (states.contains(WidgetState.selected)) {
              return TextStyle(
                color: c.shapeStyle == ThemeShapeStyle.carvedStoneBevel
                    ? c.secondaryAccent
                    : c.accent,
                fontWeight: FontWeight.w700,
                fontSize: 12,
                letterSpacing:
                    c.shapeStyle == ThemeShapeStyle.carvedStoneBevel
                        ? 0.4
                        : 0.1,
              );
            }
            return TextStyle(
              color: c.mutedInk,
              fontWeight: FontWeight.w500,
              fontSize: 12,
            );
          },
        ),
      ),
    );
  }
}
