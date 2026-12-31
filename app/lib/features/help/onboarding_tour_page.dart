import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/game_controller.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/loteria_card_widget.dart';
import '../caller/griton_card_back.dart';

/// Launches the interactive 5-slide **Loteria MX** walkthrough as a modal route.
Future<void> showOnboardingTour(
  BuildContext context, {
  required GameController controller,
  bool markCompletedOnDismiss = true,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (BuildContext context) => OnboardingTourPage(
        controller: controller,
        markCompletedOnDismiss: markCompletedOnDismiss,
      ),
    ),
  );
}

/// Interactive 5-slide onboarding walkthrough teaching both traditional Mexican
/// Lotería rules and how to use **Loteria MX** (Gritón, Tabla, Big Screen &
/// Party Play, Printable Tablas, Decks, and Heritage Appearance Themes).
///
/// Dynamically adapts to the user's active Appearance theme and active Deck.
class OnboardingTourPage extends StatefulWidget {
  const OnboardingTourPage({
    super.key,
    required this.controller,
    this.markCompletedOnDismiss = true,
  });

  final GameController controller;
  final bool markCompletedOnDismiss;

  @override
  State<OnboardingTourPage> createState() => _OnboardingTourPageState();
}

class _OnboardingTourPageState extends State<OnboardingTourPage> {
  static const int _slideCount = 5;

  late final PageController _pageController;
  int _currentPage = 0;

  // Slide 2 (Interactive Gritón demo) state: 0 = Card Back, 1..3 = dealt cards.
  int _demoDealIndex = 0;

  // Slide 3 (Interactive Tabla demo) state: row 1 has 3 pre-marked cells
  // (indices 4, 5, 6); tapping index 7 completes "Any Line" (Línea)!
  bool _demoTablaWon = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<LoteriaCard> _previewCards() {
    final deck = widget.controller.deck;
    final entry = DeckCatalog.entryFor(widget.controller.activeDeckTheme);
    final selected = <LoteriaCard>[];
    for (final id in entry.previewCardIds) {
      final card = deck.cardById(id);
      if (card != null) {
        selected.add(card);
      }
    }
    for (final card in deck.cards) {
      if (selected.length >= 3) {
        break;
      }
      if (!selected.any((c) => c.id == card.id)) {
        selected.add(card);
      }
    }
    return selected;
  }

  List<LoteriaCard> _demoTablaCards() {
    final cards = widget.controller.deck.cards;
    return cards.take(16).toList(growable: false);
  }

  void _handleDemoDeal() {
    HapticFeedback.lightImpact();
    setState(() {
      _demoDealIndex = (_demoDealIndex + 1) % 4;
    });
  }

  void _handleDemoTablaTap() {
    HapticFeedback.mediumImpact();
    setState(() {
      _demoTablaWon = !_demoTablaWon;
    });
  }

