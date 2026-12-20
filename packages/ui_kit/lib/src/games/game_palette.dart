import 'package:flutter/material.dart';

/// The colours the game pictures are drawn in, chosen per theme.
///
/// Every theme builder sets it, like `LearnAnywhereFormatColours`: the team
/// colours have no [ColorScheme] role that stays apart from the chrome on all
/// four themes. They are graphics, never text. Apart from [neutral], each
/// stands at least 3:1 against the session's background, `surface`, which the
/// strip paints nothing over; the flag on the rope by its fill or else by its
/// [markerEdge]. [learner] and [opponent] also differ in lightness, about
/// 1.5:1 or more, so a red-green colour vision deficiency does not merge them.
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
    required this.neutral,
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

  /// The gray of ground neither side holds (in Territory, the open questions): the
  /// theme's `surface` mixed toward `onSurface`, 0.30 of the way in the light
  /// themes and 0.35 in the dark ones. Pale against the light backgrounds, so
  /// whatever is filled with it needs an outline in the text colour.
  final Color neutral;

  /// Light.
  static const LearnAnywhereGamePalette light = LearnAnywhereGamePalette(
    learner: Color(0xFF2E7D32),
    opponent: Color(0xFFE8602C),
    rope: Color(0xFF8D6E63),
    marker: Color(0xFFF2B300),
    markerEdge: Color(0xFF5D4300),
    neutral: Color(0xFFB1B8B7),
  );

  /// Dark.
  static const LearnAnywhereGamePalette dark = LearnAnywhereGamePalette(
    learner: Color(0xFF6CCB70),
    opponent: Color(0xFFD9481F),
    rope: Color(0xFFC5AE9F),
    marker: Color(0xFFFFD54F),
    markerEdge: Color(0xFF3B2F00),
    neutral: Color(0xFF565D5C),
  );

  /// Dark Blue. Its primary is yellow, so the flag is white here.
  static const LearnAnywhereGamePalette darkBlue = LearnAnywhereGamePalette(
    learner: Color(0xFF4ADE80),
    opponent: Color(0xFFE0512B),
    rope: Color(0xFFD7C49E),
    marker: Color(0xFFFFFFFF),
    markerEdge: Color(0xFF001A3D),
    neutral: Color(0xFF59718E),
  );

  /// Light Blue.
  static const LearnAnywhereGamePalette lightBlue = LearnAnywhereGamePalette(
    learner: Color(0xFF15803D),
    opponent: Color(0xFFE8602C),
    rope: Color(0xFF8D6E63),
    marker: Color(0xFFF2B300),
    markerEdge: Color(0xFF5D4300),
    neutral: Color(0xFFA8B7CA),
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
    Color? neutral,
  }) {
    return LearnAnywhereGamePalette(
      learner: learner ?? this.learner,
      opponent: opponent ?? this.opponent,
      rope: rope ?? this.rope,
      marker: marker ?? this.marker,
      markerEdge: markerEdge ?? this.markerEdge,
      neutral: neutral ?? this.neutral,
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
      neutral: Color.lerp(neutral, other.neutral, t) ?? neutral,
    );
  }
}
