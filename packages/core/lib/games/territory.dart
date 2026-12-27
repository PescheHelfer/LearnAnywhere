/// The rules of Territory: pure Dart, no Flutter, I/O or statistics.
///
/// The board is one row of at most [TerritoryState.maxTerritories]
/// territories, laid out for the questions the session can ask
/// ([TerritoryState.start]). Each question takes a place at its first rating
/// and keeps it; its latest correct or wrong rating decides its state, and in
/// Drill mode and Level learning the session's mastered questions, told at
/// every draw ([followTerritoryMastered]), tell correct from mastered. As with
/// Tug of War, nothing reads the game back (ADR-0009): the state is a
/// snapshot a strip draws, and [applyTerritory] is the only rule a rating
/// moves.
library;

import 'dart:collection';

import 'package:meta/meta.dart' show immutable;

import '../engine/engine.dart' show AttemptRating;
import '../engine/units_change.dart' show UnitsChange;
import '../models/models.dart' show SessionItem;
import 'tug_of_war.dart' show RatedAttempt;

/// What the latest rating has made of one question of a territory.
enum TerritoryQuestionState {
  /// No correct or wrong rating has decided it: not met yet, or rated only
  /// *no count*.
  open,

  /// Its latest correct or wrong rating was correct, and the session has not
  /// said it is mastered.
  correct,

  /// Its latest correct or wrong rating was correct, and the session says it
  /// is mastered: only in Drill mode and Level learning
  /// ([TerritoryState.showsMastery]).
  mastered,

  /// Its latest correct or wrong rating was wrong.
  wrong,
}

/// The state of a whole territory, decided in the order of its values.
enum TerritoryStatus {
  /// Any of its questions is wrong. A wrong is never final, so a territory
  /// with every question wrong is contested, not lost.
  contested,

  /// Every place holds a question at the board's highest state: mastered on
  /// a board that shows mastery, correct on one that does not.
  claimed,

  /// Some questions are correct or mastered, none wrong, and not every place
  /// is at the highest state.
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

  /// The mastered questions.
  int get mastered => _count(TerritoryQuestionState.mastered);

  /// The correct questions not mastered.
  int get correct => _count(TerritoryQuestionState.correct);

  /// The wrong questions.
  int get wrong => _count(TerritoryQuestionState.wrong);

  /// The open questions, free places included.
  int get open => places - mastered - correct - wrong;

  int _count(TerritoryQuestionState state) => questions.values
      .where((TerritoryQuestionState held) => held == state)
      .length;

  /// The territory's state on a board that does or does not show mastery:
  /// contested, claimed, advancing or neutral, in that order.
  TerritoryStatus status({required bool showsMastery}) {
    if (wrong > 0) {
      return TerritoryStatus.contested;
    }
    final int highest = showsMastery ? mastered : correct;
    if (highest == places) {
      return TerritoryStatus.claimed;
    }
    return mastered + correct > 0
        ? TerritoryStatus.advancing
        : TerritoryStatus.neutral;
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
    Set<SessionItem>? mastered,
    this.lastChange,
    this.lastTouch,
    this.justRated,
  }) : territories = List<Territory>.unmodifiable(territories),
       pending = Set<SessionItem>.unmodifiable(pending),
       mastered = mastered == null
           ? null
           : Set<SessionItem>.unmodifiable(mastered);

  /// A board laid out for the [askable] questions: `min(10, P)` territories
  /// for P questions, split as evenly as possible with the larger ones first,
  /// every place open and every question pending.
  ///
  /// It is the empty board following [askable] ([followTerritoryAskable]).
  factory TerritoryState.start(Iterable<SessionItem> askable) =>
      followTerritoryAskable(
        TerritoryState(territories: const <Territory>[]),
        askable,
      );

  /// The most territories a board has.
  static const int maxTerritories = 10;

  /// The territories, left to right.
  final List<Territory> territories;

  /// The questions the session can ask that have no place yet. There is
  /// always exactly one free place for each of them.
  final Set<SessionItem> pending;

  /// The territory the latest counting change happened in, or null before
  /// the first. A rating that changes no counts leaves it as it was. It moves
  /// with its territory when territories before it are removed, and is
  /// dropped (null again) when its own territory is removed.
  final TerritoryMark? lastChange;

  /// The territory of the latest correct or wrong rating that changed no
  /// counts (a repeated correct, a repeated wrong), or null before the first.
  /// It follows removed territories as [lastChange] does.
  final TerritoryMark? lastTouch;

  /// The session's mastered questions as the latest draw told them
  /// ([followTerritoryMastered]), or null on a board that shows no mastery:
  /// before the first draw, and in Once through and Endless mode.
  final Set<SessionItem>? mastered;

  /// Whether the board tells mastered questions from correct ones (Drill mode
  /// and Level learning): then a territory is claimed only when every
  /// question is mastered.
  bool get showsMastery => mastered != null;

  /// The question of a correct rating no draw has followed yet, or null. The
  /// draw that follows it and masters it makes that one change
  /// ([followTerritoryMastered]).
  final SessionItem? justRated;
}

