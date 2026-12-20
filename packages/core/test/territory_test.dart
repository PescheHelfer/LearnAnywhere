import 'dart:math';

import 'package:learn_anywhere_core/core.dart';
import 'package:test/test.dart';

/// The question asked from unit [unit] in direction 1.
SessionItem q(int unit) =>
    SessionItem(unitIndex: unit, direction: QueryDirection.direction1);

/// Questions 1..[count].
List<SessionItem> questions(int count) => <SessionItem>[
  for (var unit = 1; unit <= count; unit += 1) q(unit),
];

const AttemptRating c = AttemptRating.correct;
const AttemptRating w = AttemptRating.wrong;
const AttemptRating n = AttemptRating.noCount;

/// Rates question [unit] [rating] on [state].
TerritoryState rate(TerritoryState state, int unit, AttemptRating rating) =>
    applyTerritory(state, RatedAttempt(question: q(unit), rating: rating));

/// Rates each (unit, rating) in order.
TerritoryState play(
  TerritoryState state,
  List<(int, AttemptRating)> ratings,
) {
  for (final (int unit, AttemptRating rating) in ratings) {
    state = rate(state, unit, rating);
  }
  return state;
}

/// Each territory's places.
List<int> places(TerritoryState state) => <int>[
  for (final TerritoryFigures figures in summarizeTerritory(state).territories)
    figures.places,
];

/// Each territory as (correct, wrong, open).
List<(int, int, int)> counts(TerritoryState state) => <(int, int, int)>[
  for (final TerritoryFigures figures in summarizeTerritory(state).territories)
    (figures.correct, figures.wrong, figures.open),
];

/// The totals as (claimed, advancing, contested, neutral).
(int, int, int, int) totals(TerritoryState state) {
  final TerritorySummary summary = summarizeTerritory(state);
  return (summary.claimed, summary.advancing, summary.contested, summary.neutral);
}

