import 'package:flutter/foundation.dart';

/// Audio playback mode for calling cards.
enum AudioMode {
  /// Announces only the short card name (e.g., "El Gallo").
  nameOnly('Card Name'),

  /// Recites the traditional rhyming verse ("dicho").
  dicho('Dicho'),

  /// Visual-only calling with no spoken audio.
  mute('Mute');

  const AudioMode(this.label);

  final String label;
}

/// Supported Mexican Lotería winning patterns on a 4×4 tabla.
enum WinPattern {
  /// Any complete 4-card horizontal row.
  horizontal('Row'),

  /// Any complete 4-card vertical column.
  vertical('Column'),

  /// Either the main diagonal or the anti-diagonal.
  diagonal('Diagonal'),

  /// Any horizontal row, vertical column, or diagonal ("Línea").
  anyLine('Any Line'),

  /// All four outer corners of the 4×4 tabla ("Cuatro Esquinas").
  fourCorners('Four Corners'),

  /// The center 2×2 block: (1,1), (1,2), (2,1), (2,2) ("Pozo" / "Centro").
  centerSquare('Center 2×2'),

  /// Any 2×2 block anywhere on the 4×4 tabla ("Cuadrito").
  anySquare2x2('Any 2×2'),

  /// Both diagonals forming an X ("Cruz / X").
  xPattern('X Pattern'),

  /// All 16 cells of the tabla ("Tabla Llena").
  fullBoard('Full Board');

  const WinPattern(this.label);

  final String label;
}

/// User-configurable game and caller settings.
@immutable
class GameSettings {
  const GameSettings({
    this.activeDeckId = 'classic',
    this.audioMode = AudioMode.dicho,
    this.drawInterval = const Duration(seconds: 4),
    this.enabledWinPatterns = const <WinPattern>{WinPattern.anyLine},
    this.autoDraw = false,
    this.strictValidation = true,
    this.rapidFire = false,
    this.matchSystemAppearance = false,
    this.appearanceThemeId = 'papel_y_tinta',
    this.lightAppearanceThemeId = 'papel_y_tinta',
    this.darkAppearanceThemeId = 'espresso_ink',
  });

  /// Identifier of the active theme deck (e.g., `classic`, `dia_de_muertos`).
  final String activeDeckId;

  /// Selected spoken audio track mode (card name, dicho, or muted).
  final AudioMode audioMode;

  /// Delay between cards when auto-draw ("Gritón" timer) is active.
  final Duration drawInterval;

  /// Active win patterns evaluated when validating a tabla.
  final Set<WinPattern> enabledWinPatterns;

  /// Whether cards advance automatically on a timer.
  final bool autoDraw;

  /// When true, only cards actually drawn by the caller count toward a win.
  final bool strictValidation;

  /// Hard/Rapid Fire mode: forces Card Name audio only, calls cards back-to-back
  /// with no countdown timer, and hides Recently Called history everywhere.
  final bool rapidFire;

  /// When true, automatically follows the OS light/dark brightness by pairing
  /// [lightAppearanceThemeId] and [darkAppearanceThemeId].
  final bool matchSystemAppearance;

  /// Explicit active app Appearance theme ID when [matchSystemAppearance] is
  /// false.
  final String appearanceThemeId;

  /// Preferred light Appearance theme ID when [matchSystemAppearance] is true.
  final String lightAppearanceThemeId;

  /// Preferred dark Appearance theme ID when [matchSystemAppearance] is true.
  final String darkAppearanceThemeId;

