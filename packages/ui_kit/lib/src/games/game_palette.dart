import 'package:flutter/material.dart';

/// The colours the game pictures are drawn in, chosen per theme.
///
/// Every theme builder sets it, like `LearnAnywhereFormatColours`: the team
/// colours have no [ColorScheme] role that stays apart from the chrome on all
/// four themes. They are graphics, never text, and each stands at least 3:1
/// against the session's background, `surface`, which the strip paints
/// nothing over; the flag on the rope by its fill or else by its
/// [markerEdge].
/// [ColorScheme.outline] is never one of them: it fails on both custom themes.
@immutable
final class LearnAnywhereGamePalette
    extends ThemeExtension<LearnAnywhereGamePalette> {
  /// Creates a game palette.
  const LearnAnywhereGamePalette({
    required this.learner,
    required this.opponent,
    required this.rope,
    required this.marker,
    required this.markerEdge,
  });

  /// The learner's team: its figures, its flag, its half of the field and a
  /// correct round mark.
  final Color learner;

  /// The opponent's team, and a wrong round mark.
  final Color opponent;

  /// The rope.
  final Color rope;

  /// The flag on the rope that shows where it stands.
  final Color marker;

  /// The edge drawn around [marker], so the flag holds on every surface even
  /// where its fill alone would not (Light's yellow reaches only 1.78:1).
  final Color markerEdge;

  /// Light.
  static const LearnAnywhereGamePalette light = LearnAnywhereGamePalette(
    learner: Color(0xFF2E7D32),
    opponent: Color(0xFFC2410C),
    rope: Color(0xFF8D6E63),
    marker: Color(0xFFF2B300),
    markerEdge: Color(0xFF5D4300),
  );

  /// Dark.
  static const LearnAnywhereGamePalette dark = LearnAnywhereGamePalette(
    learner: Color(0xFF6CCB70),
    opponent: Color(0xFFFF8A65),
    rope: Color(0xFFC5AE9F),
    marker: Color(0xFFFFD54F),
    markerEdge: Color(0xFF3B2F00),
  );

  /// Dark Blue. Its primary is yellow, so the flag is white here.
  static const LearnAnywhereGamePalette darkBlue = LearnAnywhereGamePalette(
    learner: Color(0xFF4ADE80),
    opponent: Color(0xFFFF9E80),
    rope: Color(0xFFD7C49E),
    marker: Color(0xFFFFFFFF),
    markerEdge: Color(0xFF001A3D),
  );

  /// Light Blue.
  static const LearnAnywhereGamePalette lightBlue = LearnAnywhereGamePalette(
    learner: Color(0xFF15803D),
    opponent: Color(0xFFC2410C),
    rope: Color(0xFF8D6E63),
    marker: Color(0xFFF2B300),
    markerEdge: Color(0xFF5D4300),
  );

  /// Resolves the palette for [theme]: the extension when the theme carries
  /// one, otherwise [light] or [dark] by brightness (a test's bare theme).
  static LearnAnywhereGamePalette of(ThemeData theme) {
    return theme.extension<LearnAnywhereGamePalette>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  LearnAnywhereGamePalette copyWith({
    Color? learner,
    Color? opponent,
    Color? rope,
    Color? marker,
    Color? markerEdge,
  }) {
    return LearnAnywhereGamePalette(
      learner: learner ?? this.learner,
      opponent: opponent ?? this.opponent,
      rope: rope ?? this.rope,
      marker: marker ?? this.marker,
      markerEdge: markerEdge ?? this.markerEdge,
    );
  }

  @override
  LearnAnywhereGamePalette lerp(
    ThemeExtension<LearnAnywhereGamePalette>? other,
    double t,
  ) {
    if (other is! LearnAnywhereGamePalette) {
      return this;
    }
    return LearnAnywhereGamePalette(
      learner: Color.lerp(learner, other.learner, t) ?? learner,
      opponent: Color.lerp(opponent, other.opponent, t) ?? opponent,
      rope: Color.lerp(rope, other.rope, t) ?? rope,
      marker: Color.lerp(marker, other.marker, t) ?? marker,
      markerEdge: Color.lerp(markerEdge, other.markerEdge, t) ?? markerEdge,
    );
  }
}
