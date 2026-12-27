import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learn_anywhere_core/core.dart';
import 'package:learn_anywhere_ui_kit/learn_anywhere_ui_kit.dart';

SessionItem _q(int unit) =>
    SessionItem(unitIndex: unit, direction: QueryDirection.direction1);

/// A board of four one-place territories, `q1` to `q4` in order.
final TerritoryState _board = TerritoryState.start(<SessionItem>[
  for (var unit = 1; unit <= 4; unit += 1) _q(unit),
]);

/// [state] after rating [unit] [rating].
TerritoryState _rate(TerritoryState state, int unit, AttemptRating rating) =>
    applyTerritory(state, RatedAttempt(question: _q(unit), rating: rating));

const AttemptRating _correct = AttemptRating.correct;
const AttemptRating _wrong = AttemptRating.wrong;

Widget _strip(
  TerritoryState state, {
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
              child: TerritoryStrip(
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

TerritoryRow _row(WidgetTester tester) =>
    tester.widget<TerritoryRow>(find.byType(TerritoryRow));

/// The height of the row at Small, the strip's size here.
const double _height = 28;

/// Territory [index] as the row draws it right now.
TerritoryZones _shown(WidgetTester tester, int index) =>
    _row(tester).zonesAt(_height)[index];

/// How the row lights territories up right now.
TerritoryGlow? _glow(WidgetTester tester) => _row(tester).glow;

/// Pumps [ms] milliseconds of 16 ms frames, as a running app would.
Future<void> _frames(WidgetTester tester, int ms) async {
  for (var elapsed = 0; elapsed < ms; elapsed += 16) {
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
    testWidgets('a new last change moves the fill there in one 350 ms '
        'segment, then rests', (WidgetTester tester) async {
      await _mount(tester, _strip(_board));
      // A neutral territory: all gray.
      final TerritoryZones before = _shown(tester, 0);
      expect(before.top, 0);

      await tester.pumpWidget(_strip(_rate(_board, 1, _correct)));
      // The readout is the new state at once: only the row moves.
      expect(find.textContaining('Claimed 1'), findsOneWidget);
      expect(_shown(tester, 0), before);
      await _frames(tester, 176);
      final double halfWay = _shown(tester, 0).top;
      expect(halfWay, greaterThan(0));
      expect(halfWay, lessThan(_shown(tester, 0).bottom));
      expect(tester.binding.transientCallbackCount, 1);
      // Still on its way 336 ms after the state's frame, there at 352.
      await _frames(tester, 160);
      expect(tester.binding.transientCallbackCount, 1);
      expect(_shown(tester, 0).top, lessThan(_shown(tester, 0).bottom));
      await tester.pump(const Duration(milliseconds: 16));
      // Claimed: all green.
      expect(_shown(tester, 0).top, moreOrLessEquals(_shown(tester, 0).bottom));
      expect(_shown(tester, 0).top, greaterThan(halfWay));
      expect(_glow(tester), isNull);
      _expectIdle(tester);
      // The other territories never moved.
      expect(_shown(tester, 1).top, 0);
    });

    for (final (AttemptRating rating, String colour)
        in <(AttemptRating, String)>[(_correct, 'green'), (_wrong, 'red')]) {
      testWidgets('a ${rating.name} lights the outline up $colour, rising '
          'over the first 15 % and fading over the rest', (
        WidgetTester tester,
      ) async {
        final LearnAnywhereGamePalette palette = LearnAnywhereGamePalette.of(
          LearnAnywhereTheme.light(),
        );
        final Color expected = rating == _correct
            ? palette.learner
            : palette.opponent;
        await _mount(tester, _strip(_rate(_board, 1, _correct)));
        await tester.pumpWidget(
          _strip(_rate(_rate(_board, 1, _correct), 2, rating)),
        );
        final List<double> strengths = <double>[];
        for (var frame = 0; frame < 21; frame += 1) {
          await tester.pump(const Duration(milliseconds: 16));
          final TerritoryGlow? glow = _glow(tester);
          expect(glow?.territory, 1);
          expect(glow?.rating, rating);
          strengths.add(glow?.strength ?? 0);
          if (frame == 2) {
            // About 15 % in: near full strength, and drawn thicker than the
            // 1.5 px outline in the rating's colour.
            expect(
              find.descendant(
                of: find.byType(TerritoryRow),
                matching: find.byType(CustomPaint),
              ),
              paints..something((Symbol method, List<dynamic> arguments) {
                if (method != #drawPath) {
                  return false;
                }
                final Paint paint = arguments[1] as Paint;
                // Paint keeps 8 bits a channel: compare the colour so.
                return paint.strokeWidth > 3 &&
                    paint.color.toARGB32() & 0xFFFFFF ==
                        expected.toARGB32() & 0xFFFFFF;
              }),
            );
          }
        }
        // Rises to the peak in the first 15 % (52 ms), fades over the rest.
        final int peak = strengths.indexOf(
          strengths.reduce((double a, double b) => a > b ? a : b),
        );
        expect(peak, lessThanOrEqualTo(3));
        expect(strengths[peak], greaterThan(0.8));
        expect(strengths[0], lessThan(strengths[peak]));
        expect(strengths.last, lessThan(0.1));
        // 350 ms after the first frame: done.
        await tester.pump(const Duration(milliseconds: 16));
        expect(_glow(tester), isNull);
        _expectIdle(tester);
      });
    }

    testWidgets('a new last touch pulses its territory at half strength and '
        'moves nothing', (WidgetTester tester) async {
      final TerritoryState rated = _rate(_board, 1, _correct);
      await _mount(tester, _strip(rated));
      final TerritoryZones before = _shown(tester, 0);
      // A repeated correct: no count changes, a new last touch.
      final TerritoryState again = _rate(rated, 1, _correct);
      expect(again.lastTouch, isNotNull);
      await tester.pumpWidget(_strip(again));
      double strongest = 0;
      for (var frame = 0; frame < 21; frame += 1) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(_glow(tester)?.territory, 0);
        expect(_glow(tester)?.rating, _correct);
        expect(_shown(tester, 0), before);
        strongest = (_glow(tester)?.strength ?? 0) > strongest
            ? _glow(tester)!.strength
            : strongest;
      }
      expect(strongest, inInclusiveRange(0.4, 0.5));
      await tester.pump(const Duration(milliseconds: 16));
      expect(_glow(tester), isNull);
      _expectIdle(tester);
    });

    testWidgets('a no count gives nothing, placed or not', (
      WidgetTester tester,
    ) async {
      final TerritoryState rated = _rate(_board, 1, _correct);
      await _mount(tester, _strip(rated));
      // Places q2, open: no count changes, no mark.
      final TerritoryState placed = _rate(rated, 2, AttemptRating.noCount);
      await tester.pumpWidget(_strip(placed));
      expect(_glow(tester), isNull);
      _expectIdle(tester);
      // On a placed question: the identical state.
      await tester.pumpWidget(_strip(_rate(placed, 1, AttemptRating.noCount)));
      expect(_glow(tester), isNull);
      _expectIdle(tester);
    });

    testWidgets('a state handed over mid-segment heads straight for it', (
      WidgetTester tester,
    ) async {
      final TerritoryState right = _rate(_board, 1, _correct);
      await _mount(tester, _strip(_board));
      await tester.pumpWidget(_strip(right));
      await _frames(tester, 176);
      final TerritoryZones halfWay = _shown(tester, 0);
      expect(halfWay.top, greaterThan(0));

      // A fast Continue: q1 again, wrong now, so the green heads back up
      // while the red rises from the bottom.
      await tester.pumpWidget(_strip(_rate(right, 1, _wrong)));
      expect(_shown(tester, 0), halfWay);
      expect(_glow(tester)?.rating, _wrong);
      final List<double> tops = <double>[];
      for (var frame = 0; frame < 23; frame += 1) {
        await tester.pump(const Duration(milliseconds: 16));
        tops.add(_shown(tester, 0).top);
      }
      // It never went on to all green, and it took one segment, not two.
      expect(
        tops.reduce((double a, double b) => a > b ? a : b),
        lessThanOrEqualTo(halfWay.top),
      );
      expect(_shown(tester, 0).top, 0);
      expect(_shown(tester, 0).bottom, 0);
      await tester.pump();
      _expectIdle(tester);
    });
  });

  group('on a board that shows mastery', () {
    /// [_board] telling mastery, with [mastered] mastered.
    TerritoryState told(TerritoryState state, List<int> mastered) =>
        followTerritoryMastered(state, <SessionItem>[
          for (final int unit in mastered) _q(unit),
        ]);

    testWidgets('the rating that masters moves straight to mastered in one '
        'segment, with the full green glow', (WidgetTester tester) async {
      final TerritoryState start = told(_board, const <int>[]);
      await _mount(tester, _strip(start));
      // The rating and the draw that masters it land as one state.
      await tester.pumpWidget(
        _strip(told(_rate(start, 1, _correct), <int>[1])),
      );
      expect(_shown(tester, 0).mastered, 0);
      await _frames(tester, 48);
      expect(_glow(tester)?.rating, _correct);
      expect(_glow(tester)!.strength, greaterThan(0.5));
      await _frames(tester, 128);
      final TerritoryZones halfWay = _shown(tester, 0);
      expect(halfWay.mastered, greaterThan(0));
      // Straight to green: no blue on the way.
      expect(halfWay.top, moreOrLessEquals(halfWay.mastered));
      await _frames(tester, 192);
      await tester.pump();
      expect(_shown(tester, 0).mastered, moreOrLessEquals(_height - 1.5));
      _expectIdle(tester);
    });

    testWidgets('a repeated correct that masters lights up fully too, not as '
        'a touch', (WidgetTester tester) async {
      final TerritoryState blue = told(
        _rate(told(_board, const <int>[]), 1, _correct),
        const <int>[],
      );
      await _mount(tester, _strip(blue));
      expect(_shown(tester, 0).top, moreOrLessEquals(_height - 1.5));
      expect(_shown(tester, 0).mastered, 0);
      await tester.pumpWidget(_strip(told(_rate(blue, 1, _correct), <int>[1])));
      await _frames(tester, 48);
      expect(_glow(tester)!.strength, greaterThan(0.5));
      await _frames(tester, 336);
      await tester.pump();
      expect(_shown(tester, 0).mastered, moreOrLessEquals(_height - 1.5));
      _expectIdle(tester);
    });

    testWidgets('a mastered set that changes with no rating snaps', (
      WidgetTester tester,
    ) async {
      final TerritoryState blue = told(
        _rate(told(_board, const <int>[]), 1, _correct),
        const <int>[],
      );
      await _mount(tester, _strip(blue));
      await tester.pumpWidget(_strip(told(blue, <int>[1])));
      expect(_shown(tester, 0).mastered, moreOrLessEquals(_height - 1.5));
      expect(_glow(tester), isNull);
      _expectIdle(tester);
    });

    testWidgets('a mastered change beside another territory\'s rating snaps, '
        'while the rated territory moves', (WidgetTester tester) async {
      final TerritoryState blue = told(
        _rate(told(_board, const <int>[]), 1, _correct),
        const <int>[],
      );
      await _mount(tester, _strip(blue));
      await tester.pumpWidget(_strip(told(_rate(blue, 2, _wrong), <int>[1])));
      await tester.pump(const Duration(milliseconds: 16));
      expect(_shown(tester, 0).mastered, moreOrLessEquals(_height - 1.5));
      expect(_glow(tester)?.territory, 1);
      await _frames(tester, 160);
      // q2 on its way to all red.
      expect(_shown(tester, 1).bottom, greaterThan(0));
      expect(_shown(tester, 1).bottom, lessThan(_height - 1.5));
      await _frames(tester, 192);
      await tester.pump();
      _expectIdle(tester);
    });

    testWidgets('a fast Continue onto another territory lets the first one '
        'finish its way', (WidgetTester tester) async {
      await _mount(tester, _strip(_board));
      await tester.pumpWidget(_strip(_rate(_board, 1, _correct)));
      await _frames(tester, 176);
      final TerritoryZones halfWay = _shown(tester, 0);
      expect(halfWay.top, greaterThan(0));
      await tester.pumpWidget(
        _strip(_rate(_rate(_board, 1, _correct), 2, _wrong)),
      );
      // Territory 1 goes on from where it was, not snapping to the end.
      expect(_shown(tester, 0), halfWay);
      expect(_glow(tester)?.territory, 1);
    });
  });

  group('the row snaps to each state', () {
    for (final (String name, bool animate, bool disableAnimations)
        in <(String, bool, bool)>[
          ('with Animate games off', false, false),
          ('when the platform asks for less motion', true, true),
        ]) {
      testWidgets(name, (WidgetTester tester) async {
        Widget strip(TerritoryState state) => _strip(
          state,
          animate: animate,
          disableAnimations: disableAnimations,
        );
        await _mount(tester, strip(_board));
        final TerritoryState right = _rate(_board, 1, _correct);
        await tester.pumpWidget(strip(right));
        expect(_shown(tester, 0).top, moreOrLessEquals(_height - 1.5));
        expect(_glow(tester), isNull);
        _expectIdle(tester);
        // No pulse either.
        await tester.pumpWidget(strip(_rate(right, 1, _correct)));
        expect(_glow(tester), isNull);
        _expectIdle(tester);
      });
    }

    testWidgets('when Animate games is turned off mid-segment', (
      WidgetTester tester,
    ) async {
      final TerritoryState right = _rate(_board, 1, _correct);
      await _mount(tester, _strip(_board));
      await tester.pumpWidget(_strip(right));
      await _frames(tester, 96);
      expect(_glow(tester), isNotNull);
      await tester.pumpWidget(_strip(right, animate: false));
      expect(_shown(tester, 0).top, moreOrLessEquals(_height - 1.5));
      expect(_glow(tester), isNull);
      expect(tester.binding.transientCallbackCount, 0);
      // The frame the ticker had already asked for still comes, once.
      await tester.pump();
      _expectIdle(tester);
    });

    testWidgets('when the askable questions change the board', (
      WidgetTester tester,
    ) async {
      final TerritoryState right = _rate(_board, 1, _correct);
      await _mount(tester, _strip(right));
      // A newcomer opens a fifth territory; the marks stay as they were.
      final TerritoryState grown = TerritoryState(
        territories: <Territory>[...right.territories, Territory(places: 1)],
        pending: <SessionItem>{...right.pending, _q(5)},
        lastChange: right.lastChange,
        lastTouch: right.lastTouch,
      );
      await tester.pumpWidget(_strip(grown));
      expect(_row(tester).summary.territories, hasLength(5));
      expect(_glow(tester), isNull);
      _expectIdle(tester);

      // A pending drop-out gives a place back mid-segment: the segment stops
      // and the row shows the new board at once.
      final TerritoryState wrong = _rate(grown, 2, _wrong);
      await tester.pumpWidget(_strip(wrong));
      await _frames(tester, 96);
      expect(_glow(tester), isNotNull);
      final TerritoryState shrunk = TerritoryState(
        territories: <Territory>[...wrong.territories.take(4)],
        pending: wrong.pending.difference(<SessionItem>{_q(5)}),
        lastChange: wrong.lastChange,
        lastTouch: wrong.lastTouch,
      );
      await tester.pumpWidget(_strip(shrunk));
      expect(_row(tester).summary.territories, hasLength(4));
      expect(_glow(tester), isNull);
      // q2 is wrong: all red, at once.
      expect(_shown(tester, 1).top, 0);
      expect(_shown(tester, 1).bottom, 0);
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pump();
      _expectIdle(tester);
    });

    testWidgets('when the first draw lays the board out from an empty one', (
      WidgetTester tester,
    ) async {
      await _mount(tester, _strip(TerritoryState(territories: <Territory>[])));
      await tester.pumpWidget(_strip(_board));
      expect(_row(tester).summary.territories, hasLength(4));
      expect(_glow(tester), isNull);
      _expectIdle(tester);
    });

    testWidgets('a mark that came back after its territory left is new, '
        'whatever its counter', (WidgetTester tester) async {
      // Counter 1 on territory 0 ...
      final TerritoryState right = _rate(_board, 1, _correct);
      await _mount(tester, _strip(right));
      // ... gone with its territory (a units change in a break) ...
      final TerritoryState removed = TerritoryState(
        territories: <Territory>[...right.territories.skip(1)],
        pending: right.pending,
      );
      await tester.pumpWidget(_strip(removed));
      expect(_glow(tester), isNull);
      _expectIdle(tester);
      // ... and the next rating's mark restarts at 1.
      final TerritoryState next = _rate(removed, 2, _wrong);
      expect(next.lastChange?.counter, 1);
      await tester.pumpWidget(_strip(next));
      await tester.pump(const Duration(milliseconds: 16));
      expect(_glow(tester)?.territory, 0);
      expect(_glow(tester)?.rating, _wrong);
    });

    testWidgets('a rating that comes with an askable change lights up, while '
        'the board itself snaps', (WidgetTester tester) async {
      await _mount(tester, _strip(_board));
      // q1 rated correct and, at the same draw, a newcomer's territory.
      final TerritoryState right = _rate(_board, 1, _correct);
      final TerritoryState both = TerritoryState(
        territories: <Territory>[...right.territories, Territory(places: 1)],
        pending: <SessionItem>{...right.pending, _q(5)},
        lastChange: right.lastChange,
        lastTouch: right.lastTouch,
      );
      await tester.pumpWidget(_strip(both));
      await tester.pump(const Duration(milliseconds: 16));
      expect(_shown(tester, 0).top, moreOrLessEquals(_height - 1.5));
      expect(_glow(tester)?.territory, 0);
      await _frames(tester, 352);
      await tester.pump();
      _expectIdle(tester);
    });
  });

  testWidgets('Compact game strip runs nothing for a row nobody sees', (
    WidgetTester tester,
  ) async {
    await _mount(tester, _strip(_board, compact: true));
    expect(find.byType(TerritoryRow), findsNothing);
    await tester.pumpWidget(_strip(_rate(_board, 1, _correct), compact: true));
    _expectIdle(tester);
  });

  testWidgets('a strip compact by itself, in a short view, runs nothing '
      'either', (WidgetTester tester) async {
    await _mount(tester, _strip(_board, viewHeight: 300));
    expect(find.byType(TerritoryRow), findsNothing);
    await tester.pumpWidget(
      _strip(_rate(_board, 1, _correct), viewHeight: 300),
    );
    _expectIdle(tester);
  });
}
