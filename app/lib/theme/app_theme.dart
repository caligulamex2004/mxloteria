import 'package:material_ui/material_ui.dart';

import '../models/app_appearance_theme.dart';

/// Semantic theme color tokens exposed via `ThemeExtension` so every screen,
/// tabletop mat, pill, bottom sheet, and Full-Screen spotlight responds cleanly
/// across all 5 app Appearance themes.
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
    );
  }
}

/// App-wide visual themes for **Lotería Mexicana**.
///
/// Separate from card [DeckThemeStyle]s so Appearance themes style the app
/// chrome independently of the active Lotería card deck.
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

  static const String displaySerifFamily = 'Georgia';
  static const List<String> displaySerifFallback = <String>['serif'];

  /// Editorial serif style for display headlines ("Lotería Mexicana", card
  /// names, "¡Lotería!").
  static TextStyle displaySerif(
    BuildContext context, {
    double? fontSize,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: displaySerifFamily,
      fontFamilyFallback: displaySerifFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? Theme.of(context).colorScheme.onSurface,
      letterSpacing: letterSpacing,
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
  );

  static const LoteriaThemeColors _espressoInkColors = LoteriaThemeColors(
    isDark: true,
    canvas: Color(0xFF151210),
    surface: Color(0xFF221D19),
    mat: Color(0xFF2C2520),
    softSurface: Color(0xFF352D27),
    border: Color(0xFF3E342D),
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
  );

  static const LoteriaThemeColors _talaveraDaylightColors = LoteriaThemeColors(
    isDark: false,
    canvas: Color(0xFFF4F8FC),
    surface: Color(0xFFFFFFFF),
    mat: Color(0xFFE3ECF6),
    softSurface: Color(0xFFD6E3F1),
    border: Color(0xFFCAD8EA),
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
  );

  static const LoteriaThemeColors _jadeOaxacaColors = LoteriaThemeColors(
    isDark: true,
    canvas: Color(0xFF0D1715),
    surface: Color(0xFF162522),
    mat: Color(0xFF1E322D),
    softSurface: Color(0xFF263E38),
    border: Color(0xFF2D4841),
    ink: Color(0xFFEEF4F0),
    mutedInk: Color(0xFF9EB5AE),
    accent: Color(0xFF39B58C),
    onAccent: Color(0xFF071A14),
    accentContainer: Color(0xFF153C31),
    onAccentContainer: Color(0xFFC5F4E3),
    secondaryAccent: Color(0xFFE2A84B),
    onSecondaryAccent: Color(0xFF1D1508),
    spotlightBg: Color(0xFF08100E),
    spotlightSurface: Color(0xFF12201D),
    spotlightInk: Color(0xFFF0F6F3),
    spotlightMutedInk: Color(0xFF96AEA7),
    stageStart: Color(0xFF172B27),
    stageEnd: Color(0xFF0B1412),
  );

  static const LoteriaThemeColors _nocheDeFiestaColors = LoteriaThemeColors(
    isDark: true,
    canvas: Color(0xFF121024),
    surface: Color(0xFF1D1A36),
    mat: Color(0xFF262246),
    softSurface: Color(0xFF302B57),
    border: Color(0xFF393463),
    ink: Color(0xFFF6F2FA),
    mutedInk: Color(0xFFB3ACC9),
    accent: Color(0xFFE83E8C),
    onAccent: Color(0xFFFFF8FC),
    accentContainer: Color(0xFF471B37),
    onAccentContainer: Color(0xFFFFD4E8),
    secondaryAccent: Color(0xFFF3B33A),
    onSecondaryAccent: Color(0xFF1E1406),
    spotlightBg: Color(0xFF0A0918),
    spotlightSurface: Color(0xFF17142D),
    spotlightInk: Color(0xFFF7F4FB),
    spotlightMutedInk: Color(0xFFADA5C4),
    stageStart: Color(0xFF221D42),
    stageEnd: Color(0xFF0E0C1D),
  );

  /// Returns the semantic [LoteriaThemeColors] palette for [id].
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

  /// Builds a complete Material 3 [ThemeData] for [id].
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
        fontFamily: displaySerifFamily,
        fontFamilyFallback: displaySerifFallback,
        fontWeight: FontWeight.w700,
        color: c.ink,
        letterSpacing: -0.2,
      ),
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        fontFamily: displaySerifFamily,
        fontFamilyFallback: displaySerifFallback,
        fontWeight: FontWeight.w700,
        color: c.ink,
        letterSpacing: -0.15,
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

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: c.canvas,
      textTheme: refinedTextTheme,
      extensions: <ThemeExtension<dynamic>>[c],
      dividerTheme: DividerThemeData(
        color: c.border,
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
          fontFamily: displaySerifFamily,
          fontFamilyFallback: displaySerifFallback,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: c.ink,
          letterSpacing: -0.2,
        ),
        shape: Border(
          bottom: BorderSide(color: c.border, width: 1),
        ),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: c.border, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: c.border, width: 1),
        ),
        titleTextStyle: TextStyle(
          fontFamily: displaySerifFamily,
          fontFamilyFallback: displaySerifFallback,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: c.ink,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: c.border, width: 1),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        selectedColor: colorScheme.primaryContainer,
        side: BorderSide(color: c.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          foregroundColor: c.ink,
          side: BorderSide(color: c.border, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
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
            BorderSide(color: c.border),
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: c.accent.withValues(alpha: c.isDark ? 0.22 : 0.12),
        iconTheme: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: c.accent, size: 24);
          }
          return IconThemeData(color: c.mutedInk, size: 23);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (Set<WidgetState> states) {
            if (states.contains(WidgetState.selected)) {
              return TextStyle(
                color: c.accent,
                fontWeight: FontWeight.w700,
                fontSize: 12,
                letterSpacing: 0.1,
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
