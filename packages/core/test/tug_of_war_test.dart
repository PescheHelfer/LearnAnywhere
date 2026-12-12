import 'package:learn_anywhere_core/core.dart';
import 'package:test/test.dart';

const SessionItem _question = SessionItem(
  unitIndex: 1,
  direction: QueryDirection.direction1,
);

/// Applies [ratings] in order to a fresh game (or [from]).
TugOfWarState _play(List<AttemptRating> ratings, {TugOfWarState? from}) {
  TugOfWarState state = from ?? TugOfWarState.start();
  for (final AttemptRating rating in ratings) {
    state = applyTugOfWar(
      state,
      RatedAttempt(question: _question, rating: rating),
    );
  }
  return state;
}

const AttemptRating c = AttemptRating.correct;
const AttemptRating w = AttemptRating.wrong;
const AttemptRating n = AttemptRating.noCount;

void main() {
  group('Tug of War rules', () {
    test('a fresh game is round 1 with the rope in the middle', () {
      final TugOfWarState state = TugOfWarState.start();
      expect(state.round, 1);
      expect(state.rope, 0);
      expect(state.roundTrail, isEmpty);
      expect(state.rules.winLine, 4);
      expect(state.rules.roundLimit, 10);
      expect((state.won, state.lost, state.drawn), (0, 0, 0));
    });

    test('all correct wins the round at the win line', () {
      final TugOfWarState three = _play(<AttemptRating>[c, c, c]);
      expect(three.rope, 3);
      expect(three.won, 0);

      final TugOfWarState state = _play(<AttemptRating>[c], from: three);
      expect((state.won, state.lost, state.drawn), (1, 0, 0));
      expect(state.round, 2);
      expect(state.rope, 0);
      expect(state.roundTrail, isEmpty);
      expect(state.lastRoundEnd?.result, TugOfWarResult.won);
      expect(state.lastRoundEnd?.ending, TugOfWarEnding.winLine);
      expect(state.lastRoundEnd?.round, 1);
    });

    test('all wrong loses the round at the win line', () {
      final TugOfWarState state = _play(<AttemptRating>[w, w, w, w]);
      expect((state.won, state.lost, state.drawn), (0, 1, 0));
      expect(state.round, 2);
      expect(state.rope, 0);
      expect(state.lastRoundEnd?.result, TugOfWarResult.lost);
      expect(state.lastRoundEnd?.ending, TugOfWarEnding.winLine);
    });

    test('alternating reaches the round limit as a draw', () {
      final TugOfWarState nine = _play(<AttemptRating>[
        c, w, c, w, c, w, c, w, c, //
      ]);
      expect(nine.roundRatings, 9);
      expect(nine.round, 1);

      final TugOfWarState state = _play(<AttemptRating>[w], from: nine);
      expect((state.won, state.lost, state.drawn), (0, 0, 1));
      expect(state.round, 2);
      expect(state.roundTrail, isEmpty);
      expect(state.lastRoundEnd?.result, TugOfWarResult.drawn);
      expect(state.lastRoundEnd?.ending, TugOfWarEnding.roundLimit);
    });

    test('+3, then the round limit, wins by the side the rope is on', () {
      // Up to +3, then back and forth until the limit, which (ten ratings
      // being even) finds the rope at +2.
      final TugOfWarState state = _play(<AttemptRating>[
        c, c, c, w, c, w, c, w, c, w, //
      ]);
      expect((state.won, state.lost, state.drawn), (1, 0, 0));
      expect(state.lastRoundEnd?.ending, TugOfWarEnding.roundLimit);
      expect(state.lastRoundEnd?.rope, 2);
    });

    test('a no count changes nothing and uses none of the round limit', () {
      final TugOfWarState before = _play(<AttemptRating>[c, w, c]);
      final TugOfWarState after = _play(<AttemptRating>[n, n, n], from: before);
      expect(after.rope, before.rope);
      expect(after.roundTrail, before.roundTrail);
      expect(after.round, before.round);

      // Twelve no counts amid nine ratings still leave the round open.
      final TugOfWarState mixed = _play(<AttemptRating>[
        for (int i = 0; i < 12; i++) n,
        c, w, c, w, c, w, c, w, c, //
      ]);
      expect(mixed.round, 1);
      expect(mixed.roundRatings, 9);
    });

    test('several rounds accumulate', () {
      final TugOfWarState state = _play(<AttemptRating>[
        c, c, c, c, // won
        w, w, w, w, // lost
        c, c, c, c, // won
        c, w, c, w, c, w, c, w, c, w, // drawn
        c, c, // round 5, under way
      ]);
      expect((state.won, state.lost, state.drawn), (2, 1, 1));
      expect(state.roundsFinished, 4);
      expect(state.round, 5);
      expect(state.rope, 2);
      expect(state.roundTrail, <bool>[true, true]);
    });

    test('the level does not matter', () {
      TugOfWarState withLevels = TugOfWarState.start();
      for (final int level in <int>[3, 2, 1, 0]) {
        withLevels = applyTugOfWar(
          withLevels,
          RatedAttempt(question: _question, rating: c, level: level),
        );
      }
      final TugOfWarState without = _play(<AttemptRating>[c, c, c, c]);
      expect(withLevels.won, without.won);
      expect(withLevels.round, without.round);
      expect(withLevels.won, 1);
    });
  });

  group('Tug of War summary', () {
    test('an empty round is no unfinished round', () {
      final TugOfWarSummary summary = summarizeTugOfWar(
        _play(<AttemptRating>[c, c, c, c]),
      );
      expect((summary.won, summary.lost, summary.drawn), (1, 0, 0));
      expect(summary.unfinished, isNull);
    });

    test('an unfinished round is classified by side, the state untouched', () {
      final TugOfWarState state = _play(<AttemptRating>[w, w, c, w]);
      final TugOfWarSummary summary = summarizeTugOfWar(state);
      expect(summary.unfinished, TugOfWarResult.lost);
      expect(state.rope, -2);
      expect(state.round, 1);
      expect(
        summarizeTugOfWar(_play(<AttemptRating>[c, w])).unfinished,
        TugOfWarResult.drawn,
      );
    });

    test('a round ahead is classified won, and the state carries on', () {
      final TugOfWarState state = _play(<AttemptRating>[c, c, c, c, c, w, c]);
      final List<bool> trail = state.roundTrail;
      final TugOfWarSummary summary = summarizeTugOfWar(state);
      expect((summary.won, summary.lost, summary.drawn), (1, 0, 0));
      expect(summary.unfinished, TugOfWarResult.won);
      // Untouched: the same round, its trail and rope, and the next rating
      // continues it as if no summary had been asked for.
      expect(state.round, 2);
      expect(state.rope, 1);
      expect(identical(state.roundTrail, trail), isTrue);
      expect(summarizeTugOfWar(state).unfinished, TugOfWarResult.won);
      final TugOfWarState next = applyTugOfWar(
        state,
        RatedAttempt(question: _question, rating: c),
      );
      expect((next.round, next.roundRatings, next.rope), (2, 4, 2));
    });
  });
}
