/// The rules of Tug of War: pure Dart, no Flutter, I/O or statistics.
///
/// A game sees only committed ratings, one per card, and nothing reads it
/// back (ADR-0009): the state is a snapshot a strip draws, and
/// [applyTugOfWar] is the only way it changes.
library;

import '../engine/engine.dart' show AttemptRating;
import '../models/models.dart' show SessionItem;

/// One committed rating, as a game sees it.
final class RatedAttempt {
  /// Creates a rated attempt.
  const RatedAttempt({required this.question, required this.rating, this.level});

  /// The question that was rated.
  final SessionItem question;

  /// The learner's final rating. A wrong the wrong-answer ceiling kept out of
  /// the statistics is still [AttemptRating.wrong] here.
  final AttemptRating rating;

  /// The Level-Learning level the question was asked at (3..0), else null.
  /// Tug of War ignores it: every rating counts the same.
  final int? level;
}

/// The numbers a game of Tug of War is played by.
final class TugOfWarRules {
  /// Creates rules; the defaults are the ones the learner plays.
  const TugOfWarRules({this.winLine = 4, this.roundLimit = 10});

  /// The rope position, on either side, that ends a round at once: +winLine
  /// wins it, -winLine loses it.
  final int winLine;

  /// The most correct or wrong ratings one round takes. A round that reaches
  /// it without touching a win line is decided by the rope's side.
  final int roundLimit;
}

/// How a round came out.
enum TugOfWarResult {
  /// The rope ended on the learner's side.
  won,

  /// The rope ended on the opponent's side.
  lost,

  /// The rope ended in the middle.
  drawn,
}

/// What ended a round.
enum TugOfWarEnding {
  /// The rope reached a win line.
  winLine,

  /// The round reached its round limit.
  roundLimit,
}

/// A round that has ended.
final class TugOfWarRoundEnd {
  /// Creates a round end.
  const TugOfWarRoundEnd({
    required this.round,
    required this.result,
    required this.ending,
    required this.rope,
  });

  /// One-based number of the round that ended.
  final int round;

  /// How it came out.
  final TugOfWarResult result;

  /// What ended it.
  final TugOfWarEnding ending;

  /// Where the rope stood as it ended, before it went back to the middle.
  final int rope;
}

/// The whole game of Tug of War at one moment.
final class TugOfWarState {
  /// Creates a state; [TugOfWarState.start] is the usual way in.
  const TugOfWarState({
    this.rules = const TugOfWarRules(),
    this.rope = 0,
    this.roundTrail = const <bool>[],
    this.round = 1,
    this.won = 0,
    this.lost = 0,
    this.drawn = 0,
    this.lastRoundEnd,
  });

  /// A new game: round 1, the rope in the middle, nothing won or lost.
  factory TugOfWarState.start([TugOfWarRules rules = const TugOfWarRules()]) =>
      TugOfWarState(rules: rules);

  /// The rules the game is played by.
  final TugOfWarRules rules;

  /// The rope's position: positive toward the learner, negative toward the
  /// opponent. Strictly between the two win lines.
  final int rope;

  /// The current round's ratings in order, correct `true` and wrong `false`.
  /// A no count leaves no mark.
  final List<bool> roundTrail;

  /// The ratings the current round has used of its round limit.
  int get roundRatings => roundTrail.length;

  /// One-based number of the current round.
  final int round;

  /// Rounds won so far.
  final int won;

  /// Rounds lost so far.
  final int lost;

  /// Rounds drawn so far.
  final int drawn;

  /// Rounds ended so far, whatever their result.
  int get roundsFinished => won + lost + drawn;

  /// The round that ended most recently, if any.
  final TugOfWarRoundEnd? lastRoundEnd;
}

/// The state after [attempt]: correct pulls the rope one step toward the
/// learner, wrong one step toward the opponent, and a no count changes
/// nothing at all. The level does not matter.
///
/// A round ends when the rope reaches a win line, or else when its ratings
/// reach the round limit, where the rope's side decides and the middle is a
/// draw. The end is counted, the rope and the trail go back to empty, and the
/// next round begins.
TugOfWarState applyTugOfWar(TugOfWarState state, RatedAttempt attempt) {
  final int step = switch (attempt.rating) {
    AttemptRating.correct => 1,
    AttemptRating.wrong => -1,
    AttemptRating.noCount => 0,
  };
  if (step == 0) {
    return state;
  }
  final int rope = state.rope + step;
  final List<bool> trail = List<bool>.unmodifiable(<bool>[
    ...state.roundTrail,
    step > 0,
  ]);
  final TugOfWarRules rules = state.rules;
  final ({TugOfWarResult result, TugOfWarEnding ending})? end =
      rope >= rules.winLine
      ? (result: TugOfWarResult.won, ending: TugOfWarEnding.winLine)
      : rope <= -rules.winLine
      ? (result: TugOfWarResult.lost, ending: TugOfWarEnding.winLine)
      : trail.length >= rules.roundLimit
      ? (result: _resultBySide(rope), ending: TugOfWarEnding.roundLimit)
      : null;
  if (end == null) {
    return TugOfWarState(
      rules: rules,
      rope: rope,
      roundTrail: trail,
      round: state.round,
      won: state.won,
      lost: state.lost,
      drawn: state.drawn,
      lastRoundEnd: state.lastRoundEnd,
    );
  }
  return TugOfWarState(
    rules: rules,
    round: state.round + 1,
    won: state.won + (end.result == TugOfWarResult.won ? 1 : 0),
    lost: state.lost + (end.result == TugOfWarResult.lost ? 1 : 0),
    drawn: state.drawn + (end.result == TugOfWarResult.drawn ? 1 : 0),
    lastRoundEnd: TugOfWarRoundEnd(
      round: state.round,
      result: end.result,
      ending: end.ending,
      rope: rope,
    ),
  );
}

TugOfWarResult _resultBySide(int rope) => rope > 0
    ? TugOfWarResult.won
    : rope < 0
    ? TugOfWarResult.lost
    : TugOfWarResult.drawn;

/// A game of Tug of War as the end of a session shows it.
final class TugOfWarSummary {
  /// Creates a summary.
  const TugOfWarSummary({
    required this.won,
    required this.lost,
    required this.drawn,
    this.unfinished,
  });

  /// Rounds won.
  final int won;

  /// Rounds lost.
  final int lost;

  /// Rounds drawn.
  final int drawn;

  /// The unfinished last round, classified by the rope's side for display
  /// only; null when the current round has no ratings yet, which is not a
  /// round.
  final TugOfWarResult? unfinished;
}

/// Sums [state] up without changing it, so a session extended afterwards
/// carries on with the same round.
TugOfWarSummary summarizeTugOfWar(TugOfWarState state) => TugOfWarSummary(
  won: state.won,
  lost: state.lost,
  drawn: state.drawn,
  unfinished: state.roundTrail.isEmpty ? null : _resultBySide(state.rope),
);
