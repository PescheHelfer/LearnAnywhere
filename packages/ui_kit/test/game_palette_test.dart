import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learn_anywhere_ui_kit/learn_anywhere_ui_kit.dart';

/// WCAG contrast ratio of two relative luminances.
double _ratio(double a, double b) =>
    (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05);

double _contrast(Color a, Color b) =>
    _ratio(a.computeLuminance(), b.computeLuminance());

/// How an eye sees a colour: the full-severity matrices of Machado, Oliveira
/// and Fernandes (2009), applied to the sRGB values as a colour filter
/// applies them. The palette was judged and its figures measured this way;
/// applied in linear RGB instead, the same colours measure lower.
enum _Vision {
  normal(null),
  deuteranopia(<double>[
    0.367322, 0.860646, -0.227968, //
    0.280085, 0.672501, 0.047413,
    -0.011820, 0.042940, 0.968881,
  ]),
  protanopia(<double>[
    0.152286, 1.052583, -0.204868, //
    0.114503, 0.786281, 0.099216,
    -0.003882, -0.048116, 1.051998,
  ]);

  const _Vision(this.matrix);

  final List<double>? matrix;

  Color see(Color colour) {
    final List<double>? m = matrix;
    if (m == null) {
      return colour;
    }
    double row(int i) =>
        (m[3 * i] * colour.r +
                m[3 * i + 1] * colour.g +
                m[3 * i + 2] * colour.b)
            .clamp(0.0, 1.0);
    return Color.from(alpha: 1, red: row(0), green: row(1), blue: row(2));
  }
}

/// Contrast of [a] and [b] as [vision] sees them.
double _seen(_Vision vision, Color a, Color b) =>
    _contrast(vision.see(a), vision.see(b));

/// The OKLab difference of [a] and [b] (0 the same, about 0.02 just
/// noticeable): hue and chroma count too, unlike contrast.
double _okDifference(Color a, Color b) {
  List<double> lab(Color c) {
    double linear(double v) => v <= 0.04045
        ? v / 12.92
        : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    final double r = linear(c.r);
    final double g = linear(c.g);
    final double b = linear(c.b);
    double cbrt(double x) => math.pow(x, 1 / 3).toDouble();
    final double l = cbrt(
      0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b,
    );
    final double m = cbrt(
      0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b,
    );
    final double s = cbrt(
      0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b,
    );
    return <double>[
      0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
      1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
      0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
    ];
  }

  final List<double> x = lab(a);
  final List<double> y = lab(b);
  return math.sqrt(
    math.pow(x[0] - y[0], 2) +
        math.pow(x[1] - y[1], 2) +
        math.pow(x[2] - y[2], 2),
  );
}

/// One theme's verdict (Territory ticket 09): green, blue, gray, red, lines.
typedef _Verdict = ({
  ThemeData Function() build,
  Color green,
  Color blue,
  Color gray,
  Color red,
  Color lines,
});

