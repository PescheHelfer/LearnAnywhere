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
  Locale locale = const Locale('en'),
  double shortBelow = 420,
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
          // A short view keeps the strip compact: these tests read its line.
          child: TugOfWarStrip(
            state: state,
            viewHeight: 300,
            shortBelow: shortBelow,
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

void main() {
  group('the compact Tug of War strip', () {
    testWidgets('reads the long form when there is room', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _strip(_midGame, width: 800));
      expect(
        find.text('Round 3 · 5/10 · Won 2 · Lost 1 · Drawn 0'),
        findsOneWidget,
      );
      expect(find.byType(Icon), findsNothing);
    });

    testWidgets('the breakpoint is measured on the strip, not inside it', (
      WidgetTester tester,
    ) async {
      // The test font draws every glyph a full em wide, so the long line
      // needs about 500 px here, and the gauge before it about 115 more: the
      // breakpoint is moved out of their way.
      await _pump(tester, _strip(_midGame, width: 720, shortBelow: 600));
      expect(
        find.text('Round 3 · 5/10 · Won 2 · Lost 1 · Drawn 0'),
        findsOneWidget,
      );
      await _pump(tester, _strip(_midGame, width: 599, shortBelow: 600));
      expect(find.text('R3 · 5/10'), findsOneWidget);
    });

    testWidgets('starts with a gauge of the rope, which a screen reader '
        'skips', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await _pump(tester, _strip(_midGame, width: 800));
      final Finder gauge = find.byKey(const Key('tugOfWarGauge'));
      expect(gauge, findsOneWidget);
      // One dot a step from win line to win line, nine for a win line of 4.
      final Size size = tester.getSize(gauge);
      expect(size.width / size.height, closeTo(0.75 * 9, 0.001));
      expect(
        find.ancestor(of: gauge, matching: find.byType(ExcludeSemantics)),
        findsWidgets,
      );
      expect(
        find.bySemanticsLabel('Round 3 · 5/10 · Won 2 · Lost 1 · Drawn 0'),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('reads the long form in German', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1000, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await _pump(tester, _strip(_midGame, width: 900, locale: const Locale('de')));
      expect(
        find.text(
          'Runde 3 · 5/10 · Gewonnen 2 · Verloren 1 · Unentschieden 0',
        ),
        findsOneWidget,
      );
    });

    testWidgets('under 420 px reads the short form with labelled icons', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await _pump(tester, _strip(_midGame, width: 400));
      expect(find.text('R3 · 5/10'), findsOneWidget);
      expect(find.textContaining('Won'), findsNothing);
      expect(<IconData?>[
        for (final Icon icon in tester.widgetList<Icon>(find.byType(Icon)))
          icon.icon,
      ], <IconData>[Icons.emoji_events, Icons.close, Icons.drag_handle]);
      expect(find.bySemanticsLabel('Won 2'), findsOneWidget);
      expect(find.bySemanticsLabel('Lost 1'), findsOneWidget);
      expect(find.bySemanticsLabel('Drawn 0'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('labels the icons in German', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await _pump(
        tester,
        _strip(_midGame, width: 400, locale: const Locale('de')),
      );
      expect(find.text('R3 · 5/10'), findsOneWidget);
      expect(find.bySemanticsLabel('Gewonnen 2'), findsOneWidget);
      expect(find.bySemanticsLabel('Verloren 1'), findsOneWidget);
      expect(find.bySemanticsLabel('Unentschieden 0'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('does not overflow at 360 px, even with big numbers', (
      WidgetTester tester,
    ) async {
      const TugOfWarState late = TugOfWarState(
        rope: -2,
        roundTrail: <bool>[false, false, true, false, false, true, false, true, false],
        round: 1234,
        won: 512,
        lost: 498,
        drawn: 223,
      );
      for (final Locale locale in const <Locale>[Locale('en'), Locale('de')]) {
        await _pump(tester, _strip(late, width: 360, locale: locale));
        expect(tester.takeException(), isNull);
        expect(find.text('R1234 · 9/10'), findsOneWidget);
      }
    });
  });
}
