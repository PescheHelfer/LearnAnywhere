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
    state = applyTerritory(state, RatedAttempt(question: _q(unit), rating: rating));
  }
  return state;
}

Widget _strip(
  TerritoryState state, {
  double width = 800,
  double viewHeight = 700,
  Locale locale = const Locale('en'),
  bool compact = false,
}) {
  return MaterialApp(
    locale: locale,
    theme: LearnAnywhereTheme.light(),
    localizationsDelegates: LearnAnywhereLocalizations.localizationsDelegates,
    supportedLocales: LearnAnywhereLocalizations.supportedLocales,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          child: TerritoryStrip(
            state: state,
            viewHeight: viewHeight,
            compact: compact,
          ),
        ),
      ),
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget app) async {
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
}

const String _english = 'Claimed 1 · Advancing 1 · Contested 2 · Neutral 6';

void main() {
  group('the Territory strip', () {
    testWidgets('draws the row at the picture size, with the counts line '
        'beneath it', (WidgetTester tester) async {
      await _pump(tester, _strip(_midGame()));
      final Finder row = find.byType(TerritoryRow);
      expect(row, findsOneWidget);
      expect(tester.widget<TerritoryRow>(row).summary.territories, hasLength(10));
      expect(tester.getSize(row).height, 28);
      expect(find.text(_english), findsOneWidget);
      expect(
        tester.getRect(row).bottom,
        lessThanOrEqualTo(tester.getRect(find.text(_english)).top),
      );
    });

    testWidgets('reads the counts in German', (WidgetTester tester) async {
      await _pump(tester, _strip(_midGame(), locale: const Locale('de')));
      expect(
        find.text('Erobert 1 · Im Vormarsch 1 · Umkämpft 2 · Neutral 6'),
        findsOneWidget,
      );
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

    testWidgets('the row starts at the strip\'s start edge, whatever its '
        'width', (WidgetTester tester) async {
      await _pump(
        tester,
        _strip(TerritoryState.start(<SessionItem>[_q(1), _q(2)])),
      );
      final Rect row = tester.getRect(find.byType(TerritoryRow));
      expect(row.left, 0);
      // Two hexagons, as wide as √3/2 of their height, take far less than
      // the strip: the row does not spread over it.
      expect(row.width, lessThan(100));
    });

    testWidgets('a compact strip shows the counts line alone', (
      WidgetTester tester,
    ) async {
      // Asked for.
      await _pump(tester, _strip(_midGame(), compact: true));
      expect(find.byType(TerritoryRow), findsNothing);
      expect(find.text(_english), findsOneWidget);
      // Too short a view for even the Small picture.
      await _pump(tester, _strip(_midGame(), viewHeight: 400));
      expect(find.byType(TerritoryRow), findsNothing);
      expect(find.text(_english), findsOneWidget);
    });

    testWidgets('the counts line shrinks rather than overflow a narrow strip', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _strip(_midGame(), width: 200));
      expect(find.text(_english), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a screen reader hears the counts, not the picture', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await _pump(tester, _strip(_midGame()));
      expect(find.bySemanticsLabel(_english), findsOneWidget);
      expect(
        find.ancestor(
          of: find.byType(TerritoryRow),
          matching: find.byType(ExcludeSemantics),
        ),
        findsWidgets,
      );
      semantics.dispose();
    });
  });
}
