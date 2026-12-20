import 'package:flutter/foundation.dart';

import 'game_settings.dart';

/// A single card in a 54-card Mexican Lotería deck.
///
/// Mirrors the card object schema in `assets/decks/<deckId>/deck.json`,
/// including dual audio track paths for card name vs. traditional dicho.
@immutable
class LoteriaCard {
  const LoteriaCard({
    required this.id,
    required this.name,
    required this.dicho,
    required this.imagePath,
    required this.audioNamePath,
    required this.audioDichoPath,
    this.isPlaceholder = false,
  }) : assert(id >= 1, 'Card id must be a positive integer.');

  /// Card number in the deck (typically 1..54).
  final int id;

  /// Display title of the card (e.g., "El Gallo").
  final String name;

  /// Traditional rhyming verse ("dicho") called by the gritón.
  final String dicho;

  /// Asset path for the card artwork (e.g., `assets/decks/classic/01.webp`).
  final String imagePath;

  /// Asset path for the short card-name audio clip.
  final String audioNamePath;

  /// Asset path for the full dicho verse audio clip.
  final String audioDichoPath;

  /// Whether this card is a generated placeholder without final artwork.
  final bool isPlaceholder;

  /// Deserializes a [LoteriaCard] from a `deck.json` card entry.
  factory LoteriaCard.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final int id,
        'name': final String name,
        'dicho': final String dicho,
        'imagePath': final String imagePath,
        'audioNamePath': final String audioNamePath,
        'audioDichoPath': final String audioDichoPath,
      }
          when id >= 1 && name.isNotEmpty =>
        LoteriaCard(
          id: id,
          name: name,
          dicho: dicho,
          imagePath: imagePath,
          audioNamePath: audioNamePath,
          audioDichoPath: audioDichoPath,
          isPlaceholder: json['isPlaceholder'] as bool? ?? false,
        ),
      _ => throw FormatException('Invalid LoteriaCard JSON: $json'),
    };
  }

  /// Serializes this card back to the `deck.json` schema.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'dicho': dicho,
      'imagePath': imagePath,
      'audioNamePath': audioNamePath,
      'audioDichoPath': audioDichoPath,
    };
  }

  /// Returns the audio asset path for the requested [AudioMode], or `null`
  /// when audio is muted.
  String? audioPathFor(AudioMode mode) {
    return switch (mode) {
      AudioMode.nameOnly => audioNamePath,
      AudioMode.dicho => audioDichoPath,
      AudioMode.mute => null,
    };
  }

  LoteriaCard copyWith({
    int? id,
    String? name,
    String? dicho,
    String? imagePath,
    String? audioNamePath,
    String? audioDichoPath,
    bool? isPlaceholder,
  }) {
    return LoteriaCard(
      id: id ?? this.id,
      name: name ?? this.name,
      dicho: dicho ?? this.dicho,
      imagePath: imagePath ?? this.imagePath,
      audioNamePath: audioNamePath ?? this.audioNamePath,
      audioDichoPath: audioDichoPath ?? this.audioDichoPath,
      isPlaceholder: isPlaceholder ?? this.isPlaceholder,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is LoteriaCard &&
            other.id == id &&
            other.name == name &&
            other.dicho == dicho &&
            other.imagePath == imagePath &&
            other.audioNamePath == audioNamePath &&
            other.audioDichoPath == audioDichoPath &&
            other.isPlaceholder == isPlaceholder;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        dicho,
        imagePath,
        audioNamePath,
        audioDichoPath,
        isPlaceholder,
      );

  @override
  String toString() => 'LoteriaCard(id: $id, name: $name)';
}
