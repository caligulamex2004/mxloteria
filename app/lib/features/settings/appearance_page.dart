import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/game_controller.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/loteria_card_widget.dart';

/// Visual palette specification for an app-wide Appearance theme preview.
@immutable
class _AppThemePreviewSpec {
  const _AppThemePreviewSpec({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.isActive,
    required this.isComingSoon,
    required this.stageStart,
    required this.stageEnd,
    required this.canvas,
    required this.surface,
    required this.mat,
    required this.border,
    required this.ink,
    required this.mutedInk,
    required this.accent,
    required this.secondaryAccent,
    required this.spotlightBg,
    required this.spotlightSurface,
    required this.spotlightInk,
  });

  final String id;
  final String name;
  final String subtitle;
  final bool isActive;
  final bool isComingSoon;
  final Color stageStart;
  final Color stageEnd;
  final Color canvas;
  final Color surface;
  final Color mat;
  final Color border;
  final Color ink;
  final Color mutedInk;
  final Color accent;
  final Color secondaryAccent;
  final Color spotlightBg;
  final Color spotlightSurface;
  final Color spotlightInk;
}

const List<_AppThemePreviewSpec> _kAppearanceThemes = <_AppThemePreviewSpec>[
  _AppThemePreviewSpec(
    id: 'papel_y_tinta',
    name: AppTheme.currentThemeName,
    subtitle: 'Warm alabaster linen, deep editorial ink & heritage vermilion',
    isActive: true,
    isComingSoon: false,
    stageStart: Color(0xFFF6EFE4),
    stageEnd: Color(0xFFE7DAC5),
    canvas: AppTheme.alabasterCanvas,
    surface: AppTheme.paperWhite,
    mat: AppTheme.linenMat,
    border: AppTheme.hairlineBorder,
    ink: AppTheme.deepInk,
    mutedInk: AppTheme.warmGraphite,
    accent: AppTheme.vermilion,
    secondaryAccent: AppTheme.ochreGold,
    spotlightBg: AppTheme.charcoalSpotlight,
    spotlightSurface: AppTheme.charcoalSurface,
    spotlightInk: AppTheme.alabasterCanvas,
  ),
  _AppThemePreviewSpec(
    id: 'espresso_ink',
    name: 'Espresso & Ink',
    subtitle: 'Low-glare roasted espresso dark mode for cozy evening game nights',
    isActive: false,
    isComingSoon: true,
    stageStart: Color(0xFF231D18),
    stageEnd: Color(0xFF120E0C),
    canvas: Color(0xFF161210),
    surface: Color(0xFF241E1A),
    mat: Color(0xFF2E2620),
    border: Color(0xFF3F352D),
    ink: Color(0xFFF5EFE6),
    mutedInk: Color(0xFFA99D90),
    accent: Color(0xFFE0484D),
    secondaryAccent: Color(0xFFE4AA3C),
    spotlightBg: Color(0xFF0C0A09),
    spotlightSurface: Color(0xFF1D1815),
    spotlightInk: Color(0xFFF7F1E8),
  ),
  _AppThemePreviewSpec(
    id: 'talavera_daylight',
    name: 'Talavera Daylight',
    subtitle: 'Crisp Puebla porcelain canvas with cobalt glaze & sunlit marigold',
    isActive: false,
    isComingSoon: true,
    stageStart: Color(0xFFEBF1F8),
    stageEnd: Color(0xFFD5E1F0),
    canvas: Color(0xFFF5F8FC),
    surface: Color(0xFFFFFFFF),
    mat: Color(0xFFE4ECF6),
    border: Color(0xFFCBD8EA),
    ink: Color(0xFF142847),
    mutedInk: Color(0xFF566B8A),
    accent: Color(0xFF1E5094),
    secondaryAccent: Color(0xFFD98A1A),
    spotlightBg: Color(0xFF0E1B30),
    spotlightSurface: Color(0xFF1A2B47),
    spotlightInk: Color(0xFFF2F6FC),
  ),
];