/// The state after [attempt].
///
/// A question with no place takes one at its first rating of any kind, in
/// the first territory from the left with a place free; a question the board
/// was not laid out for first adds a place (a new territory while there are
/// fewer than ten, else to the smallest, leftmost on a tie), so it never
/// takes another's. A placed question keeps its place.
///
/// Correct makes the question correct, or mastered if the latest draw said
/// it is ([TerritoryState.mastered]); wrong makes it wrong, a mastered one
/// too. A *no count* places a question as open and otherwise changes
/// nothing: on a placed question it returns the identical state. The level
/// does not matter.
TerritoryState applyTerritory(TerritoryState state, RatedAttempt attempt) {
  final SessionItem question = attempt.question;
  final AttemptRating rating = attempt.rating;
  final TerritoryQuestionState? rated = switch (rating) {
    AttemptRating.correct => _correctIn(state.mastered, question),
    AttemptRating.wrong => TerritoryQuestionState.wrong,
    AttemptRating.noCount => null,
  };
  final SessionItem? justRated = rating == AttemptRating.correct
      ? question
      : null;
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
        mastered: state.mastered,
        lastChange: state.lastChange,
        lastTouch: _nextMark(state.lastTouch, at, rating),
        justRated: justRated,
      );
    }
    territories[at] = territories[at]._with(question, rated);
    return TerritoryState(
      territories: territories,
      pending: state.pending,
      mastered: state.mastered,
      lastChange: _nextMark(state.lastChange, at, rating),
      lastTouch: state.lastTouch,
      justRated: justRated,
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
    mastered: state.mastered,
    lastChange: rated == null
        ? state.lastChange
        : _nextMark(state.lastChange, into, rating),
    lastTouch: state.lastTouch,
    justRated: justRated,
  );
}

/// The board after the latest draw said the session's mastered questions are
/// [mastered]: a set in Drill mode and Level learning, null in Once through
/// and Endless mode, which show no mastery ([TerritoryState.showsMastery]).
///
/// A placed question whose latest rating is correct is mastered while it is
/// in the set and correct otherwise; on a board that shows no mastery every
/// such question is correct. A wrong or open question stays as it is: the
/// set never decides a rating. A question that becomes mastered right after
/// its own correct rating ([TerritoryState.justRated]) makes that rating's
/// change, so the strip moves the territory straight to mastered and lights
/// it up; any other move names no territory and snaps. Nothing is placed or
/// freed.
///
/// An unchanged set, with no rating to follow, returns the identical state.
TerritoryState followTerritoryMastered(
  TerritoryState state,
  Iterable<SessionItem>? mastered,
) {
  final Set<SessionItem>? told = mastered == null
      ? null
      : LinkedHashSet<SessionItem>.of(mastered);
  final Set<SessionItem>? before = state.mastered;
  final bool sameSet =
      told == null ? before == null : before != null && _sameSet(told, before);
  if (sameSet && state.justRated == null) {
    return state;
  }
  TerritoryMark? lastChange = state.lastChange;
  final List<Territory> territories = <Territory>[];
  for (var i = 0; i < state.territories.length; i += 1) {
    final Territory territory = state.territories[i];
    var moved = false;
    final Map<SessionItem, TerritoryQuestionState> questions =
        <SessionItem, TerritoryQuestionState>{};
    territory.questions.forEach((
      SessionItem question,
      TerritoryQuestionState held,
    ) {
      final TerritoryQuestionState now = switch (held) {
        TerritoryQuestionState.correct ||
        TerritoryQuestionState.mastered => _correctIn(told, question),
        _ => held,
      };
      if (now != held) {
        moved = true;
        if (now == TerritoryQuestionState.mastered &&
            question == state.justRated) {
          lastChange = _nextMark(lastChange, i, AttemptRating.correct);
        }
      }
      questions[question] = now;
    });
    territories.add(
      moved
          ? Territory(places: territory.places, questions: questions)
          : territory,
    );
  }
  return TerritoryState(
    territories: territories,
    pending: state.pending,
    mastered: told,
    lastChange: lastChange,
    lastTouch: state.lastTouch,
  );
}

