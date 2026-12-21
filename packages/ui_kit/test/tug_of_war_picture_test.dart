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
  // Medium unless a test says otherwise, as its numbers are the round ones;
  // null leaves the strip at its own default.
  GameStripSizing? sizing = GameStripSizing.medium,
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
          child: sizing == null
              ? TugOfWarStrip(state: state, viewHeight: viewHeight)
              : TugOfWarStrip(
                  state: state,
                  viewHeight: viewHeight,
                  sizing: sizing,
                ),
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
  group('each picture size is one fixed height, stepping down when short', () {
    testWidgets('Small is the default: 28 px', (WidgetTester tester) async {
      await _pump(
        tester,
        _strip(_midGame, width: 800, viewHeight: 1200, sizing: null),
      );
      expect(_pictureHeight(tester), 28);
      expect(GamePictureSize.small.sizing, same(GameStripSizing.small));
    });

    testWidgets('Small, Medium and Large are 28, 40 and 56 px, however tall '
        'the view', (WidgetTester tester) async {
      for (final (GamePictureSize size, double height)
          in <(GamePictureSize, double)>[
            (GamePictureSize.small, 28),
            (GamePictureSize.medium, 40),
            (GamePictureSize.large, 56),
          ]) {
        for (final double view in <double>[size.sizing.minViewHeight, 1200]) {
          await _pump(
            tester,
            _strip(
              _midGame,
              width: 800,
              viewHeight: view,
              sizing: size.sizing,
            ),
          );
          expect(_pictureHeight(tester), height, reason: '$size in $view');
        }
      }
    });

    testWidgets('a view too short steps down a size, and below Small is '
        'compact', (WidgetTester tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        Builder(
          builder: (BuildContext built) {
            context = built;
            return const SizedBox();
          },
        ),
      );
      // A strip wide enough for any size, so only the view height decides.
      double? height(GameStripSizing sizing, double view) =>
          sizing.pictureHeightIn(
            context,
            width: 800,
            viewHeight: view,
            minPictureWidth: (double _) => 0,
          );
      double? large(double view) => height(GameStripSizing.large, view);
      expect(large(840), 56);
      expect(large(839), 40);
      expect(large(680), 40);
      expect(large(679), 28);
      expect(large(560), 28);
      expect(large(559), isNull);
      expect(height(GameStripSizing.medium, 679), 28);
      expect(height(GameStripSizing.small, 560), 28);
      expect(height(GameStripSizing.small, 559), isNull);
    });

    testWidgets('below Small the compact line shows the gauge and the '
        'readout', (WidgetTester tester) async {
      await _pump(
        tester,
        _strip(
          _midGame,
          width: 800,
          viewHeight: 559,
          sizing: GameStripSizing.large,
        ),
      );
      expect(_pictureHeight(tester), isNull);
      expect(find.byType(TugOfWarRoundMarks), findsNothing);
      expect(find.byKey(const Key('tugOfWarGauge')), findsOneWidget);
      expect(
        find.text('Round 3 · 5/10 · Won 2 · Lost 1 · Drawn 0'),
        findsOneWidget,
      );
      // The gauge comes first, on the readout's line.
      final Rect gauge = tester.getRect(find.byKey(const Key('tugOfWarGauge')));
      final Rect text = tester.getRect(
        find.text('Round 3 · 5/10 · Won 2 · Lost 1 · Drawn 0'),
      );
      expect(gauge.right, lessThan(text.left));
      expect(gauge.center.dy, closeTo(text.center.dy, 1));
    });
  });

  group('a narrowing strip narrows the picture before it turns compact', () {
    test('the field narrows with the width, at the same height', () {
      for (final double height in <double>[28, 40, 56]) {
        final ({double figure, double half}) wide = tugOfWarGeometry(
          Size(1000, height),
          4,
        );
        double last = wide.half;
        // Each size's field reaches its widest well before 400 px, Small's
        // only just (at about 410 px).
        for (final double width in <double>[400, 340, 280]) {
          final ({double figure, double half}) narrow = tugOfWarGeometry(
            Size(width, height),
            4,
          );
          expect(narrow.half, lessThan(last), reason: '$height px at $width');
          last = narrow.half;
        }
      }
      // The figures keep their height while the field gives way.
      expect(
        tugOfWarGeometry(const Size(300, 28), 4).figure,
        tugOfWarGeometry(const Size(1000, 28), 4).figure,
      );
    });

    test('the field never follows the height in a wide strip', () {
      // A fixed height per size: nothing here shrinks with the window's
      // height, so the field's width depends on the size alone.
      expect(
        tugOfWarGeometry(const Size(1000, 40), 4).half,
        greaterThan(tugOfWarGeometry(const Size(1000, 28), 4).half),
      );
    });

    testWidgets('the picture shows down to 280 px wide', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _strip(_midGame, width: 280, viewHeight: 800));
      expect(_pictureHeight(tester), 40);
      expect(tester.takeException(), isNull);
      await _pump(tester, _strip(_midGame, width: 279, viewHeight: 800));
      expect(_pictureHeight(tester), isNull);
      expect(find.text('R3 · 5/10'), findsOneWidget);
    });
  });

  group('the line beneath the picture is split three ways', () {
    testWidgets('round at the start, marks centred, score at the end', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _strip(_midGame, width: 800, viewHeight: 800));
      final Rect line = tester.getRect(find.byType(TugOfWarScoreLine));
      final Rect round = tester.getRect(find.text('Round 3'));
      final Rect marks = tester.getRect(find.byType(TugOfWarRoundMarks));
      final Rect score = tester.getRect(find.text('Won 2 · Lost 1 · Drawn 0'));
      expect(round.left, line.left);
      expect(score.right, closeTo(line.right, 0.001));
      expect(marks.center.dx, closeTo(line.center.dx, 0.001));
      // The ratings used are left to the marks.
      expect(find.textContaining('5/10'), findsNothing);
    });

    testWidgets('both sides go short together when either does not fit', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _strip(
          _midGame,
          width: 500,
          viewHeight: 800,
          locale: const Locale('de'),
        ),
      );
      expect(find.text('R3'), findsOneWidget);
      expect(find.byIcon(Icons.emoji_events), findsOneWidget);
      expect(find.textContaining('Runde'), findsNothing);
      final Rect line = tester.getRect(find.byType(TugOfWarScoreLine));
      final Rect marks = tester.getRect(find.byType(TugOfWarRoundMarks));
      expect(marks.center.dx, closeTo(line.center.dx, 0.001));
    });
  });

  group('the picture and its line', () {
    testWidgets('keeps the picture height at 200 % zoom while the text grows', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _strip(_midGame, width: 1000, viewHeight: 800));
      final double text100 = tester
          .getSize(find.byType(TugOfWarScoreLine))
          .height;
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
        tester.getSize(find.byType(TugOfWarScoreLine)).height,
        greaterThan(text100 * 1.8),
      );
    });

    testWidgets('the picture sits behind a repaint boundary', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _strip(_midGame, width: 800, viewHeight: 800));
      // Every app has repaint boundaries above it: the picture's own is the
      // nearest, and it lies inside the strip and holds nothing else.
      final Finder boundary = find
          .ancestor(
            of: find.byType(TugOfWarPicture),
            matching: find.byType(RepaintBoundary),
          )
          .first;
      expect(
        find.descendant(of: find.byType(GameStrip), matching: boundary),
        findsOneWidget,
      );
      expect(
        find.descendant(of: boundary, matching: find.byType(TugOfWarScoreLine)),
        findsNothing,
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

      test('${entry.key}: every game colour stands out from the session '
          'background', () {
        final ThemeData theme = entry.value();
        final LearnAnywhereGamePalette palette = LearnAnywhereGamePalette.of(
          theme,
        );
        // The strip paints no background: the session's own shows through.
        final Color strip = theme.colorScheme.surface;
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

      testWidgets('${entry.key}: the strip paints no background and '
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
        // A band in the chrome's colour merged with the menu bar above it.
        for (final Type painted in <Type>[ColoredBox, Material]) {
          expect(
            find.descendant(
              of: find.byType(GameStrip),
              matching: find.byType(painted),
            ),
            findsNothing,
            reason: '$painted',
          );
        }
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
