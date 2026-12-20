import 'package:flutter/foundation.dart';

import '../models/game_settings.dart';
import 'tabla_generator.dart';

/// A single winning pattern matched on a 4×4 [Tabla].
@immutable
class WinMatch {
  WinMatch({
    required this.pattern,
    required List<GridPosition> positions,
    required List<int> cardIds,
  })  : positions = List<GridPosition>.unmodifiable(positions),
        cardIds = List<int>.unmodifiable(cardIds);

  /// The [WinPattern] that was satisfied.
  final WinPattern pattern;

  /// Grid coordinates belonging to this winning match.
  final List<GridPosition> positions;

  /// Card IDs occupying [positions] on the tabla.
  final List<int> cardIds;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is WinMatch &&
            other.pattern == pattern &&
            listEquals(other.positions, positions) &&
            listEquals(other.cardIds, cardIds);
  }

  @override
  int get hashCode => Object.hash(
        pattern,
        Object.hashAll(positions),
        Object.hashAll(cardIds),
      );

  @override
  String toString() =>
      'WinMatch(pattern: ${pattern.name}, positions: $positions)';
}

/// Outcome of validating a player's marked cards on a [Tabla].
@immutable
class WinValidationResult {
  WinValidationResult({
    required List<WinMatch> matches,
    Set<int> invalidMarkedCardIds = const <int>{},
  })  : matches = List<WinMatch>.unmodifiable(matches),
        invalidMarkedCardIds = Set<int>.unmodifiable(invalidMarkedCardIds);

  /// All winning pattern matches satisfied by valid marks.
  final List<WinMatch> matches;

  /// Cards marked on this tabla that have NOT been drawn by the caller
  /// (populated when `calledCardIds` is passed to [WinPatternValidator.validate]).
  final Set<int> invalidMarkedCardIds;

  /// Whether at least one enabled [WinPattern] is satisfied.
  bool get isWinner => matches.isNotEmpty;

  /// Convenience getter for the first matched pattern, or `null` if none.
  WinMatch? get primaryMatch => matches.isEmpty ? null : matches.first;
}

/// Validates Mexican Lotería winning patterns on a 4×4 [Tabla].
class WinPatternValidator {
  const WinPatternValidator();

  static const List<List<GridPosition>> _rows = <List<GridPosition>>[
    [(row: 0, col: 0), (row: 0, col: 1), (row: 0, col: 2), (row: 0, col: 3)],
    [(row: 1, col: 0), (row: 1, col: 1), (row: 1, col: 2), (row: 1, col: 3)],
    [(row: 2, col: 0), (row: 2, col: 1), (row: 2, col: 2), (row: 2, col: 3)],
    [(row: 3, col: 0), (row: 3, col: 1), (row: 3, col: 2), (row: 3, col: 3)],
  ];

  static const List<List<GridPosition>> _columns = <List<GridPosition>>[
    [(row: 0, col: 0), (row: 1, col: 0), (row: 2, col: 0), (row: 3, col: 0)],
    [(row: 0, col: 1), (row: 1, col: 1), (row: 2, col: 1), (row: 3, col: 1)],
    [(row: 0, col: 2), (row: 1, col: 2), (row: 2, col: 2), (row: 3, col: 2)],
    [(row: 0, col: 3), (row: 1, col: 3), (row: 2, col: 3), (row: 3, col: 3)],
  ];

  static const List<List<GridPosition>> _diagonals = <List<GridPosition>>[
    [(row: 0, col: 0), (row: 1, col: 1), (row: 2, col: 2), (row: 3, col: 3)],
    [(row: 0, col: 3), (row: 1, col: 2), (row: 2, col: 1), (row: 3, col: 0)],
  ];

  static const List<GridPosition> _fourCorners = <GridPosition>[
    (row: 0, col: 0),
    (row: 0, col: 3),
    (row: 3, col: 0),
    (row: 3, col: 3),
  ];

  static const List<GridPosition> _centerSquare = <GridPosition>[
    (row: 1, col: 1),
    (row: 1, col: 2),
    (row: 2, col: 1),
    (row: 2, col: 2),
  ];

