/// The rules of Territory: pure Dart, no Flutter, I/O or statistics.
///
/// The board is one row of at most [TerritoryState.maxTerritories]
/// territories, laid out for the questions the session can ask
/// ([TerritoryState.start]). Each question takes a place at its first rating
/// and keeps it; its latest correct or wrong rating decides its state. As with
/// Tug of War, nothing reads the game back (ADR-0009): the state is a
/// snapshot a strip draws, and [applyTerritory] is the only rule a rating
/// moves.
library;

import 'dart:collection';

import 'package:meta/meta.dart' show immutable;

import '../engine/engine.dart' show AttemptRating;
import '../models/models.dart' show SessionItem;
import 'tug_of_war.dart' show RatedAttempt;

/// What the latest rating has made of one question of a territory.
enum TerritoryQuestionState {
  /// No correct or wrong rating has decided it: not met yet, or rated only
  /// *no count*.
  open,

  /// Its latest correct or wrong rating was correct.
  correct,

  /// Its latest correct or wrong rating was wrong.
  wrong,
}

/// The state of a whole territory, decided in the order of its values.
enum TerritoryStatus {
  /// Any of its questions is wrong. A wrong is never final, so a territory
  /// with every question wrong is contested, not lost.
  contested,

  /// Every place holds a correct question.
  claimed,

  /// Some questions are correct and the rest open.
  advancing,

  /// Every question is open, free places included.
  neutral,
}

/// One territory: its places and the questions placed in it so far.
///
/// A place no question has taken yet is open. Free places are kept for the
/// questions the session can still ask and has not rated
/// ([TerritoryState.pending]).
@immutable
final class Territory {
  /// Creates a territory of [places] holding [questions].
  Territory({
    required this.places,
    Map<SessionItem, TerritoryQuestionState> questions =
        const <SessionItem, TerritoryQuestionState>{},
  }) : questions = Map<SessionItem, TerritoryQuestionState>.unmodifiable(
         LinkedHashMap<SessionItem, TerritoryQuestionState>.of(questions),
       ),
       assert(questions.length <= places, 'more questions than places');

  /// How many questions the territory holds when every place is taken.
  final int places;

  /// The questions placed here, in the order they took their places, each
  /// with its state.
  final Map<SessionItem, TerritoryQuestionState> questions;

  /// The places no question has taken yet.
  int get free => places - questions.length;

  /// The correct questions.
  int get correct => _count(TerritoryQuestionState.correct);

  /// The wrong questions.
  int get wrong => _count(TerritoryQuestionState.wrong);

  /// The open questions, free places included.
  int get open => places - correct - wrong;

  int _count(TerritoryQuestionState state) =>
      questions.values.where((TerritoryQuestionState s) => s == state).length;

  /// The territory's state: contested, claimed, advancing or neutral, in
  /// that order.
  TerritoryStatus get status {
    final int right = correct;
    if (wrong > 0) {
      return TerritoryStatus.contested;
    }
    if (right == places) {
      return TerritoryStatus.claimed;
    }
    return right > 0 ? TerritoryStatus.advancing : TerritoryStatus.neutral;
  }

  /// This territory with [question] in [state], placed here if it is not.
  Territory _with(SessionItem question, TerritoryQuestionState state) =>
      Territory(
        places: places,
        questions: <SessionItem, TerritoryQuestionState>{
          ...questions,
          question: state,
        },
      );

  /// This territory with one place more.
  Territory _grown() => Territory(places: places + 1, questions: questions);
}

/// Which territory a rating marked, and how: the strip lights it up.
@immutable
final class TerritoryMark {
  /// Creates a mark.
  const TerritoryMark({
    required this.territory,
    required this.rating,
    required this.counter,
  });

  /// The territory's position in the row, counting from 0.
  final int territory;

  /// The rating that marked it: correct or wrong, never *no count*.
  final AttemptRating rating;

  /// Moves on with every new mark of the same kind, so a strip can tell a new
  /// mark from a repaint of the same one, even on the same territory.
  final int counter;
}

/// The whole game of Territory at one moment.
@immutable
final class TerritoryState {
  /// Creates a state; [TerritoryState.start] is the usual way in.
  TerritoryState({
    required List<Territory> territories,
    Set<SessionItem> pending = const <SessionItem>{},
    this.lastChange,
    this.lastTouch,
  }) : territories = List<Territory>.unmodifiable(territories),
       pending = Set<SessionItem>.unmodifiable(pending);

  /// A board laid out for the [askable] questions: `min(10, P)` territories
  /// for P questions, split as evenly as possible with the larger ones first,
  /// every place open and every question pending.
  factory TerritoryState.start(Iterable<SessionItem> askable) {
    final Set<SessionItem> questions = LinkedHashSet<SessionItem>.of(askable);
    final int count = questions.length;
    final int territories = count < maxTerritories ? count : maxTerritories;
    return TerritoryState(
      territories: <Territory>[
        for (var i = 0; i < territories; i += 1)
          Territory(
            places: count ~/ territories + (i < count % territories ? 1 : 0),
          ),
      ],
      pending: questions,
    );
  }

  /// The most territories a board has.
  static const int maxTerritories = 10;

  /// The territories, left to right.
  final List<Territory> territories;

  /// The questions the session can ask that have no place yet. There is
  /// always exactly one free place for each of them.
  final Set<SessionItem> pending;

  /// The territory the latest counting change happened in, or null before
  /// the first. A rating that changes no counts leaves it as it was.
  final TerritoryMark? lastChange;

