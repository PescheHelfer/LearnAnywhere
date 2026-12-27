import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learn_anywhere_core/core.dart';
import 'package:learn_anywhere_ui_kit/learn_anywhere_ui_kit.dart';

SessionItem _q(int unit) =>
    SessionItem(unitIndex: unit, direction: QueryDirection.direction1);

/// Forty questions, ten territories of four: units 1-22 rated correct,
/// 23-31 wrong, the other nine never asked. On a board that [showsMastery]
/// units 1-11 are mastered: 11 mastered, 11 correct, 9 open, 9 wrong;
/// otherwise 22 correct, 9 open, 9 wrong.
TerritoryState _board({required bool showsMastery}) {
  TerritoryState state = TerritoryState.start(<SessionItem>[
    for (var unit = 1; unit <= 40; unit += 1) _q(unit),
  ]);
  for (var unit = 1; unit <= 31; unit += 1) {
    state = applyTerritory(
      state,
      RatedAttempt(
        question: _q(unit),
        rating: unit <= 22 ? AttemptRating.correct : AttemptRating.wrong,
      ),
    );
  }
  return showsMastery
      ? followTerritoryMastered(state, <SessionItem>[
          for (var unit = 1; unit <= 11; unit += 1) _q(unit),
        ])
      : state;
}

Widget _app(
  Widget child, {
  double width = 1000,
  Locale locale = const Locale('en'),
  ThemeData? theme,
}) {
  return MaterialApp(
    locale: locale,
    theme: theme ?? LearnAnywhereTheme.light(),
    localizationsDelegates: LearnAnywhereLocalizations.localizationsDelegates,
    supportedLocales: LearnAnywhereLocalizations.supportedLocales,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: width, child: child),
      ),
    ),
  );
}

Widget _strip(
  TerritoryState state, {
  double width = 1000,
  GameStripSizing sizing = GameStripSizing.medium,
  bool compact = false,
  Locale locale = const Locale('en'),
  ThemeData? theme,
}) => _app(
  TerritoryStrip(
    state: state,
    viewHeight: 900,
    sizing: sizing,
    compact: compact,
  ),
  width: width,
  locale: locale,
  theme: theme,
);

