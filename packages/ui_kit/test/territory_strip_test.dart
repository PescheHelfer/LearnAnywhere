import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learn_anywhere_core/core.dart';
import 'package:learn_anywhere_ui_kit/learn_anywhere_ui_kit.dart';

SessionItem _q(int unit) =>
    SessionItem(unitIndex: unit, direction: QueryDirection.direction1);

/// Ten territories of two: one claimed, one advancing, two contested, six
/// neutral.
TerritoryState _midGame() {
  TerritoryState state = TerritoryState.start(<SessionItem>[
    for (var unit = 1; unit <= 20; unit += 1) _q(unit),
  ]);
  for (final (int unit, AttemptRating rating) in <(int, AttemptRating)>[
    (1, AttemptRating.correct),
    (2, AttemptRating.correct),
    (3, AttemptRating.correct),
    (4, AttemptRating.noCount),
    (5, AttemptRating.wrong),
    (7, AttemptRating.correct),
    (8, AttemptRating.wrong),
  ]) {
    state = applyTerritory(
      state,
      RatedAttempt(question: _q(unit), rating: rating),
    );
  }
  return state;
}

final Map<String, ThemeData Function({int zoomPercent})> _themes =
    <String, ThemeData Function({int zoomPercent})>{
      'Light': LearnAnywhereTheme.light,
      'Dark': LearnAnywhereTheme.dark,
      'Dark Blue': LearnAnywhereTheme.darkBlue,
      'Light Blue': LearnAnywhereTheme.lightBlue,
    };

Widget _app(
  Widget child, {
  double width = 800,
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
  double width = 800,
  double viewHeight = 700,
  Locale locale = const Locale('en'),
  bool compact = false,
  GameStripSizing sizing = GameStripSizing.small,
  ThemeData? theme,
}) {
  return _app(
    TerritoryStrip(
      state: state,
      viewHeight: viewHeight,
      compact: compact,
      sizing: sizing,
    ),
    width: width,
    locale: locale,
    theme: theme,
  );
}

