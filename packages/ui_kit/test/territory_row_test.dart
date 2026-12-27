import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learn_anywhere_core/core.dart';
import 'package:learn_anywhere_ui_kit/learn_anywhere_ui_kit.dart';

/// The width of a pointy-topped hexagon [height] tall at [y] from its top,
/// per unit of its widest width: rising from the top tip over the first
/// quarter, full across the middle half, falling to the bottom tip.
double _widthAt(double y, double height) {
  final double quarter = height / 4;
  if (y < quarter) {
    return y / quarter;
  }
  if (y > height - quarter) {
    return (height - y) / quarter;
  }
  return 1;
}

/// The share of a hexagon [height] tall lying between [from] and [to],
/// summed in thin slices: a way of measuring the area that owes nothing to
/// the formula under test.
double _share(double from, double to, double height) {
  const int slices = 20000;
  double area(double a, double b) {
    final double step = (b - a) / slices;
    double sum = 0;
    for (var i = 0; i < slices; i += 1) {
      sum += _widthAt(a + (i + 0.5) * step, height) * step;
    }
    return sum;
  }

  return area(from, to) / area(0, height);
}

/// A tooltip reading [text], its swatches aside.
Finder _tooltipReading(String text) => find.byWidgetPredicate(
  (Widget widget) =>
      widget is Text &&
      widget.textSpan?.toPlainText(includePlaceholders: false) == text,
);

