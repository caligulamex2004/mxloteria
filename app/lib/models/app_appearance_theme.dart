/// App-wide UI Appearance themes (independent of card artwork [DeckThemeId]).
///
/// - **Free (included for all players):** [papelYTinta] (Light) and
///   [espressoInk] (Dark).
/// - **Bonus Mexican Heritage Themes (unlocked automatically by owning any
///   premium card deck):** [talaveraDaylight] (Light), [jadeOaxaca] (Dark),
///   and [nocheDeFiesta] (Dark).
enum AppAppearanceThemeId {
  papelYTinta(
    id: 'papel_y_tinta',
    displayName: 'Papel & Tinta',
    subtitle: 'Warm alabaster linen, deep editorial ink & heritage vermilion',
    isDark: false,
    isFree: true,
  ),
  espressoInk(
    id: 'espresso_ink',
    displayName: 'Espresso & Ink',
    subtitle:
        'Low-glare roasted espresso dark mode for cozy evening game nights',
    isDark: true,
    isFree: true,
  ),
  talaveraDaylight(
    id: 'talavera_daylight',
    displayName: 'Talavera Daylight',
    subtitle: 'Crisp Puebla porcelain canvas with cobalt glaze & sunlit marigold',
    isDark: false,
    isFree: false,
  ),
  jadeOaxaca(
    id: 'jade_oaxaca',
    displayName: 'Jade Oaxaca',
    subtitle: 'Deep volcanic jade & obsidian with burnished gold & terracotta',
    isDark: true,
    isFree: false,
  ),
  nocheDeFiesta(
    id: 'noche_de_fiesta',
    displayName: 'Noche de Fiesta',
    subtitle:
        'Midnight indigo with multi-color papel picado banners & marigold glow',
    isDark: true,
    isFree: false,
  );

  const AppAppearanceThemeId({
    required this.id,
    required this.displayName,
    required this.subtitle,
    required this.isDark,
    required this.isFree,
  });

  final String id;
  final String displayName;
  final String subtitle;
  final bool isDark;
  final bool isFree;

  bool get isLight => !isDark;

  static AppAppearanceThemeId fromId(
    String? id, {
    AppAppearanceThemeId fallback = AppAppearanceThemeId.papelYTinta,
  }) {
    if (id == null) {
      return fallback;
    }
    for (final value in AppAppearanceThemeId.values) {
      if (value.id == id) {
        return value;
      }
    }
    return fallback;
  }
}