/// What a correct [question] is on a board told [mastered]: mastered while
/// it is in the set, correct otherwise and on a board that shows no mastery.
TerritoryQuestionState _correctIn(
  Set<SessionItem>? mastered,
  SessionItem question,
) => mastered?.contains(question) ?? false
    ? TerritoryQuestionState.mastered
    : TerritoryQuestionState.correct;

bool _sameSet(Set<SessionItem> a, Set<SessionItem> b) =>
    a.length == b.length && a.containsAll(b);

/// The board after the session's askable questions became [askable], the
/// set a session hands in at every draw.
///
/// The board keeps one free place for each askable question not placed yet
/// ([TerritoryState.pending]), so it follows the set without moving anything
/// placed:
/// - a pending question no longer askable gives its place back, from the
///   territory with free places and the most places, rightmost on a tie;
/// - a question newly askable becomes pending and adds a place: a new
///   territory of one while there are fewer than ten, else to the territory
///   with the fewest places, leftmost on a tie;
/// - a placed question keeps its place and state, askable or not.
///
/// Places are given back before new ones are added. A territory left with no
/// places is removed and the ones after it close up. An unchanged set returns
/// the identical state. Following from an empty board is how
/// [TerritoryState.start] lays a board out: adding places this way splits
/// them evenly, the larger territories first.
TerritoryState followTerritoryAskable(
  TerritoryState state,
  Iterable<SessionItem> askable,
) {
  final Set<SessionItem> asked = LinkedHashSet<SessionItem>.of(askable);
  final Set<SessionItem> placed = <SessionItem>{
    for (final Territory territory in state.territories)
      ...territory.questions.keys,
  };
  final List<SessionItem> dropOuts = <SessionItem>[
    for (final SessionItem question in state.pending)
      if (!asked.contains(question)) question,
  ];
  final List<SessionItem> newcomers = <SessionItem>[
    for (final SessionItem question in asked)
      if (!placed.contains(question) && !state.pending.contains(question))
        question,
  ];
  if (dropOuts.isEmpty && newcomers.isEmpty) {
    return state;
  }
  final List<Territory?> freed = List<Territory?>.of(state.territories);
  for (var i = 0; i < dropOuts.length; i += 1) {
    _freePlace(freed);
  }
  final _ClosedUpBoard closed = _closeUp(freed, state);
  final List<Territory> territories = closed.territories;
  for (var i = 0; i < newcomers.length; i += 1) {
    _addPlace(territories);
  }
  return TerritoryState(
    territories: territories,
    pending: <SessionItem>{
      for (final SessionItem question in state.pending)
        if (asked.contains(question)) question,
      ...newcomers,
    },
    mastered: state.mastered,
    lastChange: closed.lastChange,
    lastTouch: closed.lastTouch,
    justRated: state.justRated,
  );
}

/// The board after the deck's units changed by [change], the comparison a
/// session follows its own questions with when the deck was edited during a
/// break.
///
/// Every placed and pending question follows its unit to where it now
/// stands, and so do the mastered questions the latest draw told; an edited
/// unit is the same question and keeps its place and state. A question whose
/// unit was removed leaves: a placed one takes its
/// place with it, a pending one gives its place back as a pending drop-out
/// does ([followTerritoryAskable]). A territory left with no places is
/// removed and the ones after it close up. A change that moves no question
/// returns the identical state. Units added since are not on the board until
/// the session can ask them.
TerritoryState followTerritoryUnitsChange(
  TerritoryState state,
  UnitsChange change,
) {
  var moved = false;
  SessionItem? follow(SessionItem question) {
    final SessionItem? after = change.itemAfter(question);
    if (after != question) {
      moved = true;
    }
    return after;
  }

  final List<Territory?> territories = <Territory?>[];
  for (final Territory territory in state.territories) {
    final Map<SessionItem, TerritoryQuestionState> questions =
        <SessionItem, TerritoryQuestionState>{};
    var places = territory.places;
    territory.questions.forEach((
      SessionItem question,
      TerritoryQuestionState questionState,
    ) {
      final SessionItem? after = follow(question);
      if (after == null) {
        places -= 1;
      } else {
        questions[after] = questionState;
      }
    });
    territories.add(
      places == 0 ? null : Territory(places: places, questions: questions),
    );
  }
  final Set<SessionItem> pending = <SessionItem>{};
  var removedPending = 0;
  for (final SessionItem question in state.pending) {
    final SessionItem? after = follow(question);
    if (after == null) {
      removedPending += 1;
    } else {
      pending.add(after);
    }
  }
  if (!moved) {
    return state;
  }
  for (var i = 0; i < removedPending; i += 1) {
    _freePlace(territories);
  }
  final _ClosedUpBoard closed = _closeUp(territories, state);
  final Set<SessionItem>? mastered = state.mastered;
  final SessionItem? justRated = state.justRated;
  return TerritoryState(
    territories: closed.territories,
    pending: pending,
    mastered: mastered == null
        ? null
        : <SessionItem>{
            for (final SessionItem question in mastered)
              ?change.itemAfter(question),
          },
    lastChange: closed.lastChange,
    lastTouch: closed.lastTouch,
    justRated: justRated == null ? null : change.itemAfter(justRated),
  );
}

