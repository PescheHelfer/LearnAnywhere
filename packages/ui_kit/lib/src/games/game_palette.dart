import 'package:flutter/material.dart';

/// The colours the game pictures are drawn in, chosen per theme.
///
/// Every theme builder sets it, like `LearnAnywhereFormatColours`: the team
/// colours have no [ColorScheme] role that stays apart from the chrome on all
/// four themes. They are graphics, never text. Apart from [neutral], each
/// stands at least 3:1 against the session's background, `surface`, which the
/// strip paints nothing over; the flag on the rope by its fill or else by its
/// [markerEdge]. [ColorScheme.outline] is never one of them: it fails on both
/// custom themes.
///
/// **The red is darker than the green in every theme**, because light reads
/// as the more positive colour (the learner's choice, judged on screen in all
/// four themes). In the dark themes that came by itself; the light themes took a lighter,
/// muted green and a deeper red, where the red used to be the lighter one.
/// The two differ in lightness by at least 1.5:1, also to a deuteranope, so a
/// red-green colour vision deficiency does not merge them. Simulations follow
/// the Machado et al. 2009 matrices; the floors live in `game_palette_test`.
@immutable
final class LearnAnywhereGamePalette
    extends ThemeExtension<LearnAnywhereGamePalette> {
  /// Creates a game palette.
  const LearnAnywhereGamePalette({
    required this.learner,
    required this.correct,
    required this.opponent,
    required this.rope,
    required this.marker,
    required this.markerEdge,
    required this.neutral,
  });

  /// The learner's team: its figures, its flag, its half of the field and a
  /// correct round mark. In Territory, a mastered question, and a correct one
  /// on a board that shows no mastery.
  final Color learner;

  /// A correct question not mastered yet, in Territory in Drill mode and
  /// Level learning: a blue, at least 3:1 against the background (also
  /// simulated) and apart from [learner], [neutral] and [opponent] by hue
  /// (an OKLab difference of 0.2 or more), since no colour can also keep
  /// 1.5:1 in lightness from the red. Lines in the text colour stand 3:1 on it.
  final Color correct;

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
  /// themes and 0.35 in Dark. Dark Blue takes a true gray of the same
  /// lightness instead: its mix was bluish and sat next to [correct]. Pale
  /// against the light backgrounds, so whatever is filled with it needs an
  /// outline in the text colour.
  final Color neutral;

  /// Light.
  static const LearnAnywhereGamePalette light = LearnAnywhereGamePalette(
    learner: Color(0xFF679F56),
    correct: Color(0xFF295BFF),
    opponent: Color(0xFFB84014),
    rope: Color(0xFF8D6E63),
    marker: Color(0xFFF2B300),
    markerEdge: Color(0xFF5D4300),
    neutral: Color(0xFFB1B8B7),
  );

  /// Dark.
  static const LearnAnywhereGamePalette dark = LearnAnywhereGamePalette(
    learner: Color(0xFF6CCB70),
    correct: Color(0xFF426BFF),
    opponent: Color(0xFFD9481F),
    rope: Color(0xFFC5AE9F),
    marker: Color(0xFFFFD54F),
    markerEdge: Color(0xFF3B2F00),
    neutral: Color(0xFF565D5C),
  );

  /// Dark Blue. Its primary is yellow, so the flag is white here.
  static const LearnAnywhereGamePalette darkBlue = LearnAnywhereGamePalette(
    learner: Color(0xFF4ADE80),
    correct: Color(0xFF8082FF),
    opponent: Color(0xFFE0512B),
    rope: Color(0xFFD7C49E),
    marker: Color(0xFFFFFFFF),
    markerEdge: Color(0xFF001A3D),
    neutral: Color(0xFF6F6F6F),
  );

  /// Light Blue.
  static const LearnAnywhereGamePalette lightBlue = LearnAnywhereGamePalette(
    learner: Color(0xFF699C54),
    correct: Color(0xFF385CFA),
    opponent: Color(0xFFC14315),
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
    Color? correct,
    Color? opponent,
    Color? rope,
    Color? marker,
    Color? markerEdge,
    Color? neutral,
  }) {
    return LearnAnywhereGamePalette(
      learner: learner ?? this.learner,
      correct: correct ?? this.correct,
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
      correct: Color.lerp(correct, other.correct, t) ?? correct,
      opponent: Color.lerp(opponent, other.opponent, t) ?? opponent,
      rope: Color.lerp(rope, other.rope, t) ?? rope,
      marker: Color.lerp(marker, other.marker, t) ?? marker,
      markerEdge: Color.lerp(markerEdge, other.markerEdge, t) ?? markerEdge,
      neutral: Color.lerp(neutral, other.neutral, t) ?? neutral,
    );
  }
}