void main() {
  group('Territory layout at the start', () {
    final Map<int, List<int>> expected = <int, List<int>>{
      1: <int>[1],
      5: <int>[1, 1, 1, 1, 1],
      9: <int>[1, 1, 1, 1, 1, 1, 1, 1, 1],
      10: <int>[1, 1, 1, 1, 1, 1, 1, 1, 1, 1],
      23: <int>[3, 3, 3, 2, 2, 2, 2, 2, 2, 2],
      100: <int>[10, 10, 10, 10, 10, 10, 10, 10, 10, 10],
      250: <int>[25, 25, 25, 25, 25, 25, 25, 25, 25, 25],
    };
    expected.forEach((int askable, List<int> layout) {
      test('$askable askable questions give ${layout.length} territories '
          'of $layout places', () {
        final TerritoryState state = TerritoryState.start(questions(askable));
        expect(places(state), layout);
        // Every territory starts neutral, every place open.
        expect(totals(state), (0, 0, 0, layout.length));
        expect(counts(state), <(int, int, int)>[
          for (final int p in layout) (0, 0, p),
        ]);
      });
    });

    test('no askable questions give no territories', () {
      final TerritoryState state = TerritoryState.start(const <SessionItem>[]);
      expect(places(state), isEmpty);
      expect(totals(state), (0, 0, 0, 0));
    });

    test('territories are numbered from 1, left to right', () {
      final TerritorySummary summary = summarizeTerritory(
        TerritoryState.start(questions(3)),
      );
      expect(
        <int>[for (final TerritoryFigures f in summary.territories) f.number],
        <int>[1, 2, 3],
      );
    });

    test('a question listed twice is one question', () {
      final TerritoryState state = TerritoryState.start(<SessionItem>[
        q(1),
        q(2),
        q(1),
      ]);
      expect(places(state), <int>[1, 1]);
    });
  });

  group('Placing', () {
    test('questions take places in the order they are first rated, filling '
        'each territory before the next', () {
      // 23 questions: 3,3,3,2,... Rated in reverse order, the last ones take
      // the first territory.
      TerritoryState state = TerritoryState.start(questions(23));
      state = play(state, <(int, AttemptRating)>[(23, c), (22, c), (21, w)]);
      expect(counts(state).first, (2, 1, 0));
      expect(counts(state)[1], (0, 0, 3));
      state = rate(state, 5, c);
      expect(counts(state)[1], (1, 0, 2));
      expect(
        summarizeTerritory(state).territories.first.questions,
        <SessionItem>[q(23), q(22), q(21)],
      );
    });

    test('a no count places a question as open', () {
      TerritoryState state = TerritoryState.start(questions(4));
      state = rate(state, 3, n);
      expect(summarizeTerritory(state).territories.first.questions, <SessionItem>[
        q(3),
      ]);
      expect(counts(state).first, (0, 0, 1));
      // The next question goes to the second territory.
      state = rate(state, 1, c);
      expect(counts(state), <(int, int, int)>[
        (0, 0, 1),
        (1, 0, 0),
        (0, 0, 1),
        (0, 0, 1),
      ]);
    });

    test('a repeated question never takes a second place', () {
      TerritoryState state = TerritoryState.start(questions(4));
      state = play(state, <(int, AttemptRating)>[
        (2, c),
        (2, w),
        (2, c),
        (2, n),
        (2, w),
      ]);
      expect(counts(state), <(int, int, int)>[
        (0, 1, 0),
        (0, 0, 1),
        (0, 0, 1),
        (0, 0, 1),
      ]);
    });

    test('a question rated that was not askable at the start adds a place '
        'rather than take another\'s', () {
      // Five territories of one: a sixth question opens a sixth territory.
      TerritoryState state = TerritoryState.start(questions(5));
      state = rate(state, 9, c);
      expect(places(state), <int>[1, 1, 1, 1, 1, 1]);
      // It is placed like any other: in the first territory with room.
      expect(counts(state).first, (1, 0, 0));
      expect(counts(state).last, (0, 0, 1));
      // At ten territories the place joins the one with the fewest places.
      state = TerritoryState.start(questions(23));
      state = rate(state, 99, w);
      expect(places(state), <int>[3, 3, 3, 3, 2, 2, 2, 2, 2, 2]);
      expect(counts(state).first, (0, 1, 2));
    });
  });

  group('Question states', () {
    test('open becomes correct, and open becomes wrong', () {
      final TerritoryState start = TerritoryState.start(questions(1));
      expect(counts(rate(start, 1, c)), <(int, int, int)>[(1, 0, 0)]);
      expect(counts(rate(start, 1, w)), <(int, int, int)>[(0, 1, 0)]);
    });

    test('wrong becomes correct, and correct becomes wrong', () {
      final TerritoryState wrong = rate(TerritoryState.start(questions(1)), 1, w);
      final TerritoryState correct = rate(wrong, 1, c);
      expect(counts(correct), <(int, int, int)>[(1, 0, 0)]);
      expect(counts(rate(correct, 1, w)), <(int, int, int)>[(0, 1, 0)]);
    });

    test('a no count on a placed question returns the identical state', () {
      for (final AttemptRating first in <AttemptRating>[c, w, n]) {
        final TerritoryState placed = rate(
          TerritoryState.start(questions(2)),
          1,
          first,
        );
        expect(identical(rate(placed, 1, n), placed), isTrue, reason: '$first');
      }
    });

    test('3 correct, 2 wrong and 3 open become 4, 1 and 3 when a wrong one '
        'is answered correctly', () {
      // 80 questions: ten territories of eight.
      TerritoryState state = TerritoryState.start(questions(80));
      state = play(state, <(int, AttemptRating)>[
        (1, c),
        (2, w),
        (3, c),
        (4, w),
        (5, c),
      ]);
      expect(places(state).first, 8);
      expect(counts(state).first, (3, 2, 3));
      state = rate(state, 4, c);
      expect(counts(state).first, (4, 1, 3));
    });
  });

  group('Territory states', () {
    TerritoryStatus statusAfter(int places, List<(int, AttemptRating)> ratings) {
      // [places] territories of one would not do: 10 * places questions give
      // ten territories of [places].
      final TerritoryState state = play(
        TerritoryState.start(questions(10 * places)),
        ratings,
      );
      return summarizeTerritory(state).territories.first.status;
    }

    test('all open is neutral', () {
      expect(statusAfter(3, const <(int, AttemptRating)>[]), TerritoryStatus.neutral);
      expect(
        statusAfter(3, <(int, AttemptRating)>[(1, n), (2, n), (3, n)]),
        TerritoryStatus.neutral,
      );
    });

    test('all correct is claimed', () {
      expect(
        statusAfter(3, <(int, AttemptRating)>[(1, c), (2, c), (3, c)]),
        TerritoryStatus.claimed,
      );
    });

    test('7 of 8 correct and the last open is advancing', () {
      expect(
        statusAfter(8, <(int, AttemptRating)>[
          for (var unit = 1; unit <= 7; unit += 1) (unit, c),
        ]),
        TerritoryStatus.advancing,
      );
      // Rated no count, still open: still advancing.
      expect(
        statusAfter(8, <(int, AttemptRating)>[
          for (var unit = 1; unit <= 7; unit += 1) (unit, c),
          (8, n),
        ]),
        TerritoryStatus.advancing,
      );
    });

    test('any wrong is contested, before claimed and advancing', () {
      expect(
        statusAfter(3, <(int, AttemptRating)>[(1, c), (2, c), (3, w)]),
        TerritoryStatus.contested,
      );
      expect(statusAfter(3, <(int, AttemptRating)>[(1, w)]), TerritoryStatus.contested);
    });

    test('all wrong is contested, never lost', () {
      expect(
        statusAfter(3, <(int, AttemptRating)>[(1, w), (2, w), (3, w)]),
        TerritoryStatus.contested,
      );
    });

    test('the totals count territories by state', () {
      // Ten territories of two.
      final TerritoryState state = play(
        TerritoryState.start(questions(20)),
        <(int, AttemptRating)>[
          (1, c), (2, c), //
          (3, c), (4, w), //
          (5, c), (6, n), //
          (7, n), (8, w), //
        ],
      );
      // Territories: [1,2] claimed, [3,4] contested, [5,6] advancing,
      // [7,8] contested, the other six neutral.
      expect(totals(state), (1, 1, 2, 6));
    });
  });

  group('The last change and the last touch', () {
    test('a fresh board has neither', () {
      final TerritoryState state = TerritoryState.start(questions(3));
      expect(state.lastChange, isNull);
      expect(state.lastTouch, isNull);
    });

    test('a rating that changes counts names its territory and moves the '
        'change counter', () {
      TerritoryState state = TerritoryState.start(questions(3));
      state = rate(state, 2, c);
      expect(state.lastChange?.territory, 0);
      expect(state.lastChange?.rating, c);
      final int first = state.lastChange!.counter;

      state = rate(state, 3, w);
      expect(state.lastChange?.territory, 1);
      expect(state.lastChange?.rating, w);
      expect(state.lastChange!.counter, isNot(first));

      // Back on the first territory, wrong this time.
      final int second = state.lastChange!.counter;
      state = rate(state, 2, w);
      expect(state.lastChange?.territory, 0);
      expect(state.lastChange?.rating, w);
      expect(state.lastChange!.counter, isNot(second));
    });

    test('a no count records no change and no touch, even when it places', () {
      TerritoryState state = rate(TerritoryState.start(questions(3)), 1, c);
      final TerritoryMark? change = state.lastChange;
      state = rate(state, 2, n);
      expect(state.lastChange, same(change));
      expect(state.lastTouch, isNull);
    });

    test('a repeated correct changes nothing and touches its territory', () {
      TerritoryState state = rate(TerritoryState.start(questions(3)), 1, c);
      final TerritoryMark? change = state.lastChange;
      state = rate(state, 1, c);
      expect(state.lastChange, same(change));
      expect(state.lastTouch?.territory, 0);
      expect(state.lastTouch?.rating, c);
      final int first = state.lastTouch!.counter;
      state = rate(state, 1, c);
      expect(state.lastTouch!.counter, isNot(first));
      expect(state.lastChange, same(change));
    });

    test('a repeated wrong touches too; a no count touches nothing', () {
      TerritoryState state = rate(TerritoryState.start(questions(3)), 2, w);
      state = rate(state, 2, w);
      expect(state.lastTouch?.territory, 0);
      expect(state.lastTouch?.rating, w);
      final TerritoryMark? touch = state.lastTouch;
      expect(identical(rate(state, 2, n), state), isTrue);
      expect(rate(state, 2, n).lastTouch, same(touch));
    });

    test('a first correct of an open placed question is a change', () {
      TerritoryState state = rate(TerritoryState.start(questions(3)), 1, n);
      expect(state.lastChange, isNull);
      state = rate(state, 1, c);
      expect(state.lastChange?.territory, 0);
    });
  });

  test('a long random game keeps every territory within its places and the '
      'totals adding up', () {
    final Random random = Random(17);
    TerritoryState state = TerritoryState.start(questions(250));
    for (var i = 0; i < 1000; i += 1) {
      state = rate(
        state,
        1 + random.nextInt(260),
        AttemptRating.values[random.nextInt(AttemptRating.values.length)],
      );
      final TerritorySummary summary = summarizeTerritory(state);
      expect(summary.territories.length, lessThanOrEqualTo(10));
      int open = 0;
      for (final TerritoryFigures f in summary.territories) {
        expect(f.questions.length, lessThanOrEqualTo(f.places));
        expect(f.correct + f.wrong + f.open, f.places);
        open += f.places - f.questions.length;
      }
      // Free places equal the questions still waiting for one.
      expect(open, state.pending.length);
      expect(
        summary.claimed + summary.advancing + summary.contested + summary.neutral,
        summary.territories.length,
      );
    }
  });
}