Future<void> _pump(WidgetTester tester, Widget app) async {
  tester.view.physicalSize = const Size(1600, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
}

const String _english = 'Claimed 1 · Advancing 1 · Contested 2 · Neutral 6';
const String _german = 'Erobert 1 · Im Vormarsch 1 · Umkämpft 2 · Neutral 6';

/// The short form as it shows: per icon its shape, colour and count.
List<(IconData, Color, String)> _shortForm(WidgetTester tester) {
  return <(IconData, Color, String)>[
    for (final Element icon in find.byType(Icon).evaluate())
      (
        (icon.widget as Icon).icon!,
        (icon.widget as Icon).color!,
        tester
            .widget<Text>(
              find
                  .descendant(
                    of: find
                        .ancestor(
                          of: find.byWidget(icon.widget),
                          matching: find.byType(Row),
                        )
                        .first,
                    matching: find.byType(Text),
                  )
                  .first,
            )
            .data!,
      ),
  ];
}

void main() {
  group('the Territory strip', () {
    testWidgets('draws the row at the picture size, with the counts line '
        'beneath it', (WidgetTester tester) async {
      await _pump(tester, _strip(_midGame()));
      final Finder row = find.byType(TerritoryRow);
      expect(row, findsOneWidget);
      expect(
        tester.widget<TerritoryRow>(row).summary.territories,
        hasLength(10),
      );
      expect(tester.getSize(row).height, 28);
      expect(find.text(_english), findsOneWidget);
      expect(
        tester.getRect(row).bottom,
        lessThanOrEqualTo(tester.getRect(find.text(_english)).top),
      );
    });

    testWidgets('the row and its line start at the strip\'s start edge', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _strip(TerritoryState.start(<SessionItem>[_q(1), _q(2)])),
      );
      final Rect row = tester.getRect(find.byType(TerritoryRow));
      expect(row.left, 0);
      // Two hexagons take far less than the strip: the row does not spread.
      expect(row.width, lessThan(100));
      expect(tester.getRect(find.byType(TerritoryReadout)).left, 0);
    });

    testWidgets('the row sits behind a repaint boundary that holds nothing '
        'else', (WidgetTester tester) async {
      await _pump(tester, _strip(_midGame()));
      final Finder boundary = find
          .ancestor(
            of: find.byType(TerritoryRow),
            matching: find.byType(RepaintBoundary),
          )
          .first;
      expect(
        find.descendant(of: find.byType(GameStrip), matching: boundary),
        findsOneWidget,
      );
      expect(
        find.descendant(of: boundary, matching: find.byType(TerritoryReadout)),
        findsNothing,
      );
    });

    testWidgets('keeps the row\'s height at 200 % zoom while the text grows', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _strip(_midGame(), sizing: GameStripSizing.medium));
      final double text100 = tester.getSize(find.text(_english)).height;
      await _pump(
        tester,
        _strip(
          _midGame(),
          width: 1500,
          sizing: GameStripSizing.medium,
          theme: LearnAnywhereTheme.light(zoomPercent: 200),
        ),
      );
      expect(tester.getSize(find.byType(TerritoryRow)).height, 40);
      expect(
        tester.getSize(find.text(_english)).height,
        greaterThan(text100 * 1.8),
      );
    });
  });

  group('the counts line', () {
    testWidgets('reads the long form in English and German', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _strip(_midGame()));
      expect(find.text(_english), findsOneWidget);
      expect(find.byType(Icon), findsNothing);
      await _pump(tester, _strip(_midGame(), locale: const Locale('de')));
      expect(find.text(_german), findsOneWidget);
    });

    testWidgets('shows zero counts, so the line does not jump', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _strip(TerritoryState.start(<SessionItem>[_q(1), _q(2), _q(3)])),
      );
      expect(
        find.text('Claimed 0 · Advancing 0 · Contested 0 · Neutral 3'),
        findsOneWidget,
      );
    });

    testWidgets('where the long form does not fit, the short form shows a '
        'hexagon per state with its count, zero counts too', (
      WidgetTester tester,
    ) async {
      // 280 px fits the Small row but not the long line.
      await _pump(tester, _strip(_midGame(), width: 280));
      expect(find.byType(TerritoryRow), findsOneWidget);
      expect(find.text(_english), findsNothing);
      final LearnAnywhereGamePalette palette = LearnAnywhereGamePalette.light;
      expect(_shortForm(tester), <(IconData, Color, String)>[
        (Icons.hexagon, palette.learner, '1'),
        (Icons.hexagon_outlined, palette.learner, '1'),
        (Icons.hexagon, palette.opponent, '2'),
        (Icons.hexagon, palette.neutral, '6'),
      ]);
      await _pump(
        tester,
        _strip(
          TerritoryState.start(<SessionItem>[_q(1), _q(2), _q(3)]),
          width: 130,
        ),
      );
      expect(
        _shortForm(tester).map(((IconData, Color, String) e) => e.$3),
        <String>['0', '0', '0', '3'],
      );
    });

    testWidgets('the short form\'s icons are 1.25 times the readout text', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _strip(_midGame(), width: 280));
      final double text = tester.widget<Text>(find.text('6')).style!.fontSize!;
      for (final Icon icon in tester.widgetList<Icon>(find.byType(Icon))) {
        expect(icon.size, closeTo(text * 1.25, 1e-9));
      }
    });

    testWidgets('a screen reader hears each icon in words, in English and '
        'German', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await _pump(tester, _strip(_midGame(), width: 280));
      for (final String label in <String>[
        'Claimed 1',
        'Advancing 1',
        'Contested 2',
        'Neutral 6',
      ]) {
        expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
      }
      await _pump(
        tester,
        _strip(_midGame(), width: 280, locale: const Locale('de')),
      );
      for (final String label in <String>[
        'Erobert 1',
        'Im Vormarsch 1',
        'Umkämpft 2',
        'Neutral 6',
      ]) {
        expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
      }
      semantics.dispose();
    });

    testWidgets('a screen reader hears the counts and each territory as one '
        'item', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await _pump(tester, _strip(_midGame()));
      expect(find.bySemanticsLabel(_english), findsOneWidget);
      // The first territory: 1 and 2 correct; the sixth untouched.
      expect(
        find.bySemanticsLabel(
          'Territory 1\n2 questions\n2 correct\n0 open\n0 wrong',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          'Territory 6\n2 questions\n0 correct\n2 open\n0 wrong',
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp('^Territory ')), findsNWidgets(10));
      semantics.dispose();
    });
  });

  group('the compact line', () {
    testWidgets('shows the board in miniature, then the long form where it '
        'fits', (WidgetTester tester) async {
      await _pump(tester, _strip(_midGame(), compact: true));
      expect(find.byType(TerritoryRow), findsNothing);
      final Finder mini = find.byType(TerritoryMiniRow);
      expect(mini, findsOneWidget);
      expect(
        tester.widget<TerritoryMiniRow>(mini).summary.territories,
        hasLength(10),
      );
      expect(find.text(_english), findsOneWidget);
      final Rect miniRect = tester.getRect(mini);
      final Rect text = tester.getRect(find.text(_english));
      // The mini row comes first, on the line's height.
      expect(miniRect.left, 0);
      expect(miniRect.right, lessThan(text.left));
      expect(miniRect.center.dy, closeTo(text.center.dy, 1));
      // Ten hexagons without separators, sized from the text.
      expect(miniRect.height, lessThan(28));

      await _pump(
        tester,
        _strip(_midGame(), compact: true, locale: const Locale('de')),
      );
      expect(find.text(_german), findsOneWidget);
    });

    testWidgets('takes the short form where the long one does not fit', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await _pump(tester, _strip(_midGame(), width: 260));
      expect(find.byType(TerritoryMiniRow), findsOneWidget);
      expect(find.text(_english), findsNothing);
      expect(find.byType(Icon), findsNWidgets(4));
      expect(find.bySemanticsLabel('Contested 2'), findsOneWidget);
      await _pump(
        tester,
        _strip(_midGame(), width: 260, locale: const Locale('de')),
      );
      expect(find.bySemanticsLabel('Umkämpft 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });

    testWidgets('in a view too short for Small', (WidgetTester tester) async {
      await _pump(tester, _strip(_midGame(), viewHeight: 400));
      expect(find.byType(TerritoryRow), findsNothing);
      expect(find.byType(TerritoryMiniRow), findsOneWidget);
      expect(find.text(_english), findsOneWidget);
    });
  });

  group('the result at the end of a session', () {
    Widget result(double width, {Locale locale = const Locale('en')}) => _app(
      Align(
        alignment: AlignmentDirectional.topStart,
        child: TerritoryResult(summary: summarizeTerritory(_midGame())),
      ),
      width: width,
      locale: locale,
    );

    testWidgets('shows the row at Medium size, standing still, with the '
        'counts line under it', (WidgetTester tester) async {
      await _pump(tester, result(800));
      final Finder row = find.byType(TerritoryRow);
      expect(row, findsOneWidget);
      expect(tester.getSize(row).height, GameStripSizing.medium.height);
      expect(tester.widget<TerritoryRow>(row).glow, isNull);
      expect(tester.widget<TerritoryRow>(row).from, isNull);
      expect(find.byType(TerritoryMiniRow), findsNothing);
      expect(find.text(_english), findsOneWidget);
      expect(
        tester.getRect(row).bottom,
        lessThanOrEqualTo(tester.getRect(find.text(_english)).top),
      );
      // The tally beside the row, and the box only as wide as the row with
      // its tally, or the long counts line if that is wider.
      final Finder tally = find.byType(TerritoryTally);
      expect(tally, findsOneWidget);
      expect(
        tester.getRect(tally).left,
        tester.getRect(row).right + TerritoryTally.gap,
      );
      final double wide = tester.getSize(find.byType(TerritoryResult)).width;
      expect(wide, lessThan(800));
      expect(
        wide,
        closeTo(
          <double>[
            tester.getRect(tally).right -
                tester.getRect(find.byType(TerritoryResult)).left,
            tester.getSize(find.text(_english)).width,
          ].reduce((double a, double b) => a > b ? a : b),
          1,
        ),
      );

      await _pump(tester, result(800, locale: const Locale('de')));
      expect(find.text(_german), findsOneWidget);
    });

    testWidgets('the final row keeps its tooltips', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await _pump(tester, result(800));
      expect(
        find.bySemanticsLabel(
          'Territory 1\n2 questions\n2 correct\n0 open\n0 wrong',
        ),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('as wide as its counts line where the row is narrower', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _app(
          Align(
            alignment: AlignmentDirectional.topStart,
            child: TerritoryResult(
              summary: summarizeTerritory(
                TerritoryState.start(<SessionItem>[_q(1), _q(2)]),
              ),
            ),
          ),
        ),
      );
      expect(find.byType(TerritoryRow), findsOneWidget);
      expect(
        find.text('Claimed 0 · Advancing 0 · Contested 0 · Neutral 2'),
        findsOneWidget,
      );
    });

    testWidgets('too narrow for the tally beside the row, leaves the tally '
        'out and keeps the Medium row', (WidgetTester tester) async {
      await _pump(tester, result(800));
      // Ten Medium territories at the narrowest gap, the gap and the tally.
      final double needs =
          TerritoryRowLayout.minWidth(10, GameStripSizing.medium.height) +
          TerritoryTally.gap +
          tester.getSize(find.byType(TerritoryTally)).width;
      await _pump(tester, result(needs.ceilToDouble()));
      expect(find.byType(TerritoryTally), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _pump(tester, result(needs.floorToDouble() - 1));
      expect(find.byType(TerritoryTally), findsNothing);
      final Finder row = find.byType(TerritoryRow);
      expect(tester.getSize(row).height, GameStripSizing.medium.height);
      // Back to the wider of the row and the counts line.
      expect(
        tester.getSize(find.byType(TerritoryResult)).width,
        closeTo(
          <double>[
            tester.getSize(row).width,
            tester.getSize(find.text(_english)).width,
          ].reduce((double a, double b) => a > b ? a : b),
          1,
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('too narrow for the Medium row, shows the compact line', (
      WidgetTester tester,
    ) async {
      // Ten Medium territories need 379 px.
      await _pump(tester, result(370));
      expect(find.byType(TerritoryRow), findsNothing);
      expect(find.byType(TerritoryCompactLine), findsOneWidget);
      expect(find.byType(TerritoryMiniRow), findsOneWidget);
      await _pump(tester, result(385));
      expect(find.byType(TerritoryRow), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('in every theme', () {
    for (final MapEntry<String, ThemeData Function({int zoomPercent})> entry
        in _themes.entries) {
      testWidgets('${entry.key}: the strip paints no background and never '
          'overflows', (WidgetTester tester) async {
        for (final int zoom in <int>[100, 200]) {
          for (final double width in <double>[200, 280, 360, 800]) {
            for (final Locale locale in const <Locale>[
              Locale('en'),
              Locale('de'),
            ]) {
              await _pump(
                tester,
                _strip(
                  _midGame(),
                  width: width,
                  theme: entry.value(zoomPercent: zoom),
                  locale: locale,
                  sizing: GameStripSizing.large,
                  viewHeight: 900,
                ),
              );
              expect(tester.takeException(), isNull, reason: '$zoom % $width');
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
            }
          }
        }
      });
    }
  });

  testWidgets('the strip is as tall as Tug of War\'s at the same size and '
      'zoom, compact included', (WidgetTester tester) async {
    for (final int zoom in <int>[100, 150, 200]) {
      for (final (GameStripSizing sizing, bool compact)
          in <(GameStripSizing, bool)>[
            (GameStripSizing.small, false),
            (GameStripSizing.medium, false),
            (GameStripSizing.large, false),
            (GameStripSizing.large, true),
          ]) {
        final ThemeData theme = LearnAnywhereTheme.light(zoomPercent: zoom);
        await _pump(
          tester,
          _strip(
            _midGame(),
            width: 1200,
            viewHeight: 900,
            sizing: sizing,
            compact: compact,
            theme: theme,
          ),
        );
        final double territory = tester.getSize(find.byType(GameStrip)).height;
        await _pump(
          tester,
          _app(
            TugOfWarStrip(
              state: const TugOfWarState(),
              viewHeight: 900,
              sizing: sizing,
              compact: compact,
            ),
            width: 1200,
            theme: theme,
          ),
        );
        expect(
          territory,
          tester.getSize(find.byType(GameStrip)).height,
          reason: '${sizing.height} compact $compact at $zoom %',
        );
      }
    }
  });
}