  Future<void> _goToPage(int index) async {
    HapticFeedback.selectionClick();
    await _pageController.animateToPage(
      index.clamp(0, _slideCount - 1),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _completeAndClose() async {
    HapticFeedback.mediumImpact();
    if (widget.markCompletedOnDismiss) {
      await widget.controller.markOnboardingCompleted();
    }
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeColors = LoteriaThemeColors.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final isLastPage = _currentPage == _slideCount - 1;
    final deckStyle = widget.controller.deckStyle;
    final deckName = widget.controller.activeDeckTheme.displayName;
    final previewCards = _previewCards();
    final tablaCards = _demoTablaCards();

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (bool didPop, _) {
        if (didPop && widget.markCompletedOnDismiss) {
          widget.controller.markOnboardingCompleted();
        }
      },
      child: Scaffold(
        key: const Key('onboarding_tour_page'),
        backgroundColor: themeColors.canvas,
        body: SafeArea(
          child: Column(
            children: [
              // Top bar: Step indicator + Skip
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 12, 6),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: ShapeDecoration(
                        color: themeColors.surface,
                        shape: themeColors.pillShape(
                          borderColor: themeColors.border,
                        ),
                      ),
                      child: Text(
                        '${_currentPage + 1} / $_slideCount',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: themeColors.ink,
                            ),
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      key: const Key('onboarding_skip_button'),
                      onPressed: _completeAndClose,
                      child: const Text('Skip'),
                    ),
                  ],
                ),
              ),

              // Swipeable 5-slide PageView
              Expanded(
                child: PageView(
                  controller: _pageController,
                  onPageChanged: (int index) {
                    setState(() {
                      _currentPage = index;
                    });
                  },
                  children: [
                    _SlideScrollShell(
                      child: _WelcomeSlide(
                        previewCards: previewCards,
                        deckStyle: deckStyle,
                        deckName: deckName,
                        fallbackForCard:
                            widget.controller.fallbackImagePathForCard,
                      ),
                    ),
                    _SlideScrollShell(
                      child: _GritonDemoSlide(
                        dealIndex: _demoDealIndex,
                        demoCards: previewCards,
                        deckName: deckName,
                        deckStyle: deckStyle,
                        totalCards: widget.controller.deck.cards.length,
                        fallbackForCard:
                            widget.controller.fallbackImagePathForCard,
                        onDeal: _handleDemoDeal,
                      ),
                    ),
                    _SlideScrollShell(
                      child: _TablaDemoSlide(
                        cards: tablaCards,
                        deckStyle: deckStyle,
                        hasWon: _demoTablaWon,
                        fallbackForCard:
                            widget.controller.fallbackImagePathForCard,
                        onToggleWinCell: _handleDemoTablaTap,
                      ),
                    ),
                    const _SlideScrollShell(
                      child: _PlayTogetherSlide(),
                    ),
                    const _SlideScrollShell(
                      child: _PersonalizeSlide(),
                    ),
                  ],
                ),
              ),

              // Bottom progress dots + Back / Next / Start Playing CTA
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _slideCount; i++) ...[
                          if (i > 0) const SizedBox(width: 7),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            width: i == _currentPage ? 24 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: i == _currentPage
                                  ? themeColors.accent
                                  : colorScheme.onSurfaceVariant
                                      .withValues(alpha: 0.28),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        if (_currentPage > 0) ...[
                          OutlinedButton(
                            key: const Key('onboarding_back_button'),
                            onPressed: () => _goToPage(_currentPage - 1),
                            child: const Text('Back'),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: FilledButton(
                            key: Key(
                              isLastPage
                                  ? 'onboarding_finish_button'
                                  : 'onboarding_next_button',
                            ),
                            onPressed: isLastPage
                                ? _completeAndClose
                                : () => _goToPage(_currentPage + 1),
                            child: Text(
                              isLastPage ? '¡Corre y se va!' : 'Next',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlideScrollShell extends StatelessWidget {
  const _SlideScrollShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(0, constraints.maxHeight - 16),
            ),
            child: Center(child: child),
          ),
        );
      },
    );
  }
}

class _WelcomeSlide extends StatelessWidget {
  const _WelcomeSlide({
    required this.previewCards,
    required this.deckStyle,
    required this.deckName,
    required this.fallbackForCard,
  });

  final List<LoteriaCard> previewCards;
  final DeckThemeStyle deckStyle;
  final String deckName;
  final String? Function(int cardId) fallbackForCard;