  /// The territory of the latest correct or wrong rating that changed no
  /// counts (a repeated correct, a repeated wrong), or null before the first.
  final TerritoryMark? lastTouch;
}

/// The state after [attempt].
///
/// A question with no place takes one at its first rating of any kind, in
/// the first territory from the left with a place free; a question the board
/// was not laid out for first adds a place (a new territory while there are
/// fewer than ten, else to the smallest, leftmost on a tie), so it never
/// takes another's. A placed question keeps its place.
///
/// Correct and wrong make the question correct or wrong. A *no count* places
/// a question as open and otherwise changes nothing: on a placed question it
/// returns the identical state. The level does not matter.
TerritoryState applyTerritory(TerritoryState state, RatedAttempt attempt) {
  final SessionItem question = attempt.question;
  final AttemptRating rating = attempt.rating;
  final TerritoryQuestionState? rated = switch (rating) {
    AttemptRating.correct => TerritoryQuestionState.correct,
    AttemptRating.wrong => TerritoryQuestionState.wrong,
    AttemptRating.noCount => null,
  };
  final List<Territory> territories = state.territories.toList();
  final int at = territories.indexWhere(
    (Territory t) => t.questions.containsKey(question),
  );
  if (at >= 0) {
    if (rated == null) {
      return state;
    }
    final TerritoryQuestionState was = territories[at].questions[question]!;
    if (was == rated) {
      return TerritoryState(
        territories: territories,
        pending: state.pending,
        lastChange: state.lastChange,
        lastTouch: _nextMark(state.lastTouch, at, rating),
      );
    }
    territories[at] = territories[at]._with(question, rated);
    return TerritoryState(
      territories: territories,
      pending: state.pending,
      lastChange: _nextMark(state.lastChange, at, rating),
      lastTouch: state.lastTouch,
    );
  }
  final Set<SessionItem> pending = state.pending.toSet();
  if (!pending.remove(question)) {
    _addPlace(territories);
  }
  final int into = territories.indexWhere((Territory t) => t.free > 0);
  territories[into] = territories[into]._with(
    question,
    rated ?? TerritoryQuestionState.open,
  );
  return TerritoryState(
    territories: territories,
    pending: pending,
    lastChange: rated == null
        ? state.lastChange
        : _nextMark(state.lastChange, into, rating),
    lastTouch: state.lastTouch,
  );
}

/// Adds one place to [territories]: a new territory of one while there are
/// fewer than ten, else to the territory with the fewest places, leftmost on
/// a tie.
void _addPlace(List<Territory> territories) {
  if (territories.length < TerritoryState.maxTerritories) {
    territories.add(Territory(places: 1));
    return;
  }
  int smallest = 0;
  for (var i = 1; i < territories.length; i += 1) {
    if (territories[i].places < territories[smallest].places) {
      smallest = i;
    }
  }
  territories[smallest] = territories[smallest]._grown();
}

TerritoryMark _nextMark(TerritoryMark? last, int at, AttemptRating rating) =>
    TerritoryMark(
      territory: at,
      rating: rating,
      counter: (last?.counter ?? 0) + 1,
    );

/// One territory as a strip or a completion view shows it.
@immutable
final class TerritoryFigures {
  /// Creates the figures of one territory.
  const TerritoryFigures({
    required this.number,
    required this.places,
    required this.correct,
    required this.wrong,
    required this.open,
    required this.status,
    required this.questions,
  });

  /// The territory's number, counting from 1 at the left.
  final int number;

  /// Its places, taken or free.
  final int places;

  /// Its correct questions.
  final int correct;

  /// Its wrong questions.
  final int wrong;

  /// Its open questions, free places included.
  final int open;

  /// Its state.
  final TerritoryStatus status;

  /// The questions placed in it, in the order they took their places.
  final List<SessionItem> questions;
}

/// A game of Territory summed up: each territory's figures, and how many
/// territories stand in each state. The four totals always add up to the
/// number of territories.
@immutable
final class TerritorySummary {
  /// Creates a summary.
  const TerritorySummary({
    required this.territories,
    required this.claimed,
    required this.advancing,
    required this.contested,
    required this.neutral,
  });

  /// Each territory, left to right.
  final List<TerritoryFigures> territories;

  /// Territories whose every question is correct.
  final int claimed;

  /// Territories with some questions correct and the rest open.
  final int advancing;

  /// Territories with any question wrong.
  final int contested;

  /// Territories whose every question is open.
  final int neutral;
}

/// Sums [state] up without changing it.
TerritorySummary summarizeTerritory(TerritoryState state) {
  final List<TerritoryFigures> figures = <TerritoryFigures>[
    for (var i = 0; i < state.territories.length; i += 1)
      TerritoryFigures(
        number: i + 1,
        places: state.territories[i].places,
        correct: state.territories[i].correct,
        wrong: state.territories[i].wrong,
        open: state.territories[i].open,
        status: state.territories[i].status,
        questions: List<SessionItem>.unmodifiable(
          state.territories[i].questions.keys,
        ),
      ),
  ];
  int total(TerritoryStatus status) =>
      figures.where((TerritoryFigures f) => f.status == status).length;
  return TerritorySummary(
    territories: List<TerritoryFigures>.unmodifiable(figures),
    claimed: total(TerritoryStatus.claimed),
    advancing: total(TerritoryStatus.advancing),
    contested: total(TerritoryStatus.contested),
    neutral: total(TerritoryStatus.neutral),
  );
}