void main() {
  group('a territory\'s zones match its counts by area', () {
    // (places, correct, wrong): representative splits of 1, 3, 8 and 25.
    const List<(int, int, int)> splits = <(int, int, int)>[
      (3, 1, 1),
      (3, 2, 0),
      (3, 0, 2),
      (8, 3, 2),
      (8, 4, 1),
      (8, 7, 0),
      (8, 0, 5),
      (25, 12, 1),
      (25, 6, 10),
      (25, 15, 4),
      (25, 13, 12),
    ];
    for (final double height in <double>[28, 40, 56]) {
      for (final (int places, int correct, int wrong) in splits) {
        test('$correct correct and $wrong wrong of $places at $height px', () {
          final TerritoryZones zones = territoryZones(
            places: places,
            correct: correct,
            wrong: wrong,
            height: height,
          );
          final int open = places - correct - wrong;
          // Every zone here is well above the minimum, so nothing is taken
          // from another: the areas are exact but for the slicing.
          expect(
            _share(0, zones.top, height),
            closeTo(correct / places, 0.002),
            reason: 'green',
          );
          expect(
            _share(zones.top, zones.bottom, height),
            closeTo(open / places, 0.002),
            reason: 'gray',
          );
          expect(
            _share(zones.bottom, height, height),
            closeTo(wrong / places, 0.002),
            reason: 'red',
          );
        });
      }
    }

    test('one correct of 25 sits in the tip, by area, not a 25th of the '
        'height', () {
      final TerritoryZones zones = territoryZones(
        places: 25,
        correct: 1,
        wrong: 0,
        height: 28,
      );
      // 28 · √(3 · 0.04 / 8) ≈ 3.43 px, where a share of the height would
      // be 1.12 px.
      expect(zones.top, closeTo(3.43, 0.01));
      expect(zones.bottom, 28);
    });

    test('an empty zone has no height', () {
      expect(
        territoryZones(places: 8, correct: 0, wrong: 0, height: 28),
        const TerritoryZones(top: 0, bottom: 28),
      );
      final TerritoryZones allWrong = territoryZones(
        places: 8,
        correct: 0,
        wrong: 8,
        height: 28,
      );
      expect(allWrong.top, 0);
      expect(allWrong.bottom, 0);
      final TerritoryZones noGray = territoryZones(
        places: 8,
        correct: 5,
        wrong: 3,
        height: 28,
      );
      expect(noGray.top, noGray.bottom);
    });
  });

  group('four zones: mastered above correct, by area', () {
    // (places, mastered, correct, wrong).
    const List<(int, int, int, int)> splits = <(int, int, int, int)>[
      (3, 1, 1, 1),
      (8, 2, 2, 1),
      (8, 3, 3, 2),
      (8, 4, 4, 0),
      (25, 6, 6, 6),
      (25, 10, 5, 4),
    ];
    for (final double height in <double>[28, 56]) {
      for (final (int places, int mastered, int correct, int wrong) in splits) {
        test('$mastered mastered, $correct correct and $wrong wrong of '
            '$places at $height px', () {
          final TerritoryZones zones = territoryZones(
            places: places,
            mastered: mastered,
            correct: correct,
            wrong: wrong,
            height: height,
          );
          final int open = places - mastered - correct - wrong;
          expect(
            _share(0, zones.mastered, height),
            closeTo(mastered / places, 0.002),
            reason: 'green',
          );
          expect(
            _share(zones.mastered, zones.top, height),
            closeTo(correct / places, 0.002),
            reason: 'blue',
          );
          expect(
            _share(zones.top, zones.bottom, height),
            closeTo(open / places, 0.002),
            reason: 'gray',
          );
          expect(
            _share(zones.bottom, height, height),
            closeTo(wrong / places, 0.002),
            reason: 'red',
          );
        });
      }
    }

    test('no mastered zone sits at the top, with no height', () {
      final TerritoryZones zones = territoryZones(
        places: 8,
        correct: 3,
        wrong: 2,
        height: 28,
      );
      expect(zones.mastered, 0);
      // All mastered: no blue either.
      final TerritoryZones claimed = territoryZones(
        places: 8,
        mastered: 8,
        correct: 0,
        wrong: 0,
        height: 28,
      );
      expect(claimed, const TerritoryZones(mastered: 28, top: 28, bottom: 28));
    });

    test('each of the four zones keeps 3 px in a large territory', () {
      for (final (int mastered, int correct, int wrong) in <(int, int, int)>[
        (1, 1, 1),
        (1, 1, 247),
        (247, 1, 1),
        (1, 247, 1),
        (124, 1, 124),
      ]) {
        final TerritoryZones zones = territoryZones(
          places: 250,
          mastered: mastered,
          correct: correct,
          wrong: wrong,
          height: 28,
        );
        final int open = 250 - mastered - correct - wrong;
        final String reason = '$mastered/$correct/$open/$wrong';
        final List<(int, double)> heights = <(int, double)>[
          (mastered, zones.mastered),
          (correct, zones.top - zones.mastered),
          (open, zones.bottom - zones.top),
          (wrong, 28 - zones.bottom),
        ];
        for (final (int count, double zone) in heights) {
          if (count > 0) {
            expect(zone, greaterThanOrEqualTo(3 - 1e-9), reason: reason);
          } else {
            expect(zone, closeTo(0, 1e-9), reason: reason);
          }
        }
      }
    });
  });

  group('a zone with a question never disappears', () {
    test('a single question is at least 3 px tall, taken from the largest '
        'zone', () {
      // 1 of 250 places would be about 1.1 px tall at the tip.
      final TerritoryZones oneRight = territoryZones(
        places: 250,
        correct: 1,
        wrong: 0,
        height: 28,
      );
      expect(oneRight.top, closeTo(3, 1e-9));
      expect(oneRight.bottom, 28);

      // 12 correct, 1 open, 12 wrong: the open middle would be a sliver.
      final TerritoryZones oneOpen = territoryZones(
        places: 25,
        correct: 12,
        wrong: 12,
        height: 28,
      );
      expect(oneOpen.bottom - oneOpen.top, closeTo(3, 1e-9));
      // Green and red are 13.58 px each by area; the 2.16 px the gray
      // lacks come out of one of them, never both.
      final double green = oneOpen.top;
      final double red = 28 - oneOpen.bottom;
      expect(green + red, closeTo(25, 1e-9));
      expect(<double>[green, red]..sort(), <Matcher>[
        closeTo(11.42, 0.01),
        closeTo(13.58, 0.01),
      ]);
    });

    test('the minimum holds for every zone of a large territory', () {
      for (final (int correct, int wrong) in <(int, int)>[
        (1, 1),
        (1, 248),
        (248, 1),
        (124, 125),
        (0, 1),
        (1, 0),
      ]) {
        final TerritoryZones zones = territoryZones(
          places: 250,
          correct: correct,
          wrong: wrong,
          height: 28,
        );
        final int open = 250 - correct - wrong;
        final String reason = '$correct/$open/$wrong';
        if (correct > 0) {
          expect(zones.top, greaterThanOrEqualTo(3 - 1e-9), reason: reason);
        }
        if (open > 0) {
          expect(
            zones.bottom - zones.top,
            greaterThanOrEqualTo(3 - 1e-9),
            reason: reason,
          );
        }
        if (wrong > 0) {
          expect(
            28 - zones.bottom,
            greaterThanOrEqualTo(3 - 1e-9),
            reason: reason,
          );
        }
        expect(zones.top, lessThanOrEqualTo(zones.bottom), reason: reason);
      }
    });

    test('a one-question territory fills completely', () {
      expect(
        territoryZones(places: 1, correct: 1, wrong: 0, height: 28),
        const TerritoryZones(top: 28, bottom: 28),
      );
      expect(
        territoryZones(places: 1, correct: 0, wrong: 1, height: 28),
        const TerritoryZones(top: 0, bottom: 0),
      );
      expect(
        territoryZones(places: 1, correct: 0, wrong: 0, height: 28),
        const TerritoryZones(top: 0, bottom: 28),
      );
    });
  });
  group('the row fits the width at a fixed size', () {
    test('ten territories need 275, 379 and 518 px at Small, Medium and '
        'Large, glow room included', () {
      expect(TerritoryRowLayout.minWidth(10, 28), closeTo(275, 0.5));
      expect(TerritoryRowLayout.minWidth(10, 40), closeTo(379, 0.5));
      expect(TerritoryRowLayout.minWidth(10, 56), closeTo(518, 0.5));
    });

    test('hexagons as wide as √3/2 of their height, 6 px apart from the '
        'start edge where there is room', () {
      final TerritoryRowLayout row = TerritoryRowLayout.fit(
        count: 10,
        width: 800,
        height: 28,
      )!;
      final double hexagon = 28 * math.sqrt(3) / 2;
      expect(row.gap, 6);
      for (var i = 0; i < 10; i += 1) {
        final Rect territory = row.territory(i);
        expect(territory.width, closeTo(hexagon, 1e-9));
        expect(territory.height, 28);
        expect(territory.top, 0);
        if (i > 0) {
          expect(territory.left - row.territory(i - 1).right, closeTo(6, 1e-9));
        }
      }
      // Only the glow's room comes before the first one.
      expect(row.territory(0).left, closeTo(3, 1e-9));
      expect(row.width, closeTo(10 * hexagon + 9 * 6 + 2 * 3, 1e-9));
    });

    test('a narrower strip tightens the gaps down to 3 px, then it does not '
        'fit', () {
      final TerritoryRowLayout tight = TerritoryRowLayout.fit(
        count: 10,
        width: 530,
        height: 56,
      )!;
      final double hexagon = 56 * math.sqrt(3) / 2;
      expect(tight.gap, closeTo((530 - 6 - 10 * hexagon) / 9, 1e-9));
      expect(tight.gap, lessThan(6));
      expect(tight.gap, greaterThan(3));
      expect(tight.width, closeTo(530, 1e-9));
      expect(
        TerritoryRowLayout.fit(count: 10, width: 518.5, height: 56)!.gap,
        closeTo(3, 0.1),
      );
      expect(TerritoryRowLayout.fit(count: 10, width: 517, height: 56), isNull);
    });

    test('fewer territories need less', () {
      expect(TerritoryRowLayout.minWidth(1, 28), closeTo(28 * 0.866 + 6, 0.01));
      expect(
        TerritoryRowLayout.fit(count: 3, width: 100, height: 28),
        isNotNull,
      );
      expect(
        TerritoryRowLayout.fit(count: 1, width: 30.3, height: 28),
        isNotNull,
      );
      expect(TerritoryRowLayout.fit(count: 1, width: 30, height: 28), isNull);
    });
  });

  group('the row draws each territory\'s zones', () {
    /// Ten territories of [places]; the first holds [correct] correct and
    /// [wrong] wrong questions, the rest are untouched.
    TerritorySummary board(int places, int correct, int wrong) {
      TerritoryState state = TerritoryState.start(<SessionItem>[
        for (var unit = 1; unit <= places * 10; unit += 1) _q(unit),
      ]);
      for (var unit = 1; unit <= correct + wrong; unit += 1) {
        state = applyTerritory(
          state,
          RatedAttempt(
            question: _q(unit),
            rating: unit <= correct
                ? AttemptRating.correct
                : AttemptRating.wrong,
          ),
        );
      }
      return summarizeTerritory(state);
    }

    Future<void> pumpRow(WidgetTester tester, TerritorySummary summary) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: LearnAnywhereTheme.light(),
          localizationsDelegates:
              LearnAnywhereLocalizations.localizationsDelegates,
          supportedLocales: LearnAnywhereLocalizations.supportedLocales,
          home: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 800,
              height: 28,
              child: TerritoryRow(summary: summary),
            ),
          ),
        ),
      );
      // The catalogue loads after the first frame.
      await tester.pump();
    }

    final LearnAnywhereGamePalette palette = LearnAnywhereGamePalette.light;
    final Color text = LearnAnywhereTheme.light().colorScheme.onSurface;

    /// A rect filled with [colour] whose top or bottom edge is at [y].
    PaintPatternPredicate fill(Color colour, {double? top, double? bottom}) =>
        (Symbol method, List<dynamic> args) {
          if (method != #drawRect) return false;
          final Rect rect = args[0] as Rect;
          final Paint paint = args[1] as Paint;
          return paint.color.toARGB32() == colour.toARGB32() &&
              paint.shader == null &&
              (top == null || (rect.top - top).abs() < 1e-6) &&
              (bottom == null || (rect.bottom - bottom).abs() < 1e-6);
        };

    testWidgets('green from the top, red from the bottom, gray between, a '
        '1 px line where two meet, shading and a 1.5 px outline in the text '
        'colour', (WidgetTester tester) async {
      final TerritorySummary summary = board(8, 3, 2);
      expect(summary.territories.first.correct, 3);
      expect(summary.territories.first.wrong, 2);
      await pumpRow(tester, summary);
      // The hexagon inside its outline: 26.5 px tall, from 0.75 px down.
      final TerritoryZones zones = territoryZones(
        places: 8,
        correct: 3,
        wrong: 2,
        height: 26.5,
      );
      final double top = 0.75 + zones.top;
      final double bottom = 0.75 + zones.bottom;
      expect(
        find.byType(TerritoryRow),
        paints
          ..something(fill(palette.neutral))
          ..something(fill(palette.learner, top: 0.75, bottom: top))
          ..something(fill(palette.opponent, top: bottom, bottom: 27.25))
          ..something(
            (Symbol method, List<dynamic> args) =>
                method == #drawRect && (args[1] as Paint).shader != null,
          )
          ..line(p1: Offset(3.75, top), color: text, strokeWidth: 1)
          ..line(p1: Offset(3.75, bottom), color: text, strokeWidth: 1)
          ..path(style: PaintingStyle.stroke, strokeWidth: 1.5, color: text),
      );
    });

    testWidgets('green meeting red gets its line too', (
      WidgetTester tester,
    ) async {
      await pumpRow(tester, board(8, 5, 3));
      final TerritoryZones zones = territoryZones(
        places: 8,
        correct: 5,
        wrong: 3,
        height: 26.5,
      );
      expect(zones.top, zones.bottom);
      expect(find.byType(TerritoryRow), paintsExactlyCountTimes(#drawLine, 1));
      expect(
        find.byType(TerritoryRow),
        paints..line(p1: Offset(3.75, 0.75 + zones.top), color: text),
      );
    });

    /// Ten territories of [places] on a board that shows mastery; the
    /// first holds [mastered] mastered, [correct] correct and [wrong] wrong
    /// questions.
    TerritorySummary masteryBoard(
      int places,
      int mastered,
      int correct,
      int wrong,
    ) {
      TerritoryState state = TerritoryState.start(<SessionItem>[
        for (var unit = 1; unit <= places * 10; unit += 1) _q(unit),
      ]);
      for (var unit = 1; unit <= mastered + correct + wrong; unit += 1) {
        state = applyTerritory(
          state,
          RatedAttempt(
            question: _q(unit),
            rating: unit <= mastered + correct
                ? AttemptRating.correct
                : AttemptRating.wrong,
          ),
        );
      }
      return summarizeTerritory(
        followTerritoryMastered(state, <SessionItem>[
          for (var unit = 1; unit <= mastered; unit += 1) _q(unit),
        ]),
      );
    }

    testWidgets('on a board that shows mastery: mastered green, then correct '
        'blue, gray, red, with a line wherever two meet', (
      WidgetTester tester,
    ) async {
      final TerritorySummary summary = masteryBoard(8, 2, 2, 1);
      expect(summary.territories.first.mastered, 2);
      await pumpRow(tester, summary);
      final TerritoryZones zones = territoryZones(
        places: 8,
        mastered: 2,
        correct: 2,
        wrong: 1,
        height: 26.5,
      );
      final double mastered = 0.75 + zones.mastered;
      final double top = 0.75 + zones.top;
      final double bottom = 0.75 + zones.bottom;
      expect(
        find.byType(TerritoryRow),
        paints
          ..something(fill(palette.neutral))
          ..something(fill(palette.learner, top: 0.75, bottom: mastered))
          ..something(fill(palette.correct, top: mastered, bottom: top))
          ..something(fill(palette.opponent, top: bottom, bottom: 27.25))
          ..line(p1: Offset(3.75, mastered), color: text, strokeWidth: 1)
          ..line(p1: Offset(3.75, top), color: text, strokeWidth: 1)
          ..line(p1: Offset(3.75, bottom), color: text, strokeWidth: 1),
      );
      expect(find.byType(TerritoryRow), paintsExactlyCountTimes(#drawLine, 3));
    });

    testWidgets('green meeting blue alone gets one line; all mastered none', (
      WidgetTester tester,
    ) async {
      await pumpRow(tester, masteryBoard(8, 5, 3, 0));
      final TerritoryZones zones = territoryZones(
        places: 8,
        mastered: 5,
        correct: 3,
        wrong: 0,
        height: 26.5,
      );
      expect(find.byType(TerritoryRow), paintsExactlyCountTimes(#drawLine, 1));
      expect(
        find.byType(TerritoryRow),
        paints..line(p1: Offset(3.75, 0.75 + zones.mastered), color: text),
      );
      await pumpRow(tester, masteryBoard(8, 8, 0, 0));
      expect(find.byType(TerritoryRow), paintsExactlyCountTimes(#drawLine, 0));
    });

    testWidgets('on a board that shows no mastery correct is green, never '
        'blue', (WidgetTester tester) async {
      await pumpRow(tester, board(8, 3, 2));
      expect(
        find.byType(TerritoryRow),
        isNot(paints..something(fill(palette.correct))),
      );
    });

    testWidgets('a zone alone draws no line: claimed, all wrong or neutral', (
      WidgetTester tester,
    ) async {
      for (final (int correct, int wrong) in <(int, int)>[
        (8, 0),
        (0, 8),
        (0, 0),
      ]) {
        await pumpRow(tester, board(8, correct, wrong));
        expect(
          find.byType(TerritoryRow),
          paintsExactlyCountTimes(#drawLine, 0),
          reason: '$correct/$wrong',
        );
        // One outline per territory.
        expect(
          find.byType(TerritoryRow),
          paintsExactlyCountTimes(#drawPath, 10),
        );
      }
    });
  });

  group('each territory tells what it holds', () {
    /// [questions] questions over the board, the first [correct] rated
    /// correct and the next [wrong] wrong, so they take their places in the
    /// first territory.
    TerritorySummary board(int questions, int correct, int wrong) {
      TerritoryState state = TerritoryState.start(<SessionItem>[
        for (var unit = 1; unit <= questions; unit += 1) _q(unit),
      ]);
      for (var unit = 1; unit <= correct + wrong; unit += 1) {
        state = applyTerritory(
          state,
          RatedAttempt(
            question: _q(unit),
            rating: unit <= correct
                ? AttemptRating.correct
                : AttemptRating.wrong,
          ),
        );
      }
      return summarizeTerritory(state);
    }

    Future<void> pumpRow(
      WidgetTester tester,
      TerritorySummary summary, {
      Locale locale = const Locale('en'),
    }) async {
      tester.view.physicalSize = const Size(1000, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          theme: LearnAnywhereTheme.light(),
          localizationsDelegates:
              LearnAnywhereLocalizations.localizationsDelegates,
          supportedLocales: LearnAnywhereLocalizations.supportedLocales,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 800,
                height: 56,
                child: TerritoryRow(summary: summary),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('a screen reader hears each territory as one item, in five '
        'lines, in English and German, with the singular', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      // Ten territories of eight; the first holds 3 correct and 2 wrong.
      await pumpRow(tester, board(80, 3, 2));
      expect(
        find.bySemanticsLabel(
          'Territory 1\n8 questions\n3 correct\n3 open\n2 wrong',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          'Territory 10\n8 questions\n0 correct\n8 open\n0 wrong',
        ),
        findsOneWidget,
      );
      await pumpRow(tester, board(80, 3, 2), locale: const Locale('de'));
      expect(
        find.bySemanticsLabel(
          'Gebiet 1\n8 Fragen\n3 richtig\n3 offen\n2 falsch',
        ),
        findsOneWidget,
      );
      // Four questions: one each.
      await pumpRow(tester, board(4, 1, 0));
      expect(
        find.bySemanticsLabel(
          'Territory 1\n1 question\n1 correct\n0 open\n0 wrong',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          'Territory 4\n1 question\n0 correct\n1 open\n0 wrong',
        ),
        findsOneWidget,
      );
      await pumpRow(tester, board(4, 0, 1), locale: const Locale('de'));
      expect(
        find.bySemanticsLabel(
          'Gebiet 1\n1 Frage\n0 richtig\n0 offen\n1 falsch',
        ),
        findsOneWidget,
      );
      semantics.dispose();
    });

    /// The centre of territory [index] on screen, in the row [pumpRow]
    /// lays out: ten territories 56 px tall in 800 px.
    Offset centreOf(WidgetTester tester, int index) =>
        tester.getTopLeft(find.byType(TerritoryRow)) +
        TerritoryRowLayout.fit(
          count: 10,
          width: 800,
          height: 56,
        )!.territory(index).center;

    const String firstTooltip =
        'Territory 1\n8 questions\n3 correct\n3 open\n2 wrong';
    final Color text = LearnAnywhereTheme.light().colorScheme.onSurface;

    testWidgets('on a board that shows mastery each territory tells it in six '
        'lines, zones in the picture\'s order, in English and German', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      // Ten territories of eight; the first: 2 mastered, 1 correct, 2 wrong.
      TerritoryState state = TerritoryState.start(<SessionItem>[
        for (var unit = 1; unit <= 80; unit += 1) _q(unit),
      ]);
      for (final (int unit, AttemptRating rating) in <(int, AttemptRating)>[
        (1, AttemptRating.correct),
        (2, AttemptRating.correct),
        (3, AttemptRating.correct),
        (4, AttemptRating.wrong),
        (5, AttemptRating.wrong),
      ]) {
        state = applyTerritory(
          state,
          RatedAttempt(question: _q(unit), rating: rating),
        );
      }
      state = followTerritoryMastered(state, <SessionItem>[_q(1), _q(2)]);
      await pumpRow(tester, summarizeTerritory(state));
      expect(
        find.bySemanticsLabel(
          'Territory 1\n8 questions\n2 mastered\n1 correct\n3 open\n2 wrong',
        ),
        findsOneWidget,
      );
      await pumpRow(
        tester,
        summarizeTerritory(state),
        locale: const Locale('de'),
      );
      expect(
        find.bySemanticsLabel(
          'Gebiet 1\n8 Fragen\n2 beherrscht\n1 richtig\n3 offen\n2 falsch',
        ),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('hovering a territory shows its tooltip and draws its '
        'outline 2 px in the text colour, only while the pointer is over it', (
      WidgetTester tester,
    ) async {
      await pumpRow(tester, board(80, 3, 2));
      expect(_tooltipReading(firstTooltip), findsNothing);
      // One outline per territory, none of them wider.
      expect(find.byType(TerritoryRow), paintsExactlyCountTimes(#drawPath, 10));

      final TestGesture mouse = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
      );
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(centreOf(tester, 0));
      await tester.pumpAndSettle();
      expect(_tooltipReading(firstTooltip), findsOneWidget);
      expect(find.byType(TerritoryRow), paintsExactlyCountTimes(#drawPath, 11));
      final Offset rowOrigin = tester.getTopLeft(find.byType(TerritoryRow));

      /// A 2 px outline in the text colour around territory [index] alone.
      PaintPatternPredicate hoverOutline(int index) =>
          (Symbol method, List<dynamic> args) {
            if (method != #drawPath) return false;
            final Path path = args[0] as Path;
            final Paint paint = args[1] as Paint;
            return paint.style == PaintingStyle.stroke &&
                paint.strokeWidth == 2 &&
                paint.color.toARGB32() == text.toARGB32() &&
                path.contains(centreOf(tester, index) - rowOrigin) &&
                !path.contains(centreOf(tester, 1 - index) - rowOrigin);
          };

      expect(find.byType(TerritoryRow), paints..something(hoverOutline(0)));

      // The next territory takes the outline over.
      await mouse.moveTo(centreOf(tester, 1));
      await tester.pumpAndSettle();
      expect(find.byType(TerritoryRow), paintsExactlyCountTimes(#drawPath, 11));
      expect(find.byType(TerritoryRow), paints..something(hoverOutline(1)));

      // Off the row, nothing is left.
      await mouse.moveTo(Offset.zero);
      await tester.pumpAndSettle();
      expect(find.textContaining('Territory'), findsNothing);
      expect(find.byType(TerritoryRow), paintsExactlyCountTimes(#drawPath, 10));
    });

    testWidgets('each zone line of the tooltip starts with a swatch in its '
        'zone\'s colour, outlined in the tooltip\'s text colour, zones in the '
        'picture\'s order', (WidgetTester tester) async {
      final LearnAnywhereGamePalette palette = LearnAnywhereGamePalette.of(
        LearnAnywhereTheme.light(),
      );
      // The first of ten territories of eight: 2 mastered, 1 correct, 3
      // open and 2 wrong on a board that shows mastery.
      TerritoryState state = TerritoryState.start(<SessionItem>[
        for (var unit = 1; unit <= 80; unit += 1) _q(unit),
      ]);
      for (var unit = 1; unit <= 5; unit += 1) {
        state = applyTerritory(
          state,
          RatedAttempt(
            question: _q(unit),
            rating: unit <= 3 ? AttemptRating.correct : AttemptRating.wrong,
          ),
        );
      }
      final TestGesture mouse = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
      );
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);

      for (final (TerritoryState board, String label, List<Color> colours)
          in <(TerritoryState, String, List<Color>)>[
            (
              followTerritoryMastered(state, <SessionItem>[_q(1), _q(2)]),
              'Territory 1\n8 questions\n2 mastered\n1 correct\n3 open\n'
                  '2 wrong',
              <Color>[
                palette.learner,
                palette.correct,
                palette.neutral,
                palette.opponent,
              ],
            ),
            (
              state,
              firstTooltip,
              <Color>[palette.learner, palette.neutral, palette.opponent],
            ),
          ]) {
        await mouse.moveTo(Offset.zero);
        await pumpRow(tester, summarizeTerritory(board));
        await mouse.moveTo(centreOf(tester, 0));
        await tester.pumpAndSettle();
        final Finder tooltip = _tooltipReading(label);
        expect(tooltip, findsOneWidget);
        final Color text = tester.widget<Text>(tooltip).style!.color!;
        final Finder swatches = find.descendant(
          of: tooltip,
          matching: find.byType(TerritorySwatch),
        );
        expect(<Color>[
          for (final Element swatch in swatches.evaluate())
            (swatch.widget as TerritorySwatch).colour,
        ], colours);
        for (var i = 0; i < colours.length; i += 1) {
          expect(
            swatches.at(i),
            paints
              ..path(color: colours[i], style: PaintingStyle.fill)
              ..path(color: text, style: PaintingStyle.stroke),
          );
          // Each swatch starts a line: below the one before.
          if (i > 0) {
            expect(
              tester.getRect(swatches.at(i)).top,
              greaterThan(tester.getRect(swatches.at(i - 1)).bottom),
            );
          }
        }
      }
    });

    testWidgets('a long press shows the tooltip', (WidgetTester tester) async {
      await pumpRow(tester, board(80, 3, 2));
      await tester.longPressAt(centreOf(tester, 0));
      await tester.pump(const Duration(milliseconds: 300));
      expect(_tooltipReading(firstTooltip), findsOneWidget);
    });

    testWidgets('the tooltip floats over the layout without moving it', (
      WidgetTester tester,
    ) async {
      await pumpRow(tester, board(80, 3, 2));
      final Rect before = tester.getRect(find.byType(TerritoryRow));
      await tester.longPressAt(centreOf(tester, 0));
      await tester.pump(const Duration(milliseconds: 300));
      expect(_tooltipReading(firstTooltip), findsOneWidget);
      expect(tester.getRect(find.byType(TerritoryRow)), before);
      // Beside the row, not inside it.
      expect(
        tester
            .getRect(_tooltipReading(firstTooltip))
            .overlaps(tester.getRect(find.byType(TerritoryRow))),
        isFalse,
      );
    });

    testWidgets('territories are no Tab stops and not focusable', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      tester.view.physicalSize = const Size(1000, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: LearnAnywhereTheme.light(),
          localizationsDelegates:
              LearnAnywhereLocalizations.localizationsDelegates,
          supportedLocales: LearnAnywhereLocalizations.supportedLocales,
          home: Scaffold(
            body: Column(
              children: <Widget>[
                const TextField(key: Key('before')),
                SizedBox(
                  width: 800,
                  height: 56,
                  child: TerritoryRow(summary: board(80, 3, 2)),
                ),
                const TextField(key: Key('after')),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(TerritoryRow),
          matching: find.byType(Focus),
        ),
        findsNothing,
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel(firstTooltip)),
        isSemantics(label: firstTooltip, isFocusable: false),
      );

      await tester.tap(find.byKey(const Key('before')));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(
        FocusManager.instance.primaryFocus?.context
            ?.findAncestorWidgetOfExactType<TextField>()
            ?.key,
        const Key('after'),
      );
      semantics.dispose();
    });
  });

  group('the size decision steps down by width, then turns compact', () {
    double? pictureHeight(WidgetTester tester) {
      final Finder row = find.byType(TerritoryRow);
      return row.evaluate().isEmpty ? null : tester.getSize(row).height;
    }

    for (final (double width, double? height) in <(double, double?)>[
      (800, 56),
      (530, 56),
      (518.5, 56),
      (517, 40),
      (380, 40),
      (378, 28),
      (276, 28),
      (274, 0),
    ]) {
      testWidgets('Large in a strip $width px wide draws at '
          '${height == 0 ? 'no size: compact' : '$height px'}', (
        WidgetTester tester,
      ) async {
        await _pumpStrip(tester, width: width, sizing: GameStripSizing.large);
        expect(pictureHeight(tester), height == 0 ? isNull : height);
        expect(
          find.byType(TerritoryCompactLine),
          height == 0 ? findsOneWidget : findsNothing,
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a short view steps down first, and the width only further', (
      WidgetTester tester,
    ) async {
      await _pumpStrip(
        tester,
        width: 800,
        viewHeight: 700,
        sizing: GameStripSizing.large,
      );
      expect(pictureHeight(tester), 40);
      await _pumpStrip(
        tester,
        width: 300,
        viewHeight: 700,
        sizing: GameStripSizing.large,
      );
      expect(pictureHeight(tester), 28);
    });

    testWidgets('the row does not grow with the zoom, nor does its decision', (
      WidgetTester tester,
    ) async {
      await _pumpStrip(
        tester,
        width: 300,
        sizing: GameStripSizing.small,
        theme: LearnAnywhereTheme.light(zoomPercent: 200),
      );
      expect(pictureHeight(tester), 28);
    });

    testWidgets('Compact game strip forces compact however wide', (
      WidgetTester tester,
    ) async {
      await _pumpStrip(
        tester,
        width: 1200,
        sizing: GameStripSizing.large,
        compact: true,
      );
      expect(pictureHeight(tester), isNull);
      expect(find.byType(TerritoryCompactLine), findsOneWidget);
    });
  });
}

SessionItem _q(int unit) =>
    SessionItem(unitIndex: unit, direction: QueryDirection.direction1);

Future<void> _pumpStrip(
  WidgetTester tester, {
  required double width,
  double viewHeight = 900,
  GameStripSizing sizing = GameStripSizing.small,
  bool compact = false,
  ThemeData? theme,
}) async {
  tester.view.physicalSize = const Size(1600, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? LearnAnywhereTheme.light(),
      localizationsDelegates: LearnAnywhereLocalizations.localizationsDelegates,
      supportedLocales: LearnAnywhereLocalizations.supportedLocales,
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: TerritoryStrip(
              state: TerritoryState.start(<SessionItem>[
                for (var unit = 1; unit <= 20; unit += 1) _q(unit),
              ]),
              viewHeight: viewHeight,
              sizing: sizing,
              compact: compact,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
