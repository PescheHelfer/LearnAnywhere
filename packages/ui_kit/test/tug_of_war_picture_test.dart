import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learn_anywhere_core/core.dart';
import 'package:learn_anywhere_ui_kit/learn_anywhere_ui_kit.dart';

/// Round 3, five ratings in (+1), two rounds won, one lost, none drawn.
const TugOfWarState _midGame = TugOfWarState(
  rope: 1,
  roundTrail: <bool>[true, false, true, true, false],
  round: 3,
  won: 2,
  lost: 1,
);

Widget _strip(
  TugOfWarState state, {
  required double width,
  required double viewHeight,
  ThemeData? theme,
  Locale locale = const Locale('en'),
}) {
  return MaterialApp(
    locale: locale,
    theme: theme ?? LearnAnywhereTheme.light(),
    localizationsDelegates: LearnAnywhereLocalizations.localizationsDelegates,
    supportedLocales: LearnAnywhereLocalizations.supportedLocales,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          child: TugOfWarStrip(state: state, viewHeight: viewHeight),
        ),
      ),
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget app) async {
  tester.view.physicalSize = const Size(1600, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
}

/// The picture's height, or null when the strip is compact.
double? _pictureHeight(WidgetTester tester) {
  final Finder picture = find.byType(TugOfWarPicture);
  if (picture.evaluate().isEmpty) {
    return null;
  }
  return tester.getSize(picture).height;
}

void main() {
  group('the Tug of War picture is sized by the session view', () {
    testWidgets('takes its full 40 px from an 800 px view', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _strip(_midGame, width: 800, viewHeight: 800));
      expect(_pictureHeight(tester), 40);
      // Taller views do not make it bigger.
      await _pump(tester, _strip(_midGame, width: 800, viewHeight: 1200));
      expect(_pictureHeight(tester), 40);
    });

    testWidgets('shrinks gradually below that, at 5 % of the view', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _strip(_midGame, width: 800, viewHeight: 700));
      expect(_pictureHeight(tester), closeTo(35, 0.001));
      await _pump(tester, _strip(_midGame, width: 800, viewHeight: 613));
      expect(_pictureHeight(tester), closeTo(30.65, 0.001));
      await _pump(tester, _strip(_midGame, width: 800, viewHeight: 480));
      expect(_pictureHeight(tester), closeTo(24, 0.001));
    });

    testWidgets('turns compact under a 480 px view', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _strip(_midGame, width: 800, viewHeight: 479));
      expect(_pictureHeight(tester), isNull);
      expect(find.byType(TugOfWarRoundMarks), findsNothing);
      expect(
        find.text('Round 3 · 5/10 · Won 2 · Lost 1 · Drawn 0'),
        findsOneWidget,
      );
    });

    testWidgets('turns compact under 400 px wide', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _strip(_midGame, width: 400, viewHeight: 800));
      expect(_pictureHeight(tester), 40);
      await _pump(tester, _strip(_midGame, width: 399, viewHeight: 800));
      expect(_pictureHeight(tester), isNull);
      expect(find.text('R3 · 5/10'), findsOneWidget);
    });

    testWidgets('keeps the picture height at 200 % zoom while the text grows', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _strip(_midGame, width: 1000, viewHeight: 800));
      final double text100 = tester.getSize(find.byType(TugOfWarReadout)).height;
      await _pump(
        tester,
        _strip(
          _midGame,
          width: 1000,
          viewHeight: 800,
          theme: LearnAnywhereTheme.light(zoomPercent: 200),
        ),
      );
      expect(_pictureHeight(tester), 40);
      expect(
        tester.getSize(find.byType(TugOfWarReadout)).height,
        greaterThan(text100 * 1.8),
      );
    });

    testWidgets('the picture sits behind a repaint boundary', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _strip(_midGame, width: 800, viewHeight: 800));
      expect(
        find.ancestor(
          of: find.byType(TugOfWarPicture),
          matching: find.byType(RepaintBoundary),
        ),
        findsWidgets,
      );
      // Every app has repaint boundaries above it: the picture's own is the
      // one whose child it is.
      expect(
        tester
            .widget<RepaintBoundary>(
              find
                  .ancestor(
                    of: find.byType(TugOfWarPicture),
                    matching: find.byType(RepaintBoundary),
                  )
                  .first,
            )
            .child,
        isA<TugOfWarPicture>(),
      );
    });
  });

  group('the round marks', () {
    /// Each mark under the picture, in order: 'circle' for a correct in the
    /// learner's colour, 'square' for a wrong in the opponent's, 'ring' for
    /// an unused rating.
    List<String> marks(WidgetTester tester, LearnAnywhereGamePalette palette) {
      return <String>[
        for (final DecoratedBox box in tester.widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(TugOfWarRoundMarks),
            matching: find.byType(DecoratedBox),
          ),
        ))
          switch (box.decoration) {
            BoxDecoration(
              shape: BoxShape.circle,
              color: null,
              border: Border(),
            ) =>
              'ring',
            BoxDecoration(shape: BoxShape.circle, :final Color color)
                when color == palette.learner =>
              'circle',
            BoxDecoration(shape: BoxShape.rectangle, :final Color color)
                when color == palette.opponent =>
              'square',
            final Decoration other => 'unexpected $other',
          },
      ];
    }

    testWidgets('show the round: circles, squares, then rings', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _strip(_midGame, width: 800, viewHeight: 800));
      expect(marks(tester, LearnAnywhereGamePalette.light), <String>[
        'circle',
        'square',
        'circle',
        'circle',
        'square',
        'ring',
        'ring',
        'ring',
        'ring',
        'ring',
      ]);
      await _pump(
        tester,
        _strip(const TugOfWarState(), width: 800, viewHeight: 800),
      );
      expect(
        marks(tester, LearnAnywhereGamePalette.light),
        List<String>.filled(10, 'ring'),
      );
    });

    testWidgets('spell the counts out in a tooltip', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _strip(_midGame, width: 800, viewHeight: 800));
      expect(
        find.byTooltip(
          '5 of 10 ratings this round: 3 correct (circles), '
          '2 wrong (squares), 5 unused (rings)',
        ),
        findsOneWidget,
      );
      await _pump(
        tester,
        _strip(
          _midGame,
          width: 800,
          viewHeight: 800,
          locale: const Locale('de'),
        ),
      );
      expect(
        find.byTooltip(
          '5 von 10 Bewertungen dieser Runde: 3 richtig (Kreise), '
          '2 falsch (Quadrate), 5 offen (Ringe)',
        ),
        findsOneWidget,
      );
    });
  });

  group('in every theme', () {
    final Map<String, ThemeData Function({int zoomPercent})> themes =
        <String, ThemeData Function({int zoomPercent})>{
          'Light': LearnAnywhereTheme.light,
          'Dark': LearnAnywhereTheme.dark,
          'Dark Blue': LearnAnywhereTheme.darkBlue,
          'Light Blue': LearnAnywhereTheme.lightBlue,
        };
    final Map<String, LearnAnywhereGamePalette> palettes =
        <String, LearnAnywhereGamePalette>{
          'Light': LearnAnywhereGamePalette.light,
          'Dark': LearnAnywhereGamePalette.dark,
          'Dark Blue': LearnAnywhereGamePalette.darkBlue,
          'Light Blue': LearnAnywhereGamePalette.lightBlue,
        };

    double contrast(Color a, Color b) {
      final double la = a.computeLuminance();
      final double lb = b.computeLuminance();
      return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
    }

    for (final MapEntry<String, ThemeData Function({int zoomPercent})> entry
        in themes.entries) {
      test('${entry.key} carries its own game palette', () {
        final ThemeData theme = entry.value();
        expect(
          theme.extension<LearnAnywhereGamePalette>(),
          same(palettes[entry.key]),
        );
        expect(LearnAnywhereGamePalette.of(theme), same(palettes[entry.key]));
      });

      test('${entry.key}: every game colour stands out from the strip', () {
        final ThemeData theme = entry.value();
        final LearnAnywhereGamePalette palette = LearnAnywhereGamePalette.of(
          theme,
        );
        final Color strip = theme.colorScheme.surfaceContainer;
        for (final Color colour in <Color>[
          palette.learner,
          palette.opponent,
          palette.rope,
        ]) {
          // Graphics, never text: WCAG's 3:1 for non-text contrast.
          expect(
            contrast(colour, strip),
            greaterThanOrEqualTo(3),
            reason: '$colour',
          );
        }
        // The flag holds by its fill or by its edge: Light's yellow needs
        // the edge, the dark themes' bright fills do not.
        expect(
          math.max(
            contrast(palette.marker, strip),
            contrast(palette.markerEdge, strip),
          ),
          greaterThanOrEqualTo(3),
        );
        // Light's yellow fill reaches only 1.78:1: its dark edge stays.
        expect(LearnAnywhereGamePalette.light.markerEdge, const Color(0xFF5D4300));
        expect(palette.learner, isNot(theme.colorScheme.outline));
        expect(palette.opponent, isNot(theme.colorScheme.outline));
      });

      testWidgets('${entry.key}: the strip paints on surfaceContainer and '
          'fits 360 px', (WidgetTester tester) async {
        final ThemeData theme = entry.value();
        for (final int zoom in <int>[100, 200]) {
          for (final double width in <double>[360, 400, 800]) {
            for (final Locale locale in const <Locale>[
              Locale('en'),
              Locale('de'),
            ]) {
              await _pump(
                tester,
                _strip(
                  _late,
                  width: width,
                  viewHeight: 800,
                  theme: entry.value(zoomPercent: zoom),
                  locale: locale,
                ),
              );
              expect(tester.takeException(), isNull, reason: '$zoom % $width');
            }
          }
        }
        await _pump(
          tester,
          _strip(_late, width: 800, viewHeight: 800, theme: theme),
        );
        expect(_pictureHeight(tester), 40);
        final ColoredBox background = tester.widget<ColoredBox>(
          find
              .descendant(
                of: find.byType(GameStrip),
                matching: find.byType(ColoredBox),
              )
              .first,
        );
        expect(background.color, theme.colorScheme.surfaceContainer);
        expect(
          background.color,
          isNot(theme.colorScheme.surfaceContainerLow),
        );
      });
    }
  });

  testWidgets('a screen reader reads the round and the score', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await _pump(tester, _strip(_midGame, width: 800, viewHeight: 800));
    expect(_pictureHeight(tester), 40);
    expect(
      find.bySemanticsLabel(RegExp('Round 3 · 5/10 · Won 2 · Lost 1 · Drawn 0')),
      findsOneWidget,
    );
    semantics.dispose();
  });
}

/// A long game: big numbers, a nearly full round.
const TugOfWarState _late = TugOfWarState(
  rope: -2,
  roundTrail: <bool>[false, false, true, false, false, true, false, true, false],
  round: 1234,
  won: 512,
  lost: 498,
  drawn: 223,
);