  @override
  Widget build(BuildContext context) {
    final themeColors = LoteriaThemeColors.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 225,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (previewCards.length >= 2)
                Transform.translate(
                  offset: const Offset(-68, 10),
                  child: Transform.rotate(
                    angle: -0.17,
                    child: SizedBox(
                      width: 120,
                      child: LoteriaCardWidget(
                        cardNumber: previewCards[1].id,
                        title: previewCards[1].name,
                        imagePath: previewCards[1].imagePath,
                        fallbackImagePath: fallbackForCard(previewCards[1].id),
                        themeStyle: deckStyle,
                      ),
                    ),
                  ),
                ),
              if (previewCards.length >= 3)
                Transform.translate(
                  offset: const Offset(68, 10),
                  child: Transform.rotate(
                    angle: 0.17,
                    child: SizedBox(
                      width: 120,
                      child: LoteriaCardWidget(
                        cardNumber: previewCards[2].id,
                        title: previewCards[2].name,
                        imagePath: previewCards[2].imagePath,
                        fallbackImagePath: fallbackForCard(previewCards[2].id),
                        themeStyle: deckStyle,
                      ),
                    ),
                  ),
                ),
              if (previewCards.isNotEmpty)
                Transform.translate(
                  offset: const Offset(0, -4),
                  child: SizedBox(
                    width: 132,
                    child: LoteriaCardWidget(
                      cardNumber: previewCards[0].id,
                      title: previewCards[0].name,
                      imagePath: previewCards[0].imagePath,
                      fallbackImagePath: fallbackForCard(previewCards[0].id),
                      themeStyle: deckStyle,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Welcome to Loteria MX',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: themeColors.ink,
              ),
        ),
        const SizedBox(height: 10),
        Text(
          'Traditional Mexican Lotería crafted for family game night. Call 54 illustrated cards aloud in Spanish, mark 4×4 Tablas, and celebrate "¡Lotería!"—completely offline with zero ads.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.45,
              ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: ShapeDecoration(
            color: themeColors.surface,
            shape: themeColors.pillShape(
              borderColor: themeColors.secondaryAccent.withValues(alpha: 0.65),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.style_outlined,
                size: 16,
                color: themeColors.secondaryAccent,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Active Deck: $deckName (54 cards)',
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: themeColors.ink,
                      ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GritonDemoSlide extends StatelessWidget {
  const _GritonDemoSlide({
    required this.dealIndex,
    required this.demoCards,
    required this.deckName,
    required this.deckStyle,
    required this.totalCards,
    required this.fallbackForCard,
    required this.onDeal,
  });

  final int dealIndex;
  final List<LoteriaCard> demoCards;
  final String deckName;
  final DeckThemeStyle deckStyle;
  final int totalCards;
  final String? Function(int cardId) fallbackForCard;
  final VoidCallback onDeal;

  @override
  Widget build(BuildContext context) {
    final themeColors = LoteriaThemeColors.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final activeCard = dealIndex > 0 && dealIndex <= demoCards.length
        ? demoCards[dealIndex - 1]
        : null;

    final promptText = switch (dealIndex) {
      0 => 'Try it: Tap or swipe left to deal!',
      1 => 'Nice! Tap or swipe again for the next card.',
      2 => 'One more deal—or tap Auto Play in Gritón!',
      _ => 'You\'ve got it! Tap again to reset the deck.',
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          key: const Key('onboarding_demo_card'),
          onTap: onDeal,
          onHorizontalDragEnd: (DragEndDetails details) {
            if ((details.primaryVelocity ?? 0).abs() > 80) {
              onDeal();
            }
          },
          child: SizedBox(
            height: 225,
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (Widget child, Animation<double> anim) {
                  return FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.94, end: 1.0).animate(anim),
                      child: child,
                    ),
                  );
                },
                child: activeCard == null
                    ? SizedBox(
                        key: const ValueKey<String>('demo_card_back'),
                        width: 146,
                        height: 219,
                        child: FittedBox(
                          fit: BoxFit.contain,
                          child: SizedBox(
                            width: 220,
                            child: GritonCardBack(
                              deckName: deckName,
                              deckStyle: deckStyle,
                              totalCards: totalCards,
                              onTap: onDeal,
                            ),
                          ),
                        ),
                      )
                    : SizedBox(
                        key: ValueKey<int>(activeCard.id),
                        width: 146,
                        child: LoteriaCardWidget(
                          cardNumber: activeCard.id,
                          title: activeCard.name,
                          imagePath: activeCard.imagePath,
                          fallbackImagePath: fallbackForCard(activeCard.id),
                          themeStyle: deckStyle,
                          onTap: onDeal,
                        ),
                      ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          key: const Key('onboarding_demo_card_hint'),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: ShapeDecoration(
            color: dealIndex > 0
                ? themeColors.accent.withValues(alpha: 0.14)
                : themeColors.surface,
            shape: themeColors.pillShape(
              borderColor: dealIndex > 0
                  ? themeColors.accent.withValues(alpha: 0.55)
                  : themeColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                dealIndex > 0
                    ? Icons.check_circle_outline_rounded
                    : Icons.touch_app_outlined,
                size: 16,
                color: themeColors.accent,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  promptText,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: themeColors.ink,
                      ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Meet El Gritón (Caller)',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: themeColors.ink,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          'Tap or swipe to draw cards one by one, or press Auto Play for hands-free calling. Switch between traditional Spanish dichos, fast Card Names, or Full Screen mode anytime.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.45,
              ),
        ),
      ],
    );
  }
}

class _TablaDemoSlide extends StatelessWidget {
  const _TablaDemoSlide({
    required this.cards,
    required this.deckStyle,
    required this.hasWon,
    required this.fallbackForCard,
    required this.onToggleWinCell,
  });

  final List<LoteriaCard> cards;
  final DeckThemeStyle deckStyle;
  final bool hasWon;
  final String? Function(int cardId) fallbackForCard;
  final VoidCallback onToggleWinCell;

  static const Set<int> _preMarkedIndices = <int>{4, 5, 6};
  static const int _targetIndex = 7;

  @override
  Widget build(BuildContext context) {
    final themeColors = LoteriaThemeColors.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final winGold = themeColors.secondaryAccent;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 236),
          child: Container(
            key: const Key('onboarding_demo_tabla'),
            padding: const EdgeInsets.all(8),
            decoration: ShapeDecoration(
              color: themeColors.surface,
              shape: themeColors.cardShape(
                borderColor: hasWon ? winGold : themeColors.border,
                borderWidth: hasWon ? 2.0 : themeColors.borderWidth,
              ),
            ),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: math.min(16, cards.length),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 5,
                mainAxisSpacing: 5,
                childAspectRatio: 2 / 3,
              ),
              itemBuilder: (BuildContext context, int index) {
                final card = cards[index];
                final isPreMarked = _preMarkedIndices.contains(index);
                final isTarget = index == _targetIndex;
                final isMarked = isPreMarked || (isTarget && hasWon);
                final isWinningCell =
                    hasWon && (isPreMarked || isTarget);

                Widget cell = LoteriaCardWidget(
                  cardNumber: card.id,
                  title: card.name,
                  imagePath: card.imagePath,
                  fallbackImagePath: fallbackForCard(card.id),
                  themeStyle: deckStyle,
                  isMarked: isMarked,
                  onTap: isTarget ? onToggleWinCell : null,
                );

                if (isWinningCell) {
                  cell = DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: [
                        BoxShadow(
                          color: winGold.withValues(alpha: 0.72),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: cell,
                  );
                } else if (isTarget && !hasWon) {
                  cell = Stack(
                    fit: StackFit.expand,
                    children: [
                      cell,
                      IgnorePointer(
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: winGold,
                              width: 2.2,
                            ),
                            color: winGold.withValues(alpha: 0.16),
                          ),
                          alignment: Alignment.center,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: winGold,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.touch_app_rounded,
                              size: 14,
                              color: themeColors.onSecondaryAccent,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }

                return isTarget
                    ? KeyedSubtree(
                        key: const Key('onboarding_demo_win_cell'),
                        child: cell,
                      )
                    : cell;
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          key: const Key('onboarding_demo_tabla_status'),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: ShapeDecoration(
            color: hasWon
                ? winGold.withValues(alpha: 0.18)
                : themeColors.surface,
            shape: themeColors.pillShape(
              borderColor: hasWon ? winGold : themeColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                hasWon ? Icons.emoji_events_rounded : Icons.touch_app_outlined,
                size: 16,
                color: hasWon ? winGold : themeColors.accent,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  hasWon
                      ? '¡Lotería! Winning Línea verified ✓'
                      : 'Try it: Tap the glowing card to complete a line!',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: themeColors.ink,
                      ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Mark Your Tabla & Win',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: themeColors.ink,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          'Tap called cards on the Tabla tab to drop tokens. Complete an active Win Pattern (Line, Four Corners, Pozo, X, or Full Board) and press "¡Lotería!" to verify your win.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.45,
              ),
        ),
      ],
    );
  }
}

class _PlayTogetherSlide extends StatelessWidget {
  const _PlayTogetherSlide();

  @override
  Widget build(BuildContext context) {
    final themeColors = LoteriaThemeColors.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final icons = themeColors.icons;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Play Together Anywhere',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: themeColors.ink,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          'Whether everyone is around the kitchen table or gathered in the living room, Loteria MX fits your crowd.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
        ),
        const SizedBox(height: 18),
        _TourFeatureCard(
          icon: icons.bigScreen,
          accentColor: themeColors.festiveSlot(2, fallback: themeColors.accent),
          title: 'Big Screen & Party Play',
          description:
              'Tap the cast button on Gritón to share the live caller on any Smart TV or laptop over Wi-Fi—and let guests scan a QR code to play on synced phone Tablas.',
        ),
        const SizedBox(height: 10),
        _TourFeatureCard(
          icon: icons.print,
          accentColor:
              themeColors.festiveSlot(0, fallback: themeColors.secondaryAccent),
          title: 'Printable US Letter Tablas',
          description:
              'Tap Print on the Tabla tab to export unique 1-up or 2-up PDF boards styled with your deck so everyone can play with real frijolitos.',
        ),
        const SizedBox(height: 10),
        _TourFeatureCard(
          icon: icons.rapidFire,
          accentColor: themeColors.festiveSlot(3, fallback: themeColors.accent),
          title: '¡Ponte las pilas! Mode',
          description:
              'Turn on rapid-fire calling in Settings for back-to-back card names with no countdown timer and hidden history.',
        ),
      ],
    );
  }
}

class _PersonalizeSlide extends StatelessWidget {
  const _PersonalizeSlide();

