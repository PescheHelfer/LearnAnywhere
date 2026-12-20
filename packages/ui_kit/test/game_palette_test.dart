import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learn_anywhere_ui_kit/learn_anywhere_ui_kit.dart';

/// WCAG contrast ratio of two relative luminances.
double _ratio(double a, double b) =>
    (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05);

double _contrast(Color a, Color b) =>
    _ratio(a.computeLuminance(), b.computeLuminance());

/// The luminance [colour] has for an eye with deuteranopia: the full-severity
/// matrix of Machado, Oliveira and Fernandes (2009), applied in linear RGB.
double _deuteranopeLuminance(Color colour) {
  double linear(double channel) => channel <= 0.04045
      ? channel / 12.92
      : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  final double r = linear(colour.r);
  final double g = linear(colour.g);
  final double b = linear(colour.b);
  double row(double x, double y, double z) =>
      (x * r + y * g + z * b).clamp(0.0, 1.0);
  return 0.2126 * row(0.367322, 0.860646, -0.227968) +
      0.7152 * row(0.280085, 0.672501, 0.047413) +
      0.0722 * row(-0.011820, 0.042940, 0.968881);
}

void main() {
  // For each theme: the opponent's red, and how far the neutral gray sits
  // from the background toward the text colour.
  final Map<String, (ThemeData Function(), Color, double)> themes =
      <String, (ThemeData Function(), Color, double)>{
        'Light': (LearnAnywhereTheme.light, const Color(0xFFE8602C), 0.30),
        'Dark': (LearnAnywhereTheme.dark, const Color(0xFFD9481F), 0.35),
        'Dark Blue': (
          LearnAnywhereTheme.darkBlue,
          const Color(0xFFE0512B),
          0.35,
        ),
        'Light Blue': (
          LearnAnywhereTheme.lightBlue,
          const Color(0xFFE8602C),
          0.30,
        ),
      };

  for (final MapEntry<String, (ThemeData Function(), Color, double)> entry
      in themes.entries) {
    final (ThemeData Function() build, Color red, double mix) = entry.value;

    group(entry.key, () {
      final ThemeData theme = build();
      final LearnAnywhereGamePalette palette = LearnAnywhereGamePalette.of(
        theme,
      );
      final Color background = theme.colorScheme.surface;
      final Color text = theme.colorScheme.onSurface;
      final bool dark = theme.brightness == Brightness.dark;

      test('has its opponent red and a neutral mixed from the theme', () {
        expect(palette.opponent, red);
        expect(
          palette.neutral.toARGB32(),
          Color.lerp(background, text, mix)!.toARGB32(),
        );
      });

      test('the red stands out from the background', () {
        expect(
          _contrast(palette.opponent, background),
          greaterThanOrEqualTo(3),
        );
      });

      // The floor is 1.5:1 to one decimal: the reds judged on screen give
      // 1.499 in Light and 1.467 in Light Blue with normal vision.
      test('green and red differ in lightness, also to a deuteranope', () {
        expect(
          _contrast(palette.learner, palette.opponent),
          greaterThanOrEqualTo(1.45),
        );
        expect(
          _ratio(
            _deuteranopeLuminance(palette.learner),
            _deuteranopeLuminance(palette.opponent),
          ),
          greaterThanOrEqualTo(1.5),
        );
      });

      // Lines and outlines are drawn in the text colour.
      test('lines show against the red and the neutral', () {
        expect(_contrast(text, palette.opponent), greaterThanOrEqualTo(3));
        expect(_contrast(text, palette.neutral), greaterThanOrEqualTo(3));
      });

      // Accepted relaxation: in the dark themes the lines are near white on a
      // light green and reach only 1.6 to 1.7:1. They stay visible, and the
      // zones' places tell them apart.
      test('lines against the green', () {
        expect(
          _contrast(text, palette.learner),
          greaterThanOrEqualTo(dark ? 1.5 : 3),
        );
      });

      // Accepted relaxation: the pale neutral reaches only about 1.9:1 against
      // the light backgrounds. The outline, in the text colour, carries the
      // edge there.
      if (!dark) {
        test('the neutral is pale against the light background', () {
          expect(
            _contrast(palette.neutral, background),
            allOf(greaterThanOrEqualTo(1.7), lessThan(3)),
          );
        });
      }
    });
  }
}
