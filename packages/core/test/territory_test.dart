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

  group('Mastered questions', () {
    /// Each territory as (mastered, correct, wrong, open).
    List<(int, int, int, int)> zones(TerritoryState state) =>
        <(int, int, int, int)>[
          for (final TerritoryFigures f in summarizeTerritory(
            state,
          ).territories)
            (f.mastered, f.correct, f.wrong, f.open),
        ];

    test('a correct question moves to mastered and back with the set; a '
        'wrong or open one never does', () {
      // One territory of three: correct, wrong, open (no count).
      TerritoryState state = play(
        TerritoryState.start(questions(3)),
        <(int, AttemptRating)>[(1, c), (2, w), (3, n)],
      );
      state = followTerritoryMastered(state, questions(3));
      expect(zones(state), <(int, int, int, int)>[
        (1, 0, 0, 0),
        (0, 0, 1, 0),
        (0, 0, 0, 1),
      ]);
      state = followTerritoryMastered(state, <SessionItem>[q(2), q(3)]);
      expect(zones(state), <(int, int, int, int)>[
        (0, 1, 0, 0),
        (0, 0, 1, 0),
        (0, 0, 0, 1),
      ]);
    });

    test('a board told no set shows no mastery: mastered questions turn '
        'correct and all correct is claimed again', () {
      TerritoryState state = play(
        TerritoryState.start(questions(2)),
        <(int, AttemptRating)>[(1, c), (2, c)],
      );
      expect(state.showsMastery, isFalse);
      expect(totals(state), (2, 0, 0, 0));
      state = followTerritoryMastered(state, const <SessionItem>[]);
      expect(state.showsMastery, isTrue);
      expect(summarizeTerritory(state).showsMastery, isTrue);
      expect(totals(state), (0, 2, 0, 0));
      state = followTerritoryMastered(state, <SessionItem>[q(1)]);
      expect(totals(state), (1, 1, 0, 0));
      state = followTerritoryMastered(state, null);
      expect(state.showsMastery, isFalse);
      expect(zones(state), <(int, int, int, int)>[
        (0, 1, 0, 0),
        (0, 1, 0, 0),
      ]);
      expect(totals(state), (2, 0, 0, 0));
    });

    test('a correct rating of a question the draw said is mastered makes it '
        'mastered; a wrong rating makes a mastered question wrong', () {
      TerritoryState state = followTerritoryMastered(
        TerritoryState.start(questions(2)),
        <SessionItem>[q(1)],
      );
      state = rate(state, 1, c);
      expect(zones(state).first, (1, 0, 0, 0));
      state = rate(state, 1, w);
      expect(zones(state).first, (0, 0, 1, 0));
      // Still in the set, but the set never decides a rating.
      state = followTerritoryMastered(state, <SessionItem>[q(1)]);
      expect(zones(state).first, (0, 0, 1, 0));
    });

    group('territory states on a board that shows mastery', () {
      // Ten territories of three; the first holds questions 1-3.
      TerritoryStatus statusOf(
        List<(int, AttemptRating)> ratings,
        List<int> mastered,
      ) {
        TerritoryState state = followTerritoryMastered(
          TerritoryState.start(questions(30)),
          const <SessionItem>[],
        );
        state = play(state, ratings);
        state = followTerritoryMastered(state, <SessionItem>[
          for (final int unit in mastered) q(unit),
        ]);
        return summarizeTerritory(state).territories.first.status;
      }

      final List<(int, AttemptRating)> allCorrect = <(int, AttemptRating)>[
        (1, c),
        (2, c),
        (3, c),
      ];

      test('all correct but not all mastered is advancing', () {
        expect(statusOf(allCorrect, <int>[]), TerritoryStatus.advancing);
        expect(statusOf(allCorrect, <int>[1, 2]), TerritoryStatus.advancing);
      });

      test('all mastered is claimed', () {
        expect(statusOf(allCorrect, <int>[1, 2, 3]), TerritoryStatus.claimed);
      });

      test('any wrong is contested, mastered ones beside it or not', () {
        expect(
          statusOf(<(int, AttemptRating)>[(1, c), (2, c), (3, w)], <int>[1, 2]),
          TerritoryStatus.contested,
        );
      });

      test('mastered and open is advancing; all open is neutral', () {
        expect(
          statusOf(<(int, AttemptRating)>[(1, c)], <int>[1]),
          TerritoryStatus.advancing,
        );
        expect(
          statusOf(const <(int, AttemptRating)>[], <int>[1, 2, 3]),
          TerritoryStatus.neutral,
        );
      });
    });

    test('the rating that masters a question and its draw make one change '
        'on its territory, also after a repeated correct', () {
      TerritoryState state = followTerritoryMastered(
        TerritoryState.start(questions(4)),
        const <SessionItem>[],
      );
      // A first correct that masters at once (no minimum-correct guard).
      final TerritoryMark? before = state.lastChange;
      state = followTerritoryMastered(rate(state, 3, c), <SessionItem>[q(3)]);
      expect(zones(state).first, (1, 0, 0, 0));
      expect(state.lastChange?.territory, 0);
      expect(state.lastChange?.rating, c);
      expect(state.lastChange?.counter, isNot(before?.counter));

      // A repeated correct touches; the draw that masters makes it a change.
      state = followTerritoryMastered(rate(state, 4, c), <SessionItem>[q(3)]);
      expect(zones(state)[1], (0, 1, 0, 0));
      final TerritoryMark? change = state.lastChange;
      state = followTerritoryMastered(rate(state, 4, c), <SessionItem>[
        q(3),
        q(4),
      ]);
      expect(zones(state)[1], (1, 0, 0, 0));
      expect(state.lastChange?.territory, 1);
      expect(state.lastChange?.counter, isNot(change?.counter));
    });

    test('a set that changes without a rating names no territory; an '
        'unchanged one returns the identical state', () {
      TerritoryState state = followTerritoryMastered(
        play(TerritoryState.start(questions(3)), <(int, AttemptRating)>[
          (1, c),
          (2, c),
        ]),
        const <SessionItem>[],
      );
      final TerritoryMark? change = state.lastChange;
      final TerritoryMark? touch = state.lastTouch;
      state = followTerritoryMastered(state, <SessionItem>[q(1), q(2)]);
      expect(totals(state), (2, 0, 0, 1));
      expect(state.lastChange, same(change));
      expect(state.lastTouch, same(touch));
      expect(
        identical(
          followTerritoryMastered(state, <SessionItem>[q(2), q(1)]),
          state,
        ),
        isTrue,
      );
      // Back to correct: no mark either.
      state = followTerritoryMastered(state, <SessionItem>[q(1)]);
      expect(totals(state), (1, 1, 0, 1));
      expect(state.lastChange, same(change));
    });

    test('a correct question that leaves the askable set keeps its place and '
        'stays correct until the set says otherwise', () {
      TerritoryState state = followTerritoryMastered(
        rate(TerritoryState.start(questions(3)), 1, c),
        const <SessionItem>[],
      );
      state = followTerritoryAskable(state, <SessionItem>[q(2), q(3)]);
      expect(zones(state).first, (0, 1, 0, 0));
      expect(state.showsMastery, isTrue);
    });

    test('the mastered questions follow their units through a deck edit', () {
      LearningUnit unit(String text) => LearningUnit(
        categoryId: 0,
        fields: <int, FieldValue>{0: FieldValue.plain(text)},
      );
      TerritoryState state = followTerritoryMastered(
        TerritoryState.start(questions(2)),
        <SessionItem>[q(2)],
      );
      // A unit inserted ahead: unit 2 is unit 3 now.
      state = followTerritoryUnitsChange(
        state,
        UnitsChange.between(
          <LearningUnit>[unit('a'), unit('b')],
          <LearningUnit>[unit('new'), unit('a'), unit('b')],
        ),
      );
      expect(state.mastered, <SessionItem>{q(3)});
      state = rate(state, 3, c);
      expect(
        summarizeTerritory(state).territories
            .map((TerritoryFigures f) => f.mastered)
            .reduce((int a, int b) => a + b),
        1,
      );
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

  group('Following the askable questions', () {
    test('an unchanged set returns the identical state', () {
      TerritoryState state = TerritoryState.start(questions(23));
      state = play(state, <(int, AttemptRating)>[(1, c), (2, w)]);
      expect(
        identical(followTerritoryAskable(state, questions(23)), state),
        isTrue,
      );
      // The order it comes in does not matter, nor do placed questions that
      // are no longer askable.
      expect(
        identical(
          followTerritoryAskable(
            state,
            questions(23).skip(2).toList().reversed,
          ),
          state,
        ),
        isTrue,
      );
    });

    test('newcomers open new territories of one place while there are fewer '
        'than ten, then join the territory with the fewest places', () {
      TerritoryState state = TerritoryState.start(questions(7));
      state = rate(state, 1, c);
      // Seven of one; seven newcomers open three territories, then join the
      // smallest, leftmost on a tie.
      state = followTerritoryAskable(state, questions(14));
      expect(places(state), <int>[2, 2, 2, 2, 1, 1, 1, 1, 1, 1]);
      expect(state.pending, questions(14).skip(1).toSet());
      // Nothing placed moved.
      expect(counts(state).first, (1, 0, 1));
      state = followTerritoryAskable(state, questions(16));
      expect(places(state), <int>[2, 2, 2, 2, 2, 2, 1, 1, 1, 1]);
    });

    test('a pending drop-out frees a place from the territory with free '
        'places and the most places, rightmost on a tie', () {
      TerritoryState state = TerritoryState.start(questions(23));
      state = play(state, <(int, AttemptRating)>[(1, c), (2, c), (3, w)]);
      expect(places(state), <int>[3, 3, 3, 2, 2, 2, 2, 2, 2, 2]);
      // The first territory is full; of the two others with three places,
      // the rightmost gives one back.
      state = followTerritoryAskable(state, questions(23).skip(1).take(21));
      expect(places(state), <int>[3, 3, 2, 2, 2, 2, 2, 2, 2, 2]);
      expect(state.pending, questions(22).skip(3).toSet());
      state = followTerritoryAskable(state, questions(21));
      expect(places(state), <int>[3, 2, 2, 2, 2, 2, 2, 2, 2, 2]);
      // Now every territory with room has two; the rightmost gives.
      state = followTerritoryAskable(state, questions(20));
      expect(places(state), <int>[3, 2, 2, 2, 2, 2, 2, 2, 2, 1]);
      expect(counts(state).first, (2, 1, 0));
    });

    test('a placed drop-out keeps its place and its state', () {
      TerritoryState state = TerritoryState.start(questions(5));
      state = play(state, <(int, AttemptRating)>[(1, c), (2, w), (3, n)]);
      state = followTerritoryAskable(state, <SessionItem>[q(4), q(5)]);
      expect(places(state), <int>[1, 1, 1, 1, 1]);
      expect(counts(state), <(int, int, int)>[
        (1, 0, 0),
        (0, 1, 0),
        (0, 0, 1),
        (0, 0, 1),
        (0, 0, 1),
      ]);
    });

    test('a territory left with no places is removed', () {
      TerritoryState state = TerritoryState.start(questions(5));
      state = play(state, <(int, AttemptRating)>[(1, c), (2, w), (2, w)]);
      final TerritoryMark? change = state.lastChange;
      final TerritoryMark? touch = state.lastTouch;
      state = followTerritoryAskable(state, <SessionItem>[q(3)]);
      expect(places(state), <int>[1, 1, 1]);
      expect(state.pending, <SessionItem>{q(3)});
      expect(totals(state), (1, 0, 1, 1));
      // The marks name the territories they named.
      expect(state.lastChange?.territory, change?.territory);
      expect(state.lastChange?.counter, change?.counter);
      expect(state.lastTouch?.territory, touch?.territory);
    });

    test(
      'drop-outs and newcomers together: places freed first, then added',
      () {
        TerritoryState state = TerritoryState.start(questions(3));
        state = rate(state, 1, c);
        state = followTerritoryAskable(state, <SessionItem>[q(1), q(2), q(9)]);
        expect(places(state), <int>[1, 1, 1]);
        expect(state.pending, <SessionItem>{q(2), q(9)});
        // The question placed next takes the first free place.
        state = rate(state, 9, w);
        expect(counts(state), <(int, int, int)>[
          (1, 0, 0),
          (0, 1, 0),
          (0, 0, 1),
        ]);
      },
    );

    test('following from an empty board lays it out as the start does', () {
      for (final int count in <int>[1, 5, 10, 23, 100, 250]) {
        final TerritoryState followed = followTerritoryAskable(
          TerritoryState.start(const <SessionItem>[]),
          questions(count),
        );
        final TerritoryState started = TerritoryState.start(questions(count));
        expect(places(followed), places(started));
        expect(followed.pending, started.pending);
      }
    });
  });

  group('Following a units change', () {
    LearningUnit unit(String text) => LearningUnit(
      categoryId: 0,
      fields: <int, FieldValue>{0: FieldValue.plain(text)},
    );
    List<LearningUnit> units(String texts) => <LearningUnit>[
      for (final String text in texts.split(' ')) unit(text),
    ];
    UnitsChange change(String before, String after) =>
        UnitsChange.between(units(before), units(after));
    List<List<SessionItem>> placedQuestions(
      TerritoryState state,
    ) => <List<SessionItem>>[
      for (final TerritoryFigures f in summarizeTerritory(state).territories)
        f.questions,
    ];

    test('a change that moves no question returns the identical state', () {
      final TerritoryState state = rate(
        TerritoryState.start(questions(3)),
        2,
        c,
      );
      expect(
        identical(
          followTerritoryUnitsChange(state, change('a b c', 'a b c d')),
          state,
        ),
        isTrue,
      );
    });

    test('a unit inserted ahead moves every question with its unit and '
        'nothing on the board', () {
      final TerritoryState state = rate(
        TerritoryState.start(questions(3)),
        2,
        w,
      );
      final TerritoryState followed = followTerritoryUnitsChange(
        state,
        change('a b c', 'new a b c'),
      );
      expect(places(followed), <int>[1, 1, 1]);
      expect(counts(followed).first, (0, 1, 0));
      expect(placedQuestions(followed).first, <SessionItem>[q(3)]);
      expect(followed.pending, <SessionItem>{q(2), q(4)});
    });

    test(
      'an edited unit is the same question and keeps its place and state',
      () {
        final TerritoryState state = rate(
          TerritoryState.start(questions(3)),
          2,
          c,
        );
        final TerritoryState followed = followTerritoryUnitsChange(
          state,
          change('a b c', 'a b-fixed c'),
        );
        expect(counts(followed).first, (1, 0, 0));
        expect(placedQuestions(followed).first, <SessionItem>[q(2)]);
        expect(followed.pending, <SessionItem>{q(1), q(3)});
      },
    );

    test('a deleted unit\'s questions leave: a placed one with its place, a '
        'pending one giving its place back', () {
      TerritoryState state = TerritoryState.start(questions(5));
      state = play(state, <(int, AttemptRating)>[
        (2, c),
        (5, c),
        (4, w),
        (5, c),
      ]);
      expect(state.lastChange?.territory, 2);
      expect(state.lastTouch?.territory, 1);
      // b (placed in the first territory) and c (pending) are deleted.
      state = followTerritoryUnitsChange(state, change('a b c d e', 'a d e'));
      // The first territory went with its only place, the others closed up;
      // the pending question gave the rightmost free place back.
      expect(places(state), <int>[1, 1, 1]);
      expect(counts(state), <(int, int, int)>[(1, 0, 0), (0, 1, 0), (0, 0, 1)]);
      expect(placedQuestions(state), <List<SessionItem>>[
        <SessionItem>[q(3)],
        <SessionItem>[q(2)],
        <SessionItem>[],
      ]);
      expect(state.pending, <SessionItem>{q(1)});
      // The marks follow their territories.
      expect(state.lastChange?.territory, 1);
      expect(state.lastTouch?.territory, 0);
    });

    test('a mark whose territory was removed is dropped', () {
      TerritoryState state = TerritoryState.start(questions(3));
      state = rate(state, 2, c);
      state = followTerritoryUnitsChange(state, change('a b c', 'a c'));
      expect(places(state), <int>[1, 1]);
      expect(state.lastChange, isNull);
      expect(state.pending, <SessionItem>{q(1), q(2)});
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
        expect(f.mastered + f.correct + f.wrong + f.open, f.places);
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

  test('a long seeded run with askable changes and deck edits mixed in keeps '
      'the invariants', () {
    final Random random = Random(2026);
    // Units by content: a deck edit renumbers them.
    List<String> deck = <String>[for (var i = 1; i <= 250; i += 1) 'u$i'];
    var fresh = 0;
    LearningUnit unit(String text) => LearningUnit(
      categoryId: 0,
      fields: <int, FieldValue>{0: FieldValue.plain(text)},
    );
    List<SessionItem> someOf(int count) => <SessionItem>[
      for (var i = 1; i <= count; i += 1)
        if (random.nextInt(4) > 0) q(i),
    ];
    TerritoryState state = TerritoryState.start(questions(250));
    List<SessionItem> askable = questions(250);
    for (var i = 0; i < 1000; i += 1) {
      final int roll = random.nextInt(40);
      if (roll == 0) {
        askable = someOf(deck.length);
        state = followTerritoryAskable(state, askable);
      } else if (roll == 2) {
        // A draw telling the mastered questions, or none (another mode).
        state = followTerritoryMastered(
          state,
          random.nextInt(5) == 0 ? null : someOf(deck.length),
        );
      } else if (roll == 1) {
        final List<String> edited = deck.toList();
        switch (random.nextInt(3)) {
          case 0:
            edited.removeAt(random.nextInt(edited.length));
          case 1:
            edited.insert(random.nextInt(edited.length + 1), 'new${fresh++}');
          default:
            final int at = random.nextInt(edited.length);
            edited[at] = '${edited[at]}-fixed';
        }
        state = followTerritoryUnitsChange(
          state,
          UnitsChange.between(
            <LearningUnit>[for (final String t in deck) unit(t)],
            <LearningUnit>[for (final String t in edited) unit(t)],
          ),
        );
        deck = edited;
        askable = someOf(deck.length);
        state = followTerritoryAskable(state, askable);
      } else if (askable.isNotEmpty) {
        state = applyTerritory(
          state,
          RatedAttempt(
            question: askable[random.nextInt(askable.length)],
            rating: AttemptRating
                .values[random.nextInt(AttemptRating.values.length)],
          ),
        );
      }
      final TerritorySummary summary = summarizeTerritory(state);
      expect(summary.territories.length, lessThanOrEqualTo(10));
      final Set<SessionItem> placed = <SessionItem>{};
      int free = 0;
      for (final TerritoryFigures f in summary.territories) {
        expect(f.places, greaterThan(0));
        expect(f.questions.length, lessThanOrEqualTo(f.places));
        expect(f.mastered + f.correct + f.wrong + f.open, f.places);
        free += f.places - f.questions.length;
        placed.addAll(f.questions);
      }
      expect(free, state.pending.length);
      if (!state.showsMastery) {
        expect(
          summary.territories.every((TerritoryFigures f) => f.mastered == 0),
          isTrue,
        );
      }
      expect(state.pending.intersection(placed), isEmpty);
      expect(state.pending.every(askable.contains), isTrue);
      expect(
        summary.claimed +
            summary.advancing +
            summary.contested +
            summary.neutral,
        summary.territories.length,
      );
      for (final TerritoryMark? mark in <TerritoryMark?>[
        state.lastChange,
        state.lastTouch,
      ]) {
        if (mark != null) {
          expect(mark.territory, lessThan(summary.territories.length));
        }
      }
    }
  });
}
