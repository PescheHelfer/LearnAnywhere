/// The game a learning session is being played with, whichever it is.
library;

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
    final TerritoryState next = applyTerritory(state, attempt);
    return identical(next, state) ? this : TerritoryGame(next);
  }
}