void main() {
  final Map<String, _Verdict> themes = <String, _Verdict>{
    'Light': (
      build: LearnAnywhereTheme.light,
      green: const Color(0xFF679F56),
      blue: const Color(0xFF295BFF),
      gray: const Color(0xFFB1B8B7),
      red: const Color(0xFFB84014),
      lines: const Color(0xFF161D1C),
    ),
    'Dark': (
      build: LearnAnywhereTheme.dark,
      green: const Color(0xFF6CCB70),
      blue: const Color(0xFF426BFF),
      gray: const Color(0xFF565D5C),
      red: const Color(0xFFD9481F),
      lines: const Color(0xFFDDE4E2),
    ),
    'Light Blue': (
      build: LearnAnywhereTheme.lightBlue,
      green: const Color(0xFF699C54),
      blue: const Color(0xFF385CFA),
      gray: const Color(0xFFA8B7CA),
      red: const Color(0xFFC14315),
      lines: const Color(0xFF00214D),
    ),
    'Dark Blue': (
      build: LearnAnywhereTheme.darkBlue,
      green: const Color(0xFF4ADE80),
      blue: const Color(0xFF8082FF),
      gray: const Color(0xFF6F6F6F),
      red: const Color(0xFFE0512B),
      lines: const Color(0xFFFFFFFF),
    ),
  };

  for (final MapEntry<String, _Verdict> entry in themes.entries) {
    final _Verdict verdict = entry.value;

    group(entry.key, () {
      final ThemeData theme = verdict.build();
      final LearnAnywhereGamePalette palette = LearnAnywhereGamePalette.of(
        theme,
      );
      final Color background = theme.colorScheme.surface;
      final Color text = theme.colorScheme.onSurface;
      final bool dark = theme.brightness == Brightness.dark;

      test('has the colours of the verdict, lines in the text colour', () {
        expect(palette.learner, verdict.green);
        expect(palette.correct, verdict.blue);
        expect(palette.neutral, verdict.gray);
        expect(palette.opponent, verdict.red);
        expect(text, verdict.lines);
      });

      if (entry.key == 'Dark Blue') {
        // The background/text mix was bluish and sat next to the blue.
        test('the gray is a true gray', () {
          expect(palette.neutral.r, palette.neutral.g);
          expect(palette.neutral.g, palette.neutral.b);
        });
      } else {
        test('the gray is the background mixed toward the text colour', () {
          expect(
            palette.neutral.toARGB32(),
            Color.lerp(background, text, dark ? 0.35 : 0.30)!.toARGB32(),
          );
        });
      }

      // Light reads as the more positive colour.
      test('the red is darker than the green', () {
        expect(
          palette.opponent.computeLuminance(),
          lessThan(palette.learner.computeLuminance()),
        );
      });

      test('green and red differ at least 1.5:1, also to a deuteranope', () {
        for (final _Vision vision in <_Vision>[
          _Vision.normal,
          _Vision.deuteranopia,
        ]) {
          expect(
            _seen(vision, palette.learner, palette.opponent),
            greaterThanOrEqualTo(1.5),
            reason: vision.name,
          );
        }
      });

      test('the red stands 3:1 from the background', () {
        expect(
          _contrast(palette.opponent, background),
          greaterThanOrEqualTo(3),
        );
      });

      // Right at the floor in the light themes (3.0004 and 3.0002).
      test('the green stands 3:1 from the background', () {
        expect(
          _contrast(palette.learner, background),
          greaterThanOrEqualTo(3),
        );
      });

      // Lines and outlines are drawn in the text colour.
      test('lines show 3:1 against the red, the gray and the blue', () {
        expect(_contrast(text, palette.opponent), greaterThanOrEqualTo(3));
        expect(_contrast(text, palette.neutral), greaterThanOrEqualTo(3));
        expect(_contrast(text, palette.correct), greaterThanOrEqualTo(3));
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

      if (!dark) {
        // Accepted relaxation: to a protanope the lines on the light themes'
        // deeper red fall to about 1.9:1. The red itself then stays far from
        // its neighbours: 4.3 / 4.1:1 from the gray and 8.3 / 7.7:1 from the
        // background in Light / Light Blue (the verdict's "8:1", rounded).
        test('to a protanope the red stays apart from the gray and the '
            'background', () {
          const _Vision protanopia = _Vision.protanopia;
          expect(
            _seen(protanopia, palette.opponent, palette.neutral),
            greaterThanOrEqualTo(4),
          );
          expect(
            _seen(protanopia, palette.opponent, background),
            greaterThanOrEqualTo(7.5),
          );
        });

        // Accepted relaxation: the pale gray reaches only about 1.9:1 against
        // the light backgrounds. The outline, in the text colour, carries the
        // edge there.
        test('the gray is pale against the light background', () {
          expect(
            _contrast(palette.neutral, background),
            allOf(greaterThanOrEqualTo(1.7), lessThan(3)),
          );
        });
      }

      test('the blue stands 3:1 from the background, also simulated', () {
        for (final _Vision vision in _Vision.values) {
          expect(
            _seen(vision, palette.correct, background),
            greaterThanOrEqualTo(3),
            reason: vision.name,
          );
        }
      });

      // No colour reaches 1.5:1 against the red as well, so the blue keeps
      // apart from its neighbours by hue: an OKLab difference.
      test('the blue differs by hue from the green, the gray and the red, '
          'also simulated', () {
        for (final _Vision vision in _Vision.values) {
          for (final Color neighbour in <Color>[
            palette.learner,
            palette.neutral,
            palette.opponent,
          ]) {
            expect(
              _okDifference(vision.see(palette.correct), vision.see(neighbour)),
              greaterThanOrEqualTo(0.2),
              reason: '${vision.name} against $neighbour',
            );
          }
        }
      });

      if (dark) {
        test('the blue is at least 1.5:1 lighter than the gray', () {
          expect(
            palette.correct.computeLuminance(),
            greaterThan(palette.neutral.computeLuminance()),
          );
          expect(
            _contrast(palette.correct, palette.neutral),
            greaterThanOrEqualTo(1.5),
          );
        });
      }
    });
  }
}
