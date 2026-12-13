import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learn_anywhere_core/core.dart';
import 'package:learn_anywhere_ui_kit/learn_anywhere_ui_kit.dart';

/// The state after each of [ratings], from a new game.
TugOfWarState _after(List<bool> ratings) {
  TugOfWarState state = TugOfWarState.start();
  for (final bool correct in ratings) {
    state = applyTugOfWar(
      state,
      RatedAttempt(
        question: SessionItem(unitIndex: 0, direction: QueryDirection.direction1),
        rating: correct ? AttemptRating.correct : AttemptRating.wrong,
      ),
    );
  }
  return state;
}

Widget _strip(
  TugOfWarState state, {
  bool animate = true,
  bool compact = false,
  bool disableAnimations = false,
  double viewHeight = 800,
}) {
  return MaterialApp(
    theme: LearnAnywhereTheme.light(),
    localizationsDelegates: LearnAnywhereLocalizations.localizationsDelegates,
    supportedLocales: LearnAnywhereLocalizations.supportedLocales,
    home: Builder(
      builder: (BuildContext context) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(disableAnimations: disableAnimations),
        child: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 800,
              // 800 is tall enough for the picture.
              child: TugOfWarStrip(
                state: state,
                viewHeight: viewHeight,
                animate: animate,
                compact: compact,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Shows [app] and waits for it to load: its first frame is empty while the
/// localizations load.
Future<void> _mount(WidgetTester tester, Widget app) async {
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
}

/// Where the picture draws the rope right now.
double _shown(WidgetTester tester) =>
    tester.widget<TugOfWarPicture>(find.byType(TugOfWarPicture)).position;

/// Runs the rest of a segment that is half way, and a frame more: a
/// ticker's clock starts at its first frame, not at the state change.
Future<void> _finishSegment(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pump();
}

/// Pumps [ms] milliseconds of 16 ms frames, as a running app would.
Future<void> _frames(WidgetTester tester, int ms) async {
  for (int elapsed = 0; elapsed < ms; elapsed += 16) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

/// Nothing is left to run: no ticker and no frame on order.
void _expectIdle(WidgetTester tester) {
  expect(tester.binding.transientCallbackCount, 0);
  expect(tester.binding.hasScheduledFrame, isFalse);
}

void main() {
  setUp(() {
    final TestWidgetsFlutterBinding binding =
        TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first.physicalSize = const Size(
      1600,
      1000,
    );
    binding.platformDispatcher.views.first.devicePixelRatio = 1.0;
  });
  tearDown(() {
    final TestWidgetsFlutterBinding binding =
        TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first.resetPhysicalSize();
    binding.platformDispatcher.views.first.resetDevicePixelRatio();
  });

  group('with animation on', () {
    testWidgets('a new state slides the rope there in 350 ms, then rests', (
      WidgetTester tester,
    ) async {
      await _mount(tester, _strip(_after(<bool>[true])));
      expect(_shown(tester), 1);

      await tester.pumpWidget(_strip(_after(<bool>[true, true])));
      expect(_shown(tester), 1);
      // The readout is the new state at once: only the picture moves.
      expect(
        find.byTooltip(RegExp(r'^2 of 10 ratings this round')),
        findsOneWidget,
      );
      await tester.pump(const Duration(milliseconds: 175));
      expect(_shown(tester), inExclusiveRange(1, 2));
      await _finishSegment(tester);
      expect(_shown(tester), 2);
      _expectIdle(tester);
    });

    testWidgets('a state handed over mid-segment heads straight for it', (
      WidgetTester tester,
    ) async {
      await _mount(tester, _strip(_after(<bool>[true])));
      await tester.pumpWidget(_strip(_after(<bool>[true, true])));
      await tester.pump(const Duration(milliseconds: 175));
      final double halfWay = _shown(tester);
      expect(halfWay, inExclusiveRange(1, 2));

      // A fast Continue: wrong, so the rope is on its way back to 1.
      await tester.pumpWidget(_strip(_after(<bool>[true, true, false])));
      final List<double> seen = <double>[_shown(tester)];
      for (int frame = 0; frame < 24; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        seen.add(_shown(tester));
      }
      // It never went on to 2, and it took one segment, not two.
      expect(seen.reduce(math.max), halfWay);
      expect(seen.last, 1);
      await tester.pump();
      _expectIdle(tester);
    });

    testWidgets('a round end moves to the line, celebrates there, then goes '
        'back to the middle', (WidgetTester tester) async {
      await _mount(tester, _strip(_after(<bool>[true, true, true])));
      // The fourth correct wins the round at +4; the state is back at 0.
      await tester.pumpWidget(_strip(_after(<bool>[true, true, true, true])));
      expect(find.textContaining('Won 1'), findsOneWidget);
      await _frames(tester, 176);
      expect(_shown(tester), inExclusiveRange(3, 4));
      // A quarter into the celebration: the top of the first jump.
      await _frames(tester, 272);
      final TugOfWarPicture celebrating = tester.widget<TugOfWarPicture>(
        find.byType(TugOfWarPicture),
      );
      expect(celebrating.position, 4);
      expect(celebrating.celebrating, TugOfWarResult.won);
      expect(celebrating.hop, greaterThan(0.5));
      // Half way back to the middle.
      await _frames(tester, 352);
      expect(_shown(tester), inExclusiveRange(0, 4));
      expect(
        tester
            .widget<TugOfWarPicture>(find.byType(TugOfWarPicture))
            .celebrating,
        isNull,
      );
      // Each segment starts on the frame after the last one ends.
      await _frames(tester, 320);
      expect(_shown(tester), 0);
      _expectIdle(tester);
    });
  });

  group('the picture snaps to each state', () {
    for (final (String name, bool animate, bool disableAnimations)
        in <(String, bool, bool)>[
          ('with Animate games off', false, false),
          ('when the platform asks for less motion', true, true),
        ]) {
      testWidgets(name, (WidgetTester tester) async {
        Widget strip(TugOfWarState state) => _strip(
          state,
          animate: animate,
          disableAnimations: disableAnimations,
        );
        await _mount(tester, strip(_after(<bool>[true])));
        await tester.pumpWidget(strip(_after(<bool>[true, true])));
        expect(_shown(tester), 2);
        _expectIdle(tester);
        // A round end shows the new round at once, with nobody celebrating.
        await tester.pumpWidget(strip(_after(<bool>[true, true, true, true])));
        expect(_shown(tester), 0);
        expect(
          tester
              .widget<TugOfWarPicture>(find.byType(TugOfWarPicture))
              .celebrating,
          isNull,
        );
        _expectIdle(tester);
      });
    }

    testWidgets('when Animate games is turned off mid-segment', (
      WidgetTester tester,
    ) async {
      await _mount(tester, _strip(_after(<bool>[true])));
      await tester.pumpWidget(_strip(_after(<bool>[true, true])));
      await tester.pump(const Duration(milliseconds: 100));
      expect(_shown(tester), inExclusiveRange(1, 2));
      await tester.pumpWidget(_strip(_after(<bool>[true, true]), animate: false));
      expect(_shown(tester), 2);
      expect(tester.binding.transientCallbackCount, 0);
      // The frame the ticker had already asked for still comes, once.
      await tester.pump();
      _expectIdle(tester);
    });
  });

  testWidgets('Compact game strip shows the one line where the picture would '
      'fit', (WidgetTester tester) async {
    final TugOfWarState state = _after(<bool>[true]);
    await _mount(tester, _strip(state));
    expect(find.byType(TugOfWarPicture), findsOneWidget);
    expect(find.byType(TugOfWarRoundMarks), findsOneWidget);

    await tester.pumpWidget(_strip(state, compact: true));
    expect(find.byType(TugOfWarPicture), findsNothing);
    expect(find.byType(TugOfWarRoundMarks), findsNothing);
    expect(
      find.text('Round 1 · 1/10 · Won 0 · Lost 0 · Drawn 0'),
      findsOneWidget,
    );
    // Nothing runs for a picture nobody sees.
    await tester.pumpWidget(_strip(_after(<bool>[true, true]), compact: true));
    _expectIdle(tester);
  });

  testWidgets('a strip compact by itself, in a short view, runs nothing '
      'either', (WidgetTester tester) async {
    await _mount(tester, _strip(_after(<bool>[true]), viewHeight: 300));
    expect(find.byType(TugOfWarPicture), findsNothing);
    await tester.pumpWidget(
      _strip(_after(<bool>[true, true]), viewHeight: 300),
    );
    _expectIdle(tester);
  });
}