  @override
  Widget build(BuildContext context) {
    final themeColors = LoteriaThemeColors.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final icons = themeColors.icons;

    const themeSwatches = <(String, Color)>[
      ('Papel & Tinta', Color(0xFFB8292F)),
      ('Espresso & Ink', Color(0xFF4E382C)),
      ('Talavera', Color(0xFF1D4E89)),
      ('Jade Oaxaca', Color(0xFF39B58C)),
      ('Noche de Fiesta', Color(0xFFF4A929)),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: ShapeDecoration(
            color: themeColors.surface,
            shape: themeColors.cardShape(
              borderColor: themeColors.secondaryAccent.withValues(alpha: 0.72),
            ),
          ),
          child: Row(
            children: [
              for (final swatch in themeSwatches)
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: swatch.$2,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: themeColors.ink.withValues(alpha: 0.25),
                            width: 1.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        swatch.$1.split(' ').first,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Make Every Round Yours',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: themeColors.ink,
              ),
        ),
        const SizedBox(height: 10),
        Text(
          'Explore 7 illustrated 54-card decks (starting free with Clásica) and 5 craft Mexican heritage Appearance themes under Settings.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.45,
              ),
        ),
        const SizedBox(height: 16),
        _TourFeatureCard(
          icon: icons.decks,
          accentColor: themeColors.accent,
          title: 'Replay Anytime in Settings',
          description:
              'Need a refresher on Win Patterns or Lotería vocabulary? Open Settings → How to Play & Tour whenever you like.',
        ),
      ],
    );
  }
}

class _TourFeatureCard extends StatelessWidget {
  const _TourFeatureCard({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final themeColors = LoteriaThemeColors.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: ShapeDecoration(
                color: accentColor.withValues(alpha: 0.14),
                shape: themeColors.cardShape(
                  borderColor: accentColor.withValues(alpha: 0.35),
                  borderWidth: 1.0,
                ),
              ),
              child: Icon(icon, size: 20, color: accentColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: themeColors.ink,
                        ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    description,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: 1.4,
                        ),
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