/// Gives one free place back: from the territory with free places and the
/// most places, rightmost on a tie. A territory left with no places becomes
/// null, for [_closeUp] to remove.
void _freePlace(List<Territory?> territories) {
  int? largest;
  for (var i = 0; i < territories.length; i += 1) {
    final Territory? territory = territories[i];
    if (territory != null &&
        territory.free > 0 &&
        (largest == null || territory.places >= territories[largest]!.places)) {
      largest = i;
    }
  }
  final Territory territory = territories[largest!]!;
  territories[largest] = territory.places == 1
      ? null
      : Territory(places: territory.places - 1, questions: territory.questions);
}

/// [territories] with the removed (null) ones left out and the rest closed
/// up, and [state]'s marks moved along with the territories they name. A
/// mark whose territory was removed is dropped.
_ClosedUpBoard _closeUp(List<Territory?> territories, TerritoryState state) {
  final List<int?> moved = <int?>[];
  final List<Territory> kept = <Territory>[];
  for (final Territory? territory in territories) {
    moved.add(territory == null ? null : kept.length);
    if (territory != null) {
      kept.add(territory);
    }
  }
  TerritoryMark? follow(TerritoryMark? mark) {
    if (mark == null) {
      return null;
    }
    final int? to = mark.territory < moved.length
        ? moved[mark.territory]
        : null;
    if (to == mark.territory) {
      return mark;
    }
    return to == null
        ? null
        : TerritoryMark(
            territory: to,
            rating: mark.rating,
            counter: mark.counter,
          );
  }

  return (
    territories: kept,
    lastChange: follow(state.lastChange),
    lastTouch: follow(state.lastTouch),
  );
}

typedef _ClosedUpBoard = ({
  List<Territory> territories,
  TerritoryMark? lastChange,
  TerritoryMark? lastTouch,
});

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
    required this.mastered,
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

  /// Its mastered questions: none on a board that shows no mastery.
  final int mastered;

  /// Its correct questions not mastered.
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
/// number of territories, and each territory's mastered, correct, wrong and
/// open questions to its places.
@immutable
final class TerritorySummary {
  /// Creates a summary.
  const TerritorySummary({
    required this.territories,
    this.showsMastery = false,
    required this.claimed,
    required this.advancing,
    required this.contested,
    required this.neutral,
  });

  /// Each territory, left to right.
  final List<TerritoryFigures> territories;

  /// Whether the board tells mastered questions from correct ones
  /// ([TerritoryState.showsMastery]).
  final bool showsMastery;

  /// Territories whose every question is at the board's highest state.
  final int claimed;

  /// Territories with some questions correct or mastered, none wrong, and
  /// not all at the highest state.
  final int advancing;

  /// Territories with any question wrong.
  final int contested;

  /// Territories whose every question is open.
  final int neutral;
}

/// Sums [state] up without changing it.
TerritorySummary summarizeTerritory(TerritoryState state) {
  final bool showsMastery = state.showsMastery;
  final List<TerritoryFigures> figures = <TerritoryFigures>[
    for (var i = 0; i < state.territories.length; i += 1)
      TerritoryFigures(
        number: i + 1,
        places: state.territories[i].places,
        mastered: state.territories[i].mastered,
        correct: state.territories[i].correct,
        wrong: state.territories[i].wrong,
        open: state.territories[i].open,
        status: state.territories[i].status(showsMastery: showsMastery),
        questions: List<SessionItem>.unmodifiable(
          state.territories[i].questions.keys,
        ),
      ),
  ];
  int total(TerritoryStatus status) =>
      figures.where((TerritoryFigures f) => f.status == status).length;
  return TerritorySummary(
    territories: List<TerritoryFigures>.unmodifiable(figures),
    showsMastery: showsMastery,
    claimed: total(TerritoryStatus.claimed),
    advancing: total(TerritoryStatus.advancing),
    contested: total(TerritoryStatus.contested),
    neutral: total(TerritoryStatus.neutral),
  );
}
