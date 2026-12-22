import 'package:material_ui/material_ui.dart';

/// Primary app-wide visual theme (**Papel & Tinta** — Warm Editorial Light).
///
/// Separate from card [DeckThemeStyle]s so future Appearance themes can change
/// the app chrome independently of the active Lotería card deck.
class AppTheme {
  const AppTheme._();

  static const String currentThemeName = 'Papel & Tinta';

  // Core warm editorial light tokens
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

  // Neutral warm charcoal spotlight for Full-Screen Gritón (zero purple tint)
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

  static ThemeData get papelYTinta {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: vermilion,
      onPrimary: paperWhite,
      primaryContainer: Color(0xFFF6DFE0),
      onPrimaryContainer: Color(0xFF5A1115),
      secondary: deepInk,
      onSecondary: paperWhite,
      secondaryContainer: linenMat,
      onSecondaryContainer: deepInk,
      tertiary: ochreGold,
      onTertiary: paperWhite,
      tertiaryContainer: Color(0xFFF9ECD2),
      onTertiaryContainer: Color(0xFF4D3204),
      error: Color(0xFFBA1A1A),
      onError: paperWhite,
      surface: alabasterCanvas,
      onSurface: deepInk,
      surfaceContainerLowest: paperWhite,
      surfaceContainerLow: Color(0xFFFDF9F2),
      surfaceContainer: paperWhite,
      surfaceContainerHigh: linenMat,
      surfaceContainerHighest: softStone,
      onSurfaceVariant: warmGraphite,
      outline: Color(0xFFCBBFA9),
      outlineVariant: hairlineBorder,
      shadow: Color(0xFF2A2118),
      scrim: Color(0xFF1C1917),
      inverseSurface: charcoalSpotlight,
      onInverseSurface: alabasterCanvas,
      inversePrimary: Color(0xFFFFB3B0),
    );

    final baseTextTheme = ThemeData.light().textTheme;
    final refinedTextTheme = baseTextTheme.copyWith(
      headlineSmall: baseTextTheme.headlineSmall?.copyWith(
        fontFamily: displaySerifFamily,
        fontFamilyFallback: displaySerifFallback,
        fontWeight: FontWeight.w700,
        color: deepInk,
        letterSpacing: -0.2,
      ),
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        fontFamily: displaySerifFamily,
        fontFamilyFallback: displaySerifFallback,
        fontWeight: FontWeight.w700,
        color: deepInk,
        letterSpacing: -0.15,
      ),
      titleMedium: baseTextTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: deepInk,
        letterSpacing: -0.1,
      ),
      titleSmall: baseTextTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: deepInk,
      ),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(color: deepInk),
      bodySmall: baseTextTheme.bodySmall?.copyWith(color: warmGraphite),
      labelLarge: baseTextTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: alabasterCanvas,
      textTheme: refinedTextTheme,
      dividerTheme: const DividerThemeData(
        color: hairlineBorder,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: alabasterCanvas,
        foregroundColor: deepInk,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: displaySerifFamily,
          fontFamilyFallback: displaySerifFallback,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: deepInk,
          letterSpacing: -0.2,
        ),
        shape: Border(
          bottom: BorderSide(color: hairlineBorder, width: 1),
        ),
      ),
      cardTheme: CardThemeData(
        color: paperWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: hairlineBorder, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: paperWhite,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: hairlineBorder, width: 1),
        ),
        titleTextStyle: const TextStyle(
          fontFamily: displaySerifFamily,
          fontFamilyFallback: displaySerifFallback,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: deepInk,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: paperWhite,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: paperWhite,
        selectedColor: colorScheme.primaryContainer,
        side: const BorderSide(color: hairlineBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        labelStyle: const TextStyle(
          color: deepInk,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        checkmarkColor: vermilion,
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
          foregroundColor: deepInk,
          side: const BorderSide(color: hairlineBorder, width: 1.2),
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
                return deepInk;
              }
              return paperWhite;
            },
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (Set<WidgetState> states) {
              if (states.contains(WidgetState.selected)) {
                return paperWhite;
              }
              return deepInk;
            },
          ),
          side: const WidgetStatePropertyAll<BorderSide>(
            BorderSide(color: hairlineBorder),
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: paperWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: vermilion.withValues(alpha: 0.12),
        iconTheme: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: vermilion, size: 24);
          }
          return const IconThemeData(color: warmGraphite, size: 23);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (Set<WidgetState> states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(
                color: vermilion,
                fontWeight: FontWeight.w700,
                fontSize: 12,
                letterSpacing: 0.1,
              );
            }
            return const TextStyle(
              color: warmGraphite,
              fontWeight: FontWeight.w500,
              fontSize: 12,
            );
          },
        ),
      ),
    );
  }
}
