/// The game a learning session is played with, chosen on its setup.
library;

/// Which game, if any, a learning session plays.
///
/// Stored in the settings by [name], like the session mode; an unknown or
/// missing value reads as [none]. Choosing no game is the absence of one, not
/// a mode of its own: a session with [none] looks and records exactly as it
/// would if games did not exist.
enum GameChoice {
  /// No game.
  none,

  /// Tug of War (`applyTugOfWar`).
  tugOfWar,

  /// Territory (`applyTerritory`).
  territory,
}