  factory GameSettings.fromJson(Map<String, dynamic> json) {
    final rawPatterns = json['enabledWinPatterns'];
    final Set<WinPattern> patterns;
    if (rawPatterns is List<dynamic>) {
      patterns = rawPatterns
          .map((dynamic name) => WinPattern.values.byName(name as String))
          .toSet();
    } else {
      patterns = const <WinPattern>{WinPattern.anyLine};
    }

    return GameSettings(
      activeDeckId: json['activeDeckId'] as String? ?? 'classic',
      audioMode: json['audioMode'] is String
          ? AudioMode.values.byName(json['audioMode'] as String)
          : AudioMode.dicho,
      drawInterval: Duration(
        milliseconds: json['drawIntervalMs'] as int? ?? 4000,
      ),
      enabledWinPatterns: Set<WinPattern>.unmodifiable(patterns),
      autoDraw: json['autoDraw'] as bool? ?? false,
      strictValidation: json['strictValidation'] as bool? ?? true,
      rapidFire: json['rapidFire'] as bool? ?? false,
      matchSystemAppearance: json['matchSystemAppearance'] as bool? ?? false,
      appearanceThemeId:
          json['appearanceThemeId'] as String? ?? 'papel_y_tinta',
      lightAppearanceThemeId:
          json['lightAppearanceThemeId'] as String? ?? 'papel_y_tinta',
      darkAppearanceThemeId:
          json['darkAppearanceThemeId'] as String? ?? 'espresso_ink',
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'activeDeckId': activeDeckId,
      'audioMode': audioMode.name,
      'drawIntervalMs': drawInterval.inMilliseconds,
      'enabledWinPatterns': enabledWinPatterns.map((p) => p.name).toList(),
      'autoDraw': autoDraw,
      'strictValidation': strictValidation,
      'rapidFire': rapidFire,
      'matchSystemAppearance': matchSystemAppearance,
      'appearanceThemeId': appearanceThemeId,
      'lightAppearanceThemeId': lightAppearanceThemeId,
      'darkAppearanceThemeId': darkAppearanceThemeId,
    };
  }

  GameSettings copyWith({
    String? activeDeckId,
    AudioMode? audioMode,
    Duration? drawInterval,
    Set<WinPattern>? enabledWinPatterns,
    bool? autoDraw,
    bool? strictValidation,
    bool? rapidFire,
    bool? matchSystemAppearance,
    String? appearanceThemeId,
    String? lightAppearanceThemeId,
    String? darkAppearanceThemeId,
  }) {
    return GameSettings(
      activeDeckId: activeDeckId ?? this.activeDeckId,
      audioMode: audioMode ?? this.audioMode,
      drawInterval: drawInterval ?? this.drawInterval,
      enabledWinPatterns: enabledWinPatterns != null
          ? Set<WinPattern>.unmodifiable(enabledWinPatterns)
          : this.enabledWinPatterns,
      autoDraw: autoDraw ?? this.autoDraw,
      strictValidation: strictValidation ?? this.strictValidation,
      rapidFire: rapidFire ?? this.rapidFire,
      matchSystemAppearance:
          matchSystemAppearance ?? this.matchSystemAppearance,
      appearanceThemeId: appearanceThemeId ?? this.appearanceThemeId,
      lightAppearanceThemeId:
          lightAppearanceThemeId ?? this.lightAppearanceThemeId,
      darkAppearanceThemeId:
          darkAppearanceThemeId ?? this.darkAppearanceThemeId,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is GameSettings &&
            other.activeDeckId == activeDeckId &&
            other.audioMode == audioMode &&
            other.drawInterval == drawInterval &&
            setEquals(other.enabledWinPatterns, enabledWinPatterns) &&
            other.autoDraw == autoDraw &&
            other.strictValidation == strictValidation &&
            other.rapidFire == rapidFire &&
            other.matchSystemAppearance == matchSystemAppearance &&
            other.appearanceThemeId == appearanceThemeId &&
            other.lightAppearanceThemeId == lightAppearanceThemeId &&
            other.darkAppearanceThemeId == darkAppearanceThemeId;
  }

  @override
  int get hashCode => Object.hash(
        activeDeckId,
        audioMode,
        drawInterval,
        Object.hashAllUnordered(enabledWinPatterns),
        autoDraw,
        strictValidation,
        rapidFire,
        matchSystemAppearance,
        appearanceThemeId,
        lightAppearanceThemeId,
        darkAppearanceThemeId,
      );
}
