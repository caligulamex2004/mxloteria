import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/game_controller.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/loteria_card_widget.dart';
import '../themes/decks_page.dart';

/// App-level **Appearance** showcase (separate from card Decks).
///
/// Mirrors the visual 3-panel gallery card layout of `Settings > Decks`,
/// showing miniature live-rendered **Gritón**, **Full Screen**, and **Tabla**
/// phone previews for all 5 Mexican heritage app themes:
/// - **Free:** Papel & Tinta (Light) and Espresso & Ink (Dark).
/// - **Bonus Heritage Themes** (unlocked automatically when owning any premium
///   card deck): Talavera Daylight (Light), Jade Oaxaca (Dark), and
///   Noche de Fiesta (Dark).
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

  bool _isThemeUnlocked(AppAppearanceThemeId themeId) {
    final c = controller;
    if (c == null) {
      return themeId.isFree;
    }
    return c.isAppearanceUnlocked(themeId);
  }

  bool _isThemeActive(AppAppearanceThemeId themeId) {
    final c = controller;
    if (c == null) {
      return themeId == AppAppearanceThemeId.papelYTinta;
    }
    if (c.matchSystemAppearance) {
      return c.lightAppearanceTheme == themeId ||
          c.darkAppearanceTheme == themeId;
    }
    return c.activeAppearanceTheme == themeId;
  }

  String _activeBadgeLabel(AppAppearanceThemeId themeId) {
    final c = controller;
    if (c != null && c.matchSystemAppearance) {
      return themeId.isDark ? 'Active Dark' : 'Active Light';
    }
    return 'Active';
  }

  String _useButtonLabel(AppAppearanceThemeId themeId) {
    final c = controller;
    if (c != null && c.matchSystemAppearance) {
      return themeId.isDark ? 'Set Dark' : 'Set Light';
    }
    return 'Use';
  }

  void _selectTheme(AppAppearanceThemeId themeId) {
    final c = controller;
    if (c == null || !c.isAppearanceUnlocked(themeId)) {
      return;
    }
    HapticFeedback.selectionClick();
    c.setAppearanceTheme(themeId);
  }

  void _openDecksCatalog(BuildContext context) {
    final c = controller;
    if (c == null) {
      return;
    }
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => DecksPage(controller: c),
      ),
    );
  }

  Future<void> _showThemePreviewSheet(
    BuildContext context,
    AppAppearanceThemeId themeId,
  ) {
    HapticFeedback.selectionClick();
    final deckId = _previewDeckId;
    final deckStyle = _previewDeckStyle;
    final cardId = _previewCardId;
    final colors = AppTheme.colorsFor(themeId);
    final isUnlocked = _isThemeUnlocked(themeId);
    final isActive = _isThemeActive(themeId);

    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        final colorScheme = Theme.of(sheetContext).colorScheme;
        return SafeArea(
          child: Padding(
            key: Key('appearance_preview_sheet_${themeId.id}'),
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        themeId.displayName,
                        style: AppTheme.displayStyleForTheme(
                          themeId,
                          fontSize: 22,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    _ModeBadge(isDark: themeId.isDark, colors: colors),
                    const SizedBox(width: 6),
                    _PaletteDots(colors: colors),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _CraftPersonalityBadge(colors: colors),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        themeId.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style:
                            Theme.of(sheetContext).textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _LabeledPhonePreview(
                        label: 'Gritón',
                        child: _MiniPhoneScreen(
                          colors: colors,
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
                          colors: colors,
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
                          colors: colors,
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
                if (isActive)
                  FilledButton.tonal(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: Text(_activeBadgeLabel(themeId)),
                  )
                else if (isUnlocked)
                  FilledButton(
                    key: Key('preview_use_appearance_${themeId.id}'),
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      _selectTheme(themeId);
                    },
                    child: Text(
                      controller?.matchSystemAppearance == true
                          ? (themeId.isDark
                              ? 'Use as Dark Theme'
                              : 'Use as Light Theme')
                          : 'Use This Theme',
                    ),
                  )
                else ...[
                  FilledButton.icon(
                    key: const Key('appearance_unlock_decks_button'),
                    onPressed: controller == null
                        ? null
                        : () {
                            Navigator.of(sheetContext).pop();
                            _openDecksCatalog(context);
                          },
                    icon: Icon(
                      LoteriaThemeColors.of(sheetContext).icons.decks,
                      size: 18,
                    ),
                    label: const Text('Unlock with Any Premium Deck'),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'All 3 bonus heritage themes unlock automatically when you own any premium card deck.',
                    textAlign: TextAlign.center,
                    style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final c = controller;
    final matchSystem = c?.matchSystemAppearance ?? false;
    final freeThemes = AppAppearanceThemeId.values
        .where((AppAppearanceThemeId t) => t.isFree)
        .toList(growable: false);
    final bonusThemes = AppAppearanceThemeId.values
        .where((AppAppearanceThemeId t) => !t.isFree)
        .toList(growable: false);
    final bonusUnlocked = bonusThemes.isNotEmpty &&
        _isThemeUnlocked(bonusThemes.first);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Appearance'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (c != null) ...[
            Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: SwitchListTile(
                key: const Key('appearance_match_system_switch'),
                secondary: Icon(
                  LoteriaThemeColors.of(context).icons.matchSystem,
                  color: colorScheme.primary,
                ),
                title: const Text(
                  'Match Device Light/Dark',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  matchSystem
                      ? 'Light: ${c.lightAppearanceTheme.displayName} • Dark: ${c.darkAppearanceTheme.displayName}'
                      : 'Automatically switch between your preferred Light and Dark themes.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
                value: matchSystem,
                onChanged: (bool enabled) {
                  HapticFeedback.selectionClick();
                  c.setMatchSystemAppearance(enabled);
                },
              ),
            ),
            const SizedBox(height: 18),
          ],
          Text(
            'App Themes',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Transforms the app colors, typography, button shapes, icons, and Full Screen spotlight independently from your card deck. Tap any theme to preview.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 14),
          for (final themeId in freeThemes) ...[
            _AppearanceShowcaseCard(
              themeId: themeId,
              isActive: _isThemeActive(themeId),
              isUnlocked: true,
              activeLabel: _activeBadgeLabel(themeId),
              useLabel: _useButtonLabel(themeId),
              deckId: _previewDeckId,
              deckStyle: _previewDeckStyle,
              cardId: _previewCardId,
              onPreview: () => _showThemePreviewSheet(context, themeId),
              onSelect: () => _selectTheme(themeId),
            ),
            const SizedBox(height: 12),
          ],
          if (bonusThemes.isNotEmpty) ...[
            const SizedBox(height: 6),
            Padding(
              key: const Key('appearance_bonus_header'),
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Bonus Heritage Themes',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: colorScheme.onSurfaceVariant,
                            letterSpacing: 0.4,
                          ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    bonusUnlocked ? 'Unlocked' : 'With any deck',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: bonusUnlocked
                              ? colorScheme.primary
                              : colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
            ),
            for (final themeId in bonusThemes) ...[
              _AppearanceShowcaseCard(
                themeId: themeId,
                isActive: _isThemeActive(themeId),
                isUnlocked: _isThemeUnlocked(themeId),
                activeLabel: _activeBadgeLabel(themeId),
                useLabel: _useButtonLabel(themeId),
                deckId: _previewDeckId,
                deckStyle: _previewDeckStyle,
                cardId: _previewCardId,
                onPreview: () => _showThemePreviewSheet(context, themeId),
                onSelect: () => _selectTheme(themeId),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    if (c == null) {
      return _buildBody(context);
    }
    return ListenableBuilder(
      listenable: c,
      builder: (BuildContext context, _) => _buildBody(context),
    );
  }
}

class _AppearanceShowcaseCard extends StatelessWidget {
  const _AppearanceShowcaseCard({
    required this.themeId,
    required this.isActive,
    required this.isUnlocked,
    required this.activeLabel,
    required this.useLabel,
    required this.deckId,
    required this.deckStyle,
    required this.cardId,
    required this.onPreview,
    required this.onSelect,
  });

  final AppAppearanceThemeId themeId;
  final bool isActive;
  final bool isUnlocked;
  final String activeLabel;
  final String useLabel;
  final String deckId;
  final DeckThemeStyle deckStyle;
  final int cardId;
  final VoidCallback onPreview;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final colors = AppTheme.colorsFor(themeId);

    Widget trailing;
    if (isActive) {
      trailing = Chip(
        visualDensity: VisualDensity.compact,
        backgroundColor: colorScheme.primaryContainer,
        side: BorderSide.none,
        label: Text(
          activeLabel,
          style: TextStyle(
            color: colorScheme.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    } else if (isUnlocked) {
      trailing = OutlinedButton(
        key: Key('use_appearance_${themeId.id}'),
        onPressed: onSelect,
        child: Text(useLabel),
      );
    } else {
      trailing = const Chip(
        visualDensity: VisualDensity.compact,
        avatar: Icon(Icons.lock_outline, size: 15),
        label: Text('Bonus'),
      );
    }

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: colors.cardShape(
        borderColor: isActive ? colorScheme.primary : colorScheme.outlineVariant,
        borderWidth: isActive ? 2.0 : colors.borderWidth,
      ),
      child: InkWell(
        key: Key('appearance_tile_${themeId.id}'),
        onTap: onPreview,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Visual 3-screen mini phone fan banner (Gritón, Full Screen, Tabla)
            Container(
              height: 126,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[colors.stageStart, colors.stageEnd],
                ),
                border: Border(
                  bottom: BorderSide(
                    color: colors.border.withValues(alpha: 0.7),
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
                            colors.accent.withValues(alpha: 0.16),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                  _MiniScreenFan(
                    key: Key('appearance_fan_${themeId.id}'),
                    colors: colors,
                    deckId: deckId,
                    deckStyle: deckStyle,
                    cardId: cardId,
                  ),
                  Positioned(
                    top: 8,
                    left: 10,
                    child: _ModeBadge(isDark: themeId.isDark, colors: colors),
                  ),
                  Positioned(
                    top: 8,
                    right: 10,
                    child: _CraftPersonalityBadge(
                      colors: colors,
                      onBanner: true,
                    ),
                  ),
                ],
              ),
            ),
            // Metadata & action footer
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
                                themeId.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.displayStyleForTheme(
                                  themeId,
                                  fontSize: 18,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _PaletteDots(colors: colors),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          themeId.subtitle,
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
                  trailing,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeBadge extends StatelessWidget {
  const _ModeBadge({required this.isDark, required this.colors});

  final bool isDark;
  final LoteriaThemeColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: ShapeDecoration(
        color: isDark
            ? Colors.black.withValues(alpha: 0.48)
            : Colors.white.withValues(alpha: 0.82),
        shape: colors.pillShape(
          borderColor: isDark
              ? Colors.white.withValues(alpha: 0.24)
              : Colors.black.withValues(alpha: 0.14),
          borderWidth: 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
            size: 11,
            color: isDark ? Colors.white : const Color(0xFF1C1917),
          ),
          const SizedBox(width: 3),
          Text(
            isDark ? 'Dark' : 'Light',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : const Color(0xFF1C1917),
            ),
          ),
        ],
      ),
    );
  }
}

class _CraftPersonalityBadge extends StatelessWidget {
  const _CraftPersonalityBadge({
    required this.colors,
    this.onBanner = false,
  });

  final LoteriaThemeColors colors;
  final bool onBanner;

  @override
  Widget build(BuildContext context) {
    final bg = onBanner
        ? (colors.isDark
            ? Colors.black.withValues(alpha: 0.52)
            : Colors.white.withValues(alpha: 0.86))
        : colors.mat.withValues(alpha: 0.85);
    final fg = onBanner
        ? (colors.isDark ? colors.ink : const Color(0xFF1C1917))
        : colors.ink;
    final border = onBanner
        ? colors.secondaryAccent.withValues(alpha: 0.6)
        : colors.border;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: ShapeDecoration(
        color: bg,
        shape: colors.pillShape(borderColor: border, borderWidth: 1.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Aa',
            style: TextStyle(
              fontFamily: colors.displayFontFamily,
              fontFamilyFallback: AppTheme.displaySerifFallback,
              fontSize: 10.5,
              fontWeight: colors.displayFontWeight,
              color: colors.accent,
            ),
          ),
          Text(
            ' • ${colors.craftLabel}',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniScreenFan extends StatelessWidget {
  const _MiniScreenFan({
    super.key,
    required this.colors,
    required this.deckId,
    required this.deckStyle,
    required this.cardId,
  });

  final LoteriaThemeColors colors;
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
                colors: colors,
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
                colors: colors,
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
              colors: colors,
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
  const _PaletteDots({required this.colors});

  final LoteriaThemeColors colors;

  @override
  Widget build(BuildContext context) {
    final swatches = colors.hasFestivePalette
        ? colors.festivePalette
        : <Color>[
            colors.canvas,
            colors.ink,
            colors.accent,
            colors.secondaryAccent,
          ];
    final dotSize = colors.hasFestivePalette ? 8.5 : 10.0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < swatches.length; i++) ...[
          if (i > 0) SizedBox(width: colors.hasFestivePalette ? 2.5 : 3),
          Container(
            width: dotSize,
            height: dotSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: swatches[i],
              border: Border.all(
                color: Colors.black.withValues(alpha: 0.25),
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
/// with [LoteriaThemeColors] and the user's currently active card deck.
class _MiniPhoneScreen extends StatelessWidget {
  const _MiniPhoneScreen({
    required this.colors,
    required this.kind,
    required this.deckId,
    required this.deckStyle,
    required this.cardId,
    required this.width,
    required this.height,
    this.elevated = false,
  });

  final LoteriaThemeColors colors;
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
    final bg = isFullscreen ? colors.spotlightBg : colors.canvas;
    final frameBorder = isFullscreen
        ? colors.spotlightInk.withValues(alpha: 0.22)
        : colors.ink.withValues(alpha: 0.22);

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

  OutlinedBorder _miniCardShape({Color? borderColor, double borderWidth = 0.6}) {
    final side = borderColor == null
        ? BorderSide.none
        : BorderSide(color: borderColor, width: borderWidth);
    return switch (colors.shapeStyle) {
      ThemeShapeStyle.editorialSoft => RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: side,
        ),
      ThemeShapeStyle.bistroTailored => RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(3),
          side: side,
        ),
      ThemeShapeStyle.ceramicTile => TalaveraTileBorder(
          radius: 1.5,
          side: side,
          showInnerFrame: false,
          showGlazeSheen: true,
        ),
      ThemeShapeStyle.carvedStoneBevel => BeveledRectangleBorder(
          borderRadius: BorderRadius.circular(3.5),
          side: side,
        ),
      ThemeShapeStyle.fiestaPill => RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(7),
          side: side,
        ),
    };
  }

  OutlinedBorder _miniPillShape({Color? borderColor, double borderWidth = 0.6}) {
    final side = borderColor == null
        ? BorderSide.none
        : BorderSide(color: borderColor, width: borderWidth);
    return switch (colors.shapeStyle) {
      ThemeShapeStyle.editorialSoft => StadiumBorder(side: side),
      ThemeShapeStyle.bistroTailored => RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(2.2),
          side: side,
        ),
      ThemeShapeStyle.ceramicTile => TalaveraTileBorder(
          radius: 1.0,
          side: side,
          showInnerFrame: false,
          showGlazeSheen: true,
        ),
      ThemeShapeStyle.carvedStoneBevel => BeveledRectangleBorder(
          borderRadius: BorderRadius.circular(2.2),
          side: side,
        ),
      ThemeShapeStyle.fiestaPill => PapelPicadoBorder(
          side: side,
          topRadius: 1.4,
          scallopDepth: 1.5,
          scallopSpan: 5.0,
          showCutouts: false,
        ),
    };
  }

  Widget _buildAppBar({
    required Color bg,
    required Color fg,
    required Color divider,
    required int actionDots,
    bool showCraftRule = true,
  }) {
    final craftStrip = !showCraftRule
        ? null
        : switch (colors.craftAccent) {
            ThemeCraftAccent.talaveraDoubleGlaze => Container(
                height: 2.6,
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border(
                    top: BorderSide(
                      color: colors.accent.withValues(alpha: 0.45),
                      width: 0.4,
                    ),
                    bottom: BorderSide(
                      color: colors.accent.withValues(alpha: 0.85),
                      width: 0.7,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (var i = 0; i < 6; i++)
                      Container(
                        width: 1.4,
                        height: 1.4,
                        color: i.isEven
                            ? colors.accent
                            : colors.secondaryAccent,
                      ),
                  ],
                ),
              ),
            ThemeCraftAccent.oaxacaGrecaCarving => Container(
                height: 2.2,
                color: colors.mat,
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (var i = 0; i < 6; i++)
                      Container(
                        width: 3.0,
                        height: 1.2,
                        color: i.isEven
                            ? colors.secondaryAccent.withValues(alpha: 0.8)
                            : colors.accent.withValues(alpha: 0.85),
                      ),
                  ],
                ),
              ),
            ThemeCraftAccent.fiestaGlowRibbon => SizedBox(
                height: 3.0,
                child: Row(
                  children: [
                    for (var i = 0; i < 6; i++) ...[
                      if (i > 0) const SizedBox(width: 1.0),
                      Expanded(
                        child: Container(
                          decoration: ShapeDecoration(
                            color: colors.festiveSlot(
                              i,
                              fallback: colors.accent,
                            ),
                            shape: const PapelPicadoBorder(
                              topRadius: 0.4,
                              scallopDepth: 1.0,
                              scallopSpan: 3.0,
                              showCutouts: false,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ThemeCraftAccent.bistroBrassRule => Container(
                height: 1.0,
                color: colors.secondaryAccent.withValues(alpha: 0.45),
              ),
            ThemeCraftAccent.editorialHairline => Container(
                height: 0.6,
                color: divider,
              ),
          };

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: height * 0.13,
          padding: EdgeInsets.symmetric(horizontal: width * 0.08),
          color: bg,
          child: Row(
            children: [
              Container(
                width: width * 0.38,
                height: math.max(2.5, height * 0.026),
                decoration: BoxDecoration(
                  color: fg.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(
                    colors.shapeStyle == ThemeShapeStyle.carvedStoneBevel ||
                            colors.shapeStyle == ThemeShapeStyle.ceramicTile
                        ? 0.6
                        : 2,
                  ),
                ),
              ),
              const Spacer(),
              for (var i = 0; i < actionDots; i++) ...[
                if (i > 0) SizedBox(width: width * 0.04),
                Container(
                  width: math.max(3.0, width * 0.06),
                  height: math.max(3.0, width * 0.06),
                  decoration: BoxDecoration(
                    shape: colors.shapeStyle ==
                                ThemeShapeStyle.carvedStoneBevel ||
                            colors.shapeStyle == ThemeShapeStyle.ceramicTile
                        ? BoxShape.rectangle
                        : BoxShape.circle,
                    color: fg.withValues(alpha: 0.55),
                  ),
                ),
              ],
            ],
          ),
        ),
        ?craftStrip,
      ],
    );
  }

  Widget _buildBottomNav({required int activeIndex}) {
    return Container(
      height: height * 0.11,
      padding: EdgeInsets.symmetric(horizontal: width * 0.10),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border, width: 0.6)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var i = 0; i < 3; i++)
            Container(
              width: width * (i == activeIndex ? 0.22 : 0.12),
              height: math.max(3.0, height * 0.036),
              decoration: ShapeDecoration(
                color: colors.hasFestivePalette
                    ? colors
                        .festiveSlot(i + 3, fallback: colors.accent)
                        .withValues(alpha: i == activeIndex ? 0.92 : 0.45)
                    : i == activeIndex
                        ? (colors.shapeStyle == ThemeShapeStyle.carvedStoneBevel
                                ? colors.secondaryAccent
                                : colors.accent)
                            .withValues(alpha: 0.88)
                        : colors.mutedInk.withValues(alpha: 0.4),
                shape: _miniPillShape(),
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
          bg: colors.canvas,
          fg: colors.ink,
          divider: colors.border,
          actionDots: 3,
        ),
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
                decoration: ShapeDecoration(
                  color: colors.surface,
                  shape: _miniPillShape(
                    borderColor: colors.hasFestivePalette
                        ? colors.festiveSlot(2, fallback: colors.border)
                        : colors.border,
                  ),
                ),
              ),
              const Spacer(),
              Container(
                width: width * 0.24,
                height: math.max(4.0, height * 0.042),
                decoration: ShapeDecoration(
                  color: colors.mat,
                  shape: _miniPillShape(
                    borderColor: colors.hasFestivePalette
                        ? colors.festiveSlot(1, fallback: colors.border)
                        : null,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.14,
              vertical: height * 0.015,
            ),
            child: Center(child: _miniArtworkCard()),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            width * 0.08,
            height * 0.02,
            width * 0.08,
            height * 0.03,
          ),
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: ShapeDecoration(
              color: colors.surface,
              shape: _miniCardShape(borderColor: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: 0.62,
                  child: Container(height: 1.8, color: colors.accent),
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
                                color: colors.ink.withValues(alpha: 0.8),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                          SizedBox(width: width * 0.06),
                          Container(
                            width: width * 0.26,
                            height: math.max(5.5, height * 0.056),
                            decoration: ShapeDecoration(
                              color: colors.accent,
                              shape: _miniPillShape(),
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
                                height: math.max(3.2, height * 0.034),
                                decoration: ShapeDecoration(
                                  color: colors.hasFestivePalette
                                      ? colors
                                          .festiveSlot(
                                            i + 3,
                                            fallback: colors.mat,
                                          )
                                          .withValues(alpha: 0.85)
                                      : colors.mat,
                                  shape: _miniPillShape(),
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
          bg: colors.spotlightBg,
          fg: colors.spotlightInk,
          divider: Colors.transparent,
          actionDots: 2,
          showCraftRule: false,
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
        Padding(
          padding: EdgeInsets.fromLTRB(
            width * 0.08,
            height * 0.02,
            width * 0.08,
            height * 0.06,
          ),
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: ShapeDecoration(
              color: colors.spotlightSurface,
              shape: _miniCardShape(
                borderColor: colors.spotlightInk.withValues(alpha: 0.16),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: 0.54,
                  child: Container(height: 1.8, color: colors.accent),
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
                                color: colors.spotlightInk.withValues(alpha: 0.9),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                          SizedBox(width: width * 0.06),
                          Container(
                            width: width * 0.26,
                            height: math.max(5.5, height * 0.056),
                            decoration: ShapeDecoration(
                              color: colors.accent,
                              shape: _miniPillShape(),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: height * 0.02),
                      Container(
                        width: width * 0.56,
                        height: math.max(2.0, height * 0.018),
                        decoration: BoxDecoration(
                          color: colors.spotlightInk.withValues(alpha: 0.45),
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
    const markedIndices = <int>{0, 1, 2, 3, 6, 11};
    const winningIndices = <int>{0, 1, 2, 3};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildAppBar(
          bg: colors.canvas,
          fg: colors.ink,
          divider: colors.border,
          actionDots: 2,
        ),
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
            decoration: ShapeDecoration(
              color: colors.surface,
              shape: _miniCardShape(borderColor: colors.border),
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
                      color: colors.ink.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: width * 0.07),
            child: Container(
              padding: EdgeInsets.all(width * 0.035),
              decoration: ShapeDecoration(
                color: colors.mat,
                shape: _miniCardShape(
                  borderColor: colors.secondaryAccent.withValues(alpha: 0.7),
                  borderWidth: 0.9,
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
                                        ? colors.secondaryAccent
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
                                            color: colors.accent,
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
                decoration: ShapeDecoration(
                  color: colors.surface,
                  shape: _miniPillShape(
                    borderColor: colors.hasFestivePalette
                        ? colors.festiveSlot(2, fallback: colors.border)
                        : colors.border,
                  ),
                ),
              ),
              SizedBox(width: width * 0.03),
              Container(
                width: width * 0.21,
                height: math.max(5.5, height * 0.056),
                decoration: ShapeDecoration(
                  color: colors.surface,
                  shape: _miniPillShape(
                    borderColor: colors.hasFestivePalette
                        ? colors.festiveSlot(4, fallback: colors.border)
                        : colors.border,
                  ),
                ),
              ),
              SizedBox(width: width * 0.04),
              Expanded(
                child: Container(
                  height: math.max(5.5, height * 0.056),
                  decoration: ShapeDecoration(
                    color: colors.secondaryAccent,
                    shape: _miniPillShape(),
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
