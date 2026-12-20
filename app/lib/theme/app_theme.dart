import 'package:flutter/material.dart';

/// Static app-wide visual theme ("Midnight Spotlight").
///
/// Separate from card [DeckThemeStyle]s so future Appearance themes can change
/// the app chrome independently of the active Lotería card deck.
class AppTheme {
  const AppTheme._();

  static const String currentThemeName = 'Midnight Spotlight';

  static const Color midnightIndigo = Color(0xFF141124);
  static const Color surfaceIndigo = Color(0xFF1D1833);
  static const Color surfaceElevated = Color(0xFF282145);
  static const Color warmGold = Color(0xFFD99B26);
  static const Color vermilion = Color(0xFFB8292F);
  static const Color warmCream = Color(0xFFF7EFE1);
  static const Color mutedLavender = Color(0xFFB9B0CC);

  static ThemeData get midnightSpotlight {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: warmGold,
      brightness: Brightness.dark,
      primary: warmGold,
      onPrimary: midnightIndigo,
      secondary: vermilion,
      onSecondary: warmCream,
      surface: midnightIndigo,
      onSurface: warmCream,
    ).copyWith(
      surfaceContainerLowest: const Color(0xFF0E0B1A),
      surfaceContainerLow: const Color(0xFF18142B),
      surfaceContainer: surfaceIndigo,
      surfaceContainerHigh: surfaceElevated,
      surfaceContainerHighest: const Color(0xFF332B56),
      onSurfaceVariant: mutedLavender,
      outlineVariant: const Color(0xFF3B325E),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: midnightIndigo,
      appBarTheme: const AppBarTheme(
        backgroundColor: midnightIndigo,
        foregroundColor: warmCream,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: surfaceIndigo,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFF322A52)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF18142B),
        indicatorColor: warmGold.withValues(alpha: 0.22),
        iconTheme: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: warmGold);
          }
          return const IconThemeData(color: mutedLavender);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (Set<WidgetState> states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(
                color: warmGold,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              );
            }
            return const TextStyle(
              color: mutedLavender,
              fontWeight: FontWeight.w500,
              fontSize: 12,
            );
          },
        ),
      ),
    );
  }
}
