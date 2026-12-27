/// The game a learning session is being played with, whichever it is.
library;

import '../engine/units_change.dart' show UnitsChange;
import '../models/models.dart' show SessionItem;
import 'game_choice.dart';
import 'territory.dart';
import 'tug_of_war.dart';

/// The state of the game a session plays: one of the games, each with its
/// own state type, so that a shell holds one value and the commit point
/// applies a rating to whichever game it is (ADR-0009).
///
/// Game: None is no value at all, never a game of its own.
sealed class SessionGame {
  const SessionGame();

  /// The choice on Practice setup this game is played for.
  GameChoice get choice;

  /// The game after [attempt], by the game's own rules. A rating that
  /// changes nothing returns this very game.
  SessionGame apply(RatedAttempt attempt);

  /// The game once the questions the session can ask are [askable], the set
  /// a shell hands in at every draw (ADR-0009, 2026-12-17 amendment). A game
  /// that does not follow them, or a set that changes nothing, returns this
  /// very game.
  SessionGame followAskable(Iterable<SessionItem> askable) => this;

  /// The game once the session's mastered questions are [mastered], the set
  /// a shell hands in at every draw beside the askable questions, by the rule
  /// that takes a question out of the mode's pool: a set in Drill mode and
  /// Level learning, null in Once through and Endless mode (ADR-0009,
  /// 2026-12-22 amendment). A game that does not show mastery, or a set that
  /// changes nothing, returns this very game.
  SessionGame followMastered(Iterable<SessionItem>? mastered) => this;

  /// The game once the deck's units changed by [change] during a break,
  /// before the next draw. A game that names no questions, or a change that
  /// moves none of its questions, returns this very game.
  SessionGame followUnitsChange(UnitsChange change) => this;
}

/// A session played with Tug of War.
final class TugOfWarGame extends SessionGame {
  /// Wraps [state].
  const TugOfWarGame(this.state);

  /// The game as it stands.
  final TugOfWarState state;

  @override
  GameChoice get choice => GameChoice.tugOfWar;

  @override
  SessionGame apply(RatedAttempt attempt) {
    final TugOfWarState next = applyTugOfWar(state, attempt);
    return identical(next, state) ? this : TugOfWarGame(next);
  }
}

/// A session played with Territory.
final class TerritoryGame extends SessionGame {
  /// Wraps [state].
  const TerritoryGame(this.state);

  /// The board as it stands.
  final TerritoryState state;

  @override
  GameChoice get choice => GameChoice.territory;

  @override
  SessionGame apply(RatedAttempt attempt) {
    return _with(applyTerritory(state, attempt));
  }

  @override
  SessionGame followAskable(Iterable<SessionItem> askable) =>
      _with(followTerritoryAskable(state, askable));

  @override
  SessionGame followMastered(Iterable<SessionItem>? mastered) =>
      _with(followTerritoryMastered(state, mastered));

  @override
  SessionGame followUnitsChange(UnitsChange change) =>
      _with(followTerritoryUnitsChange(state, change));

  TerritoryGame _with(TerritoryState next) =>
      identical(next, state) ? this : TerritoryGame(next);
}