  static const List<GridPosition> _xPattern = <GridPosition>[
    (row: 0, col: 0),
    (row: 1, col: 1),
    (row: 2, col: 2),
    (row: 3, col: 3),
    (row: 0, col: 3),
    (row: 1, col: 2),
    (row: 2, col: 1),
    (row: 3, col: 0),
  ];

  static final List<List<GridPosition>> _squares2x2 = List.unmodifiable(
    <List<GridPosition>>[
      for (var r = 0; r < Tabla.gridSize - 1; r++)
        for (var c = 0; c < Tabla.gridSize - 1; c++)
          <GridPosition>[
            (row: r, col: c),
            (row: r, col: c + 1),
            (row: r + 1, col: c),
            (row: r + 1, col: c + 1),
          ],
    ],
  );

  static final List<GridPosition> _fullBoard = List.unmodifiable(
    <GridPosition>[
      for (var r = 0; r < Tabla.gridSize; r++)
        for (var c = 0; c < Tabla.gridSize; c++) (row: r, col: c),
    ],
  );

  /// Evaluates [markedCardIds] on [tabla] against all enabled [patterns].
  ///
  /// When [calledCardIds] is provided (strict "¡Buenas!" validation), only
  /// marked cards that have actually been called by the gritón count toward
  /// winning, and any premature/uncalled marks on the tabla are reported in
  /// [WinValidationResult.invalidMarkedCardIds].
  WinValidationResult validate({
    required Tabla tabla,
    required Set<int> markedCardIds,
    Set<WinPattern> patterns = const <WinPattern>{WinPattern.anyLine},
    Set<int>? calledCardIds,
  }) {
    final tablaCardIds = tabla.cardIds;
    final markedOnTabla = markedCardIds.intersection(tablaCardIds);

    final Set<int> effectiveMarks;
    final Set<int> invalidMarks;
    if (calledCardIds != null) {
      effectiveMarks = markedOnTabla.intersection(calledCardIds);
      invalidMarks = markedOnTabla.difference(calledCardIds);
    } else {
      effectiveMarks = markedOnTabla;
      invalidMarks = const <int>{};
    }

    final matches = <WinMatch>[];

    for (final pattern in patterns) {
      final candidateSets = _candidateGroupsFor(pattern);
      for (final positions in candidateSets) {
        if (_isGroupComplete(tabla, positions, effectiveMarks)) {
          matches.add(
            WinMatch(
              pattern: pattern,
              positions: positions,
              cardIds: positions
                  .map((pos) => tabla.cardAt(pos.row, pos.col).id)
                  .toList(growable: false),
            ),
          );
        }
      }
    }

    return WinValidationResult(
      matches: matches,
      invalidMarkedCardIds: invalidMarks,
    );
  }

  /// Convenience boolean check returning `true` if any enabled [patterns] win.
  bool isWinningTabla({
    required Tabla tabla,
    required Set<int> markedCardIds,
    Set<WinPattern> patterns = const <WinPattern>{WinPattern.anyLine},
    Set<int>? calledCardIds,
  }) {
    return validate(
      tabla: tabla,
      markedCardIds: markedCardIds,
      patterns: patterns,
      calledCardIds: calledCardIds,
    ).isWinner;
  }

  List<List<GridPosition>> _candidateGroupsFor(WinPattern pattern) {
    return switch (pattern) {
      WinPattern.horizontal => _rows,
      WinPattern.vertical => _columns,
      WinPattern.diagonal => _diagonals,
      WinPattern.anyLine => <List<GridPosition>>[
          ..._rows,
          ..._columns,
          ..._diagonals,
        ],
      WinPattern.fourCorners => const <List<GridPosition>>[_fourCorners],
      WinPattern.centerSquare => const <List<GridPosition>>[_centerSquare],
      WinPattern.anySquare2x2 => _squares2x2,
      WinPattern.xPattern => const <List<GridPosition>>[_xPattern],
      WinPattern.fullBoard => <List<GridPosition>>[_fullBoard],
    };
  }

  bool _isGroupComplete(
    Tabla tabla,
    List<GridPosition> positions,
    Set<int> effectiveMarks,
  ) {
    for (final pos in positions) {
      final cardId = tabla.cardAt(pos.row, pos.col).id;
      if (!effectiveMarks.contains(cardId)) {
        return false;
      }
    }
    return true;
  }
}