Future<void> _pump(WidgetTester tester, Widget app) async {
  tester.view.physicalSize = const Size(1600, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
}

final Finder _tally = find.byType(TerritoryTally);

/// The tally's texts in the order they are laid out.
List<String> _texts(WidgetTester tester) => <String>[
  for (final Element text
      in find.descendant(of: _tally, matching: find.byType(Text)).evaluate())
    (text.widget as Text).data!,
];

/// The colours of the tally's swatches, in order.
List<int> _swatches(WidgetTester tester) => <int>[
  for (final Element swatch
      in find
          .descendant(of: _tally, matching: find.byType(TerritorySwatch))
          .evaluate())
    (swatch.widget as TerritorySwatch).colour.toARGB32(),
];

Rect _word(WidgetTester tester, String word) =>
    tester.getRect(find.descendant(of: _tally, matching: find.text(word)));

void main() {
  final LearnAnywhereGamePalette palette = LearnAnywhereGamePalette.of(
    LearnAnywhereTheme.light(),
  );

  group('the tally counts the board\'s questions per zone', () {
    testWidgets('in Drill mode and Level learning: mastered, correct, open, '
        'wrong, adding up to the board\'s questions', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _strip(_board(showsMastery: true)));
      expect(_tally, findsOneWidget);
      expect(_texts(tester), <String>[
        '11',
        'mastered',
        '11',
        'correct',
        '9',
        'open',
        '9',
        'wrong',
      ]);
      expect(_swatches(tester), <int>[
        palette.learner.toARGB32(),
        palette.correct.toARGB32(),
        palette.neutral.toARGB32(),
        palette.opponent.toARGB32(),
      ]);
    });

    testWidgets('in Once through and Endless mode: correct in green, open, '
        'wrong', (WidgetTester tester) async {
      await _pump(tester, _strip(_board(showsMastery: false)));
      expect(_texts(tester), <String>[
        '22',
        'correct',
        '9',
        'open',
        '9',
        'wrong',
      ]);
      expect(_swatches(tester), <int>[
        palette.learner.toARGB32(),
        palette.neutral.toARGB32(),
        palette.opponent.toARGB32(),
      ]);
    });

    testWidgets('open counts the questions not asked yet', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _strip(
          TerritoryState.start(<SessionItem>[
            for (var unit = 1; unit <= 40; unit += 1) _q(unit),
          ]),
        ),
      );
      expect(_texts(tester), <String>[
        '0',
        'correct',
        '40',
        'open',
        '0',
        'wrong',
      ]);
    });
  });
  group('the tally\'s layout', () {
    for (final GameStripSizing sizing in <GameStripSizing>[
      GameStripSizing.medium,
      GameStripSizing.large,
    ]) {
      testWidgets('${sizing.height} px at 100 %: two rows, filled column by '
          'column', (WidgetTester tester) async {
        await _pump(tester, _strip(_board(showsMastery: true), sizing: sizing));
        final Rect mastered = _word(tester, 'mastered');
        final Rect correct = _word(tester, 'correct');
        final Rect open = _word(tester, 'open');
        final Rect wrong = _word(tester, 'wrong');
        expect(correct.left, mastered.left);
        expect(correct.top, greaterThanOrEqualTo(mastered.bottom));
        expect(open.top, mastered.top);
        expect(wrong.top, correct.top);
        expect(open.left, greaterThan(mastered.right));
        expect(wrong.left, open.left);
      });
    }

    testWidgets('Small: one line, in zone order', (WidgetTester tester) async {
      await _pump(
        tester,
        _strip(_board(showsMastery: true), sizing: GameStripSizing.small),
      );
      final List<Rect> words = <Rect>[
        for (final String word in <String>[
          'mastered',
          'correct',
          'open',
          'wrong',
        ])
          _word(tester, word),
      ];
      for (var i = 1; i < words.length; i += 1) {
        expect(words[i].top, words[0].top);
        expect(words[i].left, greaterThan(words[i - 1].right));
      }
    });

    testWidgets('Medium at 200 %: one line, as two no longer fit', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _strip(
          _board(showsMastery: true),
          width: 1500,
          theme: LearnAnywhereTheme.light(zoomPercent: 200),
        ),
      );
      expect(_tally, findsOneWidget);
      expect(_word(tester, 'wrong').top, _word(tester, 'mastered').top);
      expect(tester.takeException(), isNull);
    });

    testWidgets('right of the row, vertically centred, after a gap', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _strip(_board(showsMastery: true)));
      final Rect row = tester.getRect(find.byType(TerritoryRow));
      final Rect tally = tester.getRect(_tally);
      expect(tally.left, row.right + TerritoryTally.gap);
      expect(tally.center.dy, closeTo(row.center.dy, 0.5));
      expect(tally.height, lessThanOrEqualTo(row.height));
    });

    testWidgets('the words stay put while the counts change', (
      WidgetTester tester,
    ) async {
      TerritoryState state = TerritoryState.start(<SessionItem>[
        for (var unit = 1; unit <= 40; unit += 1) _q(unit),
      ]);
      await _pump(tester, _strip(state, sizing: GameStripSizing.small));
      final List<Rect> before = <Rect>[
        for (final String word in <String>['correct', 'open', 'wrong'])
          _word(tester, word),
      ];
      for (var unit = 1; unit <= 12; unit += 1) {
        state = applyTerritory(
          state,
          RatedAttempt(question: _q(unit), rating: AttemptRating.correct),
        );
      }
      await _pump(tester, _strip(state, sizing: GameStripSizing.small));
      expect(_texts(tester), <String>[
        '12',
        'correct',
        '28',
        'open',
        '0',
        'wrong',
      ]);
      expect(<Rect>[
        for (final String word in <String>['correct', 'open', 'wrong'])
          _word(tester, word),
      ], before);
    });
  });
  group('the tally gives way', () {
    testWidgets('in a strip too narrow for the row beside it, while the '
        'picture keeps its size', (WidgetTester tester) async {
      final TerritoryState state = _board(showsMastery: true);
      await _pump(tester, _strip(state));
      final double tally = tester.getSize(_tally).width;
      // Ten Medium territories at the narrowest gap, the gap and the tally.
      final double needs =
          TerritoryRowLayout.minWidth(10, 40) + TerritoryTally.gap + tally;

      await _pump(tester, _strip(state, width: needs.ceilToDouble()));
      expect(_tally, findsOneWidget);
      expect(tester.getRect(_tally).right, lessThanOrEqualTo(needs.ceil()));

      await _pump(tester, _strip(state, width: needs.floorToDouble() - 1));
      expect(_tally, findsNothing);
      expect(tester.getSize(find.byType(TerritoryRow)).height, 40);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Small at 200 %: not even one line fits beside the 28 px '
        'picture, so the tally gives way and the row stays', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _strip(
          _board(showsMastery: true),
          width: 1500,
          sizing: GameStripSizing.small,
          theme: LearnAnywhereTheme.light(zoomPercent: 200),
        ),
      );
      expect(tester.getSize(find.byType(TerritoryRow)).height, 28);
      expect(_tally, findsNothing);
      // At 150 % one line still fits.
      await _pump(
        tester,
        _strip(
          _board(showsMastery: true),
          width: 1500,
          sizing: GameStripSizing.small,
          theme: LearnAnywhereTheme.light(zoomPercent: 150),
        ),
      );
      expect(_tally, findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('never in the compact line', (WidgetTester tester) async {
      await _pump(tester, _strip(_board(showsMastery: true), compact: true));
      expect(find.byType(TerritoryCompactLine), findsOneWidget);
      expect(_tally, findsNothing);
    });
  });

  group('a screen reader hears the tally as one item', () {
    testWidgets('in English and German, never focusable', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await _pump(tester, _strip(_board(showsMastery: true)));
      const String english =
          'Questions: 11 mastered, 11 correct, 9 open, 9 wrong';
      expect(
        tester.getSemantics(find.bySemanticsLabel(english)),
        isSemantics(label: english, isFocusable: false),
      );
      expect(find.bySemanticsLabel('mastered'), findsNothing);

      await _pump(
        tester,
        _strip(_board(showsMastery: false), locale: const Locale('de')),
      );
      expect(
        find.bySemanticsLabel('Fragen: 22 richtig, 9 offen, 9 falsch'),
        findsOneWidget,
      );
      semantics.dispose();
    });
  });
}