/// App-level **Appearance** showcase (separate from card Decks).
///
/// Mirrors the visual 3-panel gallery card layout of `Settings > Decks`,
/// showing miniature live-rendered **Gritón**, **Full Screen**, and **Tabla**
/// phone previews for each app theme plus a tap-to-inspect preview sheet.
class AppearancePage extends StatelessWidget {
  const AppearancePage({
    super.key,
    this.controller,
  });

  final GameController? controller;

  String get _previewDeckId =>
      controller?.activeDeckTheme.id ?? DeckThemeId.classic.id;

  DeckThemeStyle get _previewDeckStyle =>
      controller?.deckStyle ?? DeckThemeStyle.classic;

  int get _previewCardId {
    final activeTheme = controller?.activeDeckTheme ?? DeckThemeId.classic;
    final entry = DeckCatalog.entryFor(activeTheme);
    return entry.previewCardIds.isNotEmpty ? entry.previewCardIds.first : 1;
  }

  Future<void> _showThemePreviewSheet(
    BuildContext context,
    _AppThemePreviewSpec spec,
  ) {
    HapticFeedback.selectionClick();
    final deckId = _previewDeckId;
    final deckStyle = _previewDeckStyle;
    final cardId = _previewCardId;

    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        final colorScheme = Theme.of(sheetContext).colorScheme;
        return SafeArea(
          child: Padding(
            key: Key('appearance_preview_sheet_${spec.id}'),
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        spec.name,
                        style: AppTheme.displaySerif(sheetContext, fontSize: 22),
                      ),
                    ),
                    _PaletteDots(spec: spec),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  spec.subtitle,
                  style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _LabeledPhonePreview(
                        label: 'Gritón',
                        child: _MiniPhoneScreen(
                          spec: spec,
                          kind: _MiniScreenKind.griton,
                          deckId: deckId,
                          deckStyle: deckStyle,
                          cardId: cardId,
                          width: 92,
                          height: 172,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _LabeledPhonePreview(
                        label: 'Full Screen',
                        child: _MiniPhoneScreen(
                          spec: spec,
                          kind: _MiniScreenKind.fullscreen,
                          deckId: deckId,
                          deckStyle: deckStyle,
                          cardId: cardId,
                          width: 92,
                          height: 172,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _LabeledPhonePreview(
                        label: 'Tabla',
                        child: _MiniPhoneScreen(
                          spec: spec,
                          kind: _MiniScreenKind.tabla,
                          deckId: deckId,
                          deckStyle: deckStyle,
                          cardId: cardId,
                          width: 92,
                          height: 172,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                if (spec.isActive)
                  FilledButton.tonal(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: const Text('Currently Active'),
                  )
                else
                  Text(
                    'Coming soon — planned for a future update.',
                    textAlign: TextAlign.center,
                    style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final availableThemes = _kAppearanceThemes
        .where((_AppThemePreviewSpec t) => !t.isComingSoon)
        .toList(growable: false);
    final upcomingThemes = _kAppearanceThemes
        .where((_AppThemePreviewSpec t) => t.isComingSoon)
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Appearance'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'App Theme',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Controls the app interface colors and typography separately from your card deck. Tap any theme to preview Gritón, Full Screen, and Tabla.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 14),
          for (final spec in availableThemes) ...[
            _AppearanceShowcaseCard(
              spec: spec,
              deckId: _previewDeckId,
              deckStyle: _previewDeckStyle,
              cardId: _previewCardId,
              onTap: () => _showThemePreviewSheet(context, spec),
            ),
            const SizedBox(height: 12),
          ],
          if (upcomingThemes.isNotEmpty) ...[
            const SizedBox(height: 6),
            Padding(
              key: const Key('appearance_coming_soon_header'),
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Text(
                    'Coming Soon',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: colorScheme.onSurfaceVariant,
                          letterSpacing: 0.4,
                        ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Divider(
                      color: colorScheme.outlineVariant,
                      height: 1,
                    ),
                  ),
                ],
              ),
            ),
            for (final spec in upcomingThemes) ...[
              _AppearanceShowcaseCard(
                spec: spec,
                deckId: _previewDeckId,
                deckStyle: _previewDeckStyle,
                cardId: _previewCardId,
                onTap: () => _showThemePreviewSheet(context, spec),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ],
      ),
    );
  }
}

class _AppearanceShowcaseCard extends StatelessWidget {
  const _AppearanceShowcaseCard({
    required this.spec,
    required this.deckId,
    required this.deckStyle,
    required this.cardId,
    required this.onTap,
  });

  final _AppThemePreviewSpec spec;
  final String deckId;
  final DeckThemeStyle deckStyle;
  final int cardId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: spec.isActive
              ? colorScheme.primary
              : colorScheme.outlineVariant,
          width: spec.isActive ? 2.0 : 1.0,
        ),
      ),
      child: InkWell(
        key: Key('appearance_tile_${spec.id}'),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Visual 3-screen mini phone fan banner (Gritón, Full Screen, Tabla)
            Container(
              height: 128,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[spec.stageStart, spec.stageEnd],
                ),
                border: Border(
                  bottom: BorderSide(
                    color: spec.border.withValues(alpha: 0.7),
                    width: 1,
                  ),
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment.center,
                          radius: 0.85,
                          colors: <Color>[
                            spec.accent.withValues(alpha: 0.14),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                  _MiniScreenFan(
                    key: Key('appearance_fan_${spec.id}'),
                    spec: spec,
                    deckId: deckId,
                    deckStyle: deckStyle,
                    cardId: cardId,
                  ),
                ],
              ),
            ),
            // Metadata & status footer
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 12, 11),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                spec.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    AppTheme.displaySerif(context, fontSize: 18),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _PaletteDots(spec: spec),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          spec.subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (spec.isActive)
                    Chip(
                      visualDensity: VisualDensity.compact,
                      backgroundColor: colorScheme.primaryContainer,
                      side: BorderSide.none,
                      label: Text(
                        'Active',
                        style: TextStyle(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  else
                    const Chip(
                      visualDensity: VisualDensity.compact,
                      avatar: Icon(Icons.schedule, size: 15),
                      label: Text('Coming Soon'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniScreenFan extends StatelessWidget {
  const _MiniScreenFan({
    super.key,
    required this.spec,
    required this.deckId,
    required this.deckStyle,
    required this.cardId,
  });

  final _AppThemePreviewSpec spec;
  final String deckId;
  final DeckThemeStyle deckStyle;
  final int cardId;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 230,
      height: 114,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Transform.translate(
            offset: const Offset(-62, 5),
            child: Transform.rotate(
              angle: -6.5 * math.pi / 180,
              child: _MiniPhoneScreen(
                spec: spec,
                kind: _MiniScreenKind.griton,
                deckId: deckId,
                deckStyle: deckStyle,
                cardId: cardId,
                width: 56,
                height: 98,
              ),
            ),
          ),
          Transform.translate(
            offset: const Offset(62, 5),
            child: Transform.rotate(
              angle: 6.5 * math.pi / 180,
              child: _MiniPhoneScreen(
                spec: spec,
                kind: _MiniScreenKind.tabla,
                deckId: deckId,
                deckStyle: deckStyle,
                cardId: cardId,
                width: 56,
                height: 98,
              ),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -1),
            child: _MiniPhoneScreen(
              spec: spec,
              kind: _MiniScreenKind.fullscreen,
              deckId: deckId,
              deckStyle: deckStyle,
              cardId: cardId,
              width: 62,
              height: 108,
              elevated: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _LabeledPhonePreview extends StatelessWidget {
  const _LabeledPhonePreview({
    required this.label,
    required this.child,
  });

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(child: child),
        const SizedBox(height: 8),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}

class _PaletteDots extends StatelessWidget {
  const _PaletteDots({required this.spec});

  final _AppThemePreviewSpec spec;

  @override
  Widget build(BuildContext context) {
    final colors = <Color>[
      spec.canvas,
      spec.ink,
      spec.accent,
      spec.secondaryAccent,
    ];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < colors.length; i++) ...[
          if (i > 0) const SizedBox(width: 3),
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors[i],
              border: Border.all(
                color: Colors.black.withValues(alpha: 0.2),
                width: 0.7,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

enum _MiniScreenKind { griton, fullscreen, tabla }

/// Miniature schematic phone render of Gritón, Full Screen, or Tabla styled
/// with [_AppThemePreviewSpec] and the user's currently active card deck.
class _MiniPhoneScreen extends StatelessWidget {
  const _MiniPhoneScreen({
    required this.spec,
    required this.kind,
    required this.deckId,
    required this.deckStyle,
    required this.cardId,
    required this.width,
    required this.height,
    this.elevated = false,
  });

  final _AppThemePreviewSpec spec;
  final _MiniScreenKind kind;
  final String deckId;
  final DeckThemeStyle deckStyle;
  final int cardId;
  final double width;
  final double height;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final isFullscreen = kind == _MiniScreenKind.fullscreen;
    final bg = isFullscreen ? spec.spotlightBg : spec.canvas;
    final frameBorder = isFullscreen
        ? spec.spotlightInk.withValues(alpha: 0.22)
        : spec.ink.withValues(alpha: 0.22);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(width * 0.16),
        border: Border.all(
          color: frameBorder,
          width: elevated ? 1.8 : 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: elevated ? 0.30 : 0.18),
            blurRadius: elevated ? 11 : 6,
            offset: Offset(0, elevated ? 4 : 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(width * 0.16 - 1.2),
        child: switch (kind) {
          _MiniScreenKind.griton => _buildGritonBody(),
          _MiniScreenKind.fullscreen => _buildFullscreenBody(),
          _MiniScreenKind.tabla => _buildTablaBody(),
        },
      ),
    );
  }

  Widget _miniArtworkCard() {
    final padded = cardId.toString().padLeft(2, '0');
    final imagePath = 'assets/decks/$deckId/$padded.webp';
    return AspectRatio(
      aspectRatio: 2 / 3,
      child: Container(
        decoration: BoxDecoration(
          color: deckStyle.backgroundColor,
          borderRadius: BorderRadius.circular(3.5),
          border: Border.all(
            color: deckStyle.outerBorderColor,
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 3,
              offset: const Offset(0, 1.5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(2.5),
          child: Image.asset(
            imagePath,
            fit: BoxFit.cover,
            cacheWidth: 96,
            errorBuilder: (_, _, _) => Center(
              child: DeckTokenEmblem(
                kind: deckStyle.tokenKind,
                color: deckStyle.cornerAccentColor,
                cutoutColor: deckStyle.backgroundColor,
                size: width * 0.22,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar({
    required Color bg,
    required Color fg,
    required Color divider,
    required int actionDots,
  }) {
    return Container(
      height: height * 0.13,
      padding: EdgeInsets.symmetric(horizontal: width * 0.08),
      decoration: BoxDecoration(
        color: bg,
        border: Border(bottom: BorderSide(color: divider, width: 0.6)),
      ),
      child: Row(
        children: [
          Container(
            width: width * 0.38,
            height: math.max(2.5, height * 0.026),
            decoration: BoxDecoration(
              color: fg.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const Spacer(),
          for (var i = 0; i < actionDots; i++) ...[
            if (i > 0) SizedBox(width: width * 0.04),
            Container(
              width: math.max(3.0, width * 0.06),
              height: math.max(3.0, width * 0.06),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: fg.withValues(alpha: 0.55),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBottomNav({required int activeIndex}) {
    return Container(
      height: height * 0.11,
      padding: EdgeInsets.symmetric(horizontal: width * 0.10),
      decoration: BoxDecoration(
        color: spec.surface,
        border: Border(top: BorderSide(color: spec.border, width: 0.6)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var i = 0; i < 3; i++)
            Container(
              width: width * (i == activeIndex ? 0.22 : 0.12),
              height: math.max(3.0, height * 0.036),
              decoration: BoxDecoration(
                color: i == activeIndex
                    ? spec.accent.withValues(alpha: 0.85)
                    : spec.mutedInk.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildGritonBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildAppBar(
          bg: spec.canvas,
          fg: spec.ink,
          divider: spec.border,
          actionDots: 3,
        ),
        // Deck pill + counter strip
        Padding(
          padding: EdgeInsets.fromLTRB(
            width * 0.08,
            height * 0.025,
            width * 0.08,
            height * 0.02,
          ),
          child: Row(
            children: [
              Container(
                width: width * 0.34,
                height: math.max(4.0, height * 0.042),
                decoration: BoxDecoration(
                  color: spec.surface,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: spec.border, width: 0.6),
                ),
              ),
              const Spacer(),
              Container(
                width: width * 0.24,
                height: math.max(4.0, height * 0.042),
                decoration: BoxDecoration(
                  color: spec.mat,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ],
          ),
        ),
        // Hero card stage
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.14,
              vertical: height * 0.015,
            ),
            child: Center(child: _miniArtworkCard()),
          ),
        ),
        // Unified compact control dock with flush accent bar
        Padding(
          padding: EdgeInsets.fromLTRB(
            width * 0.08,
            height * 0.02,
            width * 0.08,
            height * 0.03,
          ),
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: spec.surface,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: spec.border, width: 0.6),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: 0.62,
                  child: Container(height: 1.8, color: spec.accent),
                ),
                Padding(
                  padding: EdgeInsets.all(width * 0.055),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: math.max(2.5, height * 0.025),
                              decoration: BoxDecoration(
                                color: spec.ink.withValues(alpha: 0.8),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                          SizedBox(width: width * 0.06),
                          Container(
                            width: width * 0.26,
                            height: math.max(5.5, height * 0.056),
                            decoration: BoxDecoration(
                              color: spec.accent,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: height * 0.022),
                      Row(
                        children: [
                          for (var i = 0; i < 3; i++) ...[
                            if (i > 0) SizedBox(width: width * 0.03),
                            Expanded(
                              child: Container(
                                height: math.max(3.0, height * 0.032),
                                decoration: BoxDecoration(
                                  color: spec.mat,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        _buildBottomNav(activeIndex: 0),
      ],
    );
  }

  Widget _buildFullscreenBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildAppBar(
          bg: spec.spotlightBg,
          fg: spec.spotlightInk,
          divider: Colors.transparent,
          actionDots: 2,
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.11,
              vertical: height * 0.02,
            ),
            child: Center(child: _miniArtworkCard()),
          ),
        ),
        // Floating dark theater dock
        Padding(
          padding: EdgeInsets.fromLTRB(
            width * 0.08,
            height * 0.02,
            width * 0.08,
            height * 0.06,
          ),
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: spec.spotlightSurface,
              borderRadius: BorderRadius.circular(4.5),
              border: Border.all(
                color: spec.spotlightInk.withValues(alpha: 0.14),
                width: 0.6,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: 0.54,
                  child: Container(height: 1.8, color: spec.accent),
                ),
                Padding(
                  padding: EdgeInsets.all(width * 0.06),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: math.max(2.6, height * 0.026),
                              decoration: BoxDecoration(
                                color: spec.spotlightInk.withValues(alpha: 0.9),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                          SizedBox(width: width * 0.06),
                          Container(
                            width: width * 0.26,
                            height: math.max(5.5, height * 0.056),
                            decoration: BoxDecoration(
                              color: spec.accent,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: height * 0.02),
                      Container(
                        width: width * 0.56,
                        height: math.max(2.0, height * 0.018),
                        decoration: BoxDecoration(
                          color: spec.spotlightInk.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTablaBody() {
    // Highlight row 0 with winning gold ring + marked frijolito dots
    const markedIndices = <int>{0, 1, 2, 3, 6, 11};
    const winningIndices = <int>{0, 1, 2, 3};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildAppBar(
          bg: spec.canvas,
          fg: spec.ink,
          divider: spec.border,
          actionDots: 2,
        ),
        // Compact Now Calling strip
        Padding(
          padding: EdgeInsets.fromLTRB(
            width * 0.07,
            height * 0.022,
            width * 0.07,
            height * 0.02,
          ),
          child: Container(
            height: height * 0.10,
            padding: EdgeInsets.symmetric(horizontal: width * 0.05),
            decoration: BoxDecoration(
              color: spec.surface,
              borderRadius: BorderRadius.circular(3.5),
              border: Border.all(color: spec.border, width: 0.6),
            ),
            child: Row(
              children: [
                Container(
                  width: width * 0.11,
                  height: height * 0.065,
                  decoration: BoxDecoration(
                    color: deckStyle.backgroundColor,
                    borderRadius: BorderRadius.circular(1.5),
                    border: Border.all(
                      color: deckStyle.outerBorderColor,
                      width: 0.6,
                    ),
                  ),
                ),
                SizedBox(width: width * 0.05),
                Expanded(
                  child: Container(
                    height: math.max(2.2, height * 0.022),
                    decoration: BoxDecoration(
                      color: spec.ink.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        // 4x4 Tabletop Mat + Grid
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: width * 0.07),
            child: Container(
              padding: EdgeInsets.all(width * 0.035),
              decoration: BoxDecoration(
                color: spec.mat,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: spec.secondaryAccent.withValues(alpha: 0.7),
                  width: 0.9,
                ),
              ),
              child: Column(
                children: [
                  for (var row = 0; row < 4; row++) ...[
                    if (row > 0) SizedBox(height: width * 0.022),
                    Expanded(
                      child: Row(
                        children: [
                          for (var col = 0; col < 4; col++) ...[
                            if (col > 0) SizedBox(width: width * 0.022),
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: deckStyle.backgroundColor,
                                  borderRadius: BorderRadius.circular(1.6),
                                  border: Border.all(
                                    color: winningIndices.contains(row * 4 + col)
                                        ? spec.secondaryAccent
                                        : deckStyle.outerBorderColor
                                            .withValues(alpha: 0.65),
                                    width: winningIndices.contains(row * 4 + col)
                                        ? 0.9
                                        : 0.5,
                                  ),
                                ),
                                child: markedIndices.contains(row * 4 + col)
                                    ? Center(
                                        child: Container(
                                          width: width * 0.085,
                                          height: width * 0.085,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: spec.accent,
                                          ),
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        // Bottom Clear / Shuffle / ¡Lotería! bar
        Padding(
          padding: EdgeInsets.fromLTRB(
            width * 0.07,
            height * 0.022,
            width * 0.07,
            height * 0.025,
          ),
          child: Row(
            children: [
              Container(
                width: width * 0.21,
                height: math.max(5.5, height * 0.056),
                decoration: BoxDecoration(
                  color: spec.surface,
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(color: spec.border, width: 0.6),
                ),
              ),
              SizedBox(width: width * 0.03),
              Container(
                width: width * 0.21,
                height: math.max(5.5, height * 0.056),
                decoration: BoxDecoration(
                  color: spec.surface,
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(color: spec.border, width: 0.6),
                ),
              ),
              SizedBox(width: width * 0.04),
              Expanded(
                child: Container(
                  height: math.max(5.5, height * 0.056),
                  decoration: BoxDecoration(
                    color: spec.secondaryAccent,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ),
        ),
        _buildBottomNav(activeIndex: 1),
      ],
    );
  }
}
