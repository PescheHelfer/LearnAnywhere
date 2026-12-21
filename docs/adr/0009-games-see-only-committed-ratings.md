# ADR-0009 — Games see only committed ratings, through pure rules in core

**Status:** accepted (2026-12-07), amended 2026-12-17 (Territory's askable questions)
and 2026-12-22 (mastered questions)
**Scope:** system-wide. `packages/core` owns the game rules, `packages/ui_kit` the strip
that draws them, and each shell feeds its own ratings in. Tug of War comes first;
Territory, Expedition and the Android companion are expected to follow on the same
seam. The vocabulary (*game*, *round*, *rating*, *question*) is pinned in
[`../../packages/core/CONTEXT.md`](../../packages/core/CONTEXT.md).

## Context

Optional games are to react to how a learning session goes without ever steering it.
The concept proposed five layers between the session and the drawing: an adapter that
turns session activity into neutral events, a coordinator that routes those events to
the chosen game, the rules, a shared strip, and per-game painters. Its event contract
included an *evaluation corrected* event, so that a verdict changed after the game had
reacted could be undone and replayed. It also asked how *Almost*, skipped cards and the
wrong-answer ceiling should score.

The code made most of that machinery unnecessary:

- **A rating is fixed in one place per shell.** On the desktop that is the moment the
  learner presses Continue. F5–F7 only change the selection until then, and nothing can
  change a rating afterwards. Android rates, saves and moves on with a single tap.
- **The final rating is always correct, wrong or no count.** *Almost* is the program's
  judgement shown on screen; the learner turns it into one of the three. A card left
  unrated records nothing, so "skipped" does not exist.
- **What the record stores is not the rating.** A wrong held back by the wrong-answer
  ceiling and a *no count* both leave the counters unchanged, so a game reading the
  statistics delta could not tell them apart.
- **There is no event system to adapt.** No streams, notifiers or session controller
  exist in core or either shell. Each shell runs its own draw loop.

## Decision

**A game observes only committed ratings, one per card, at the shell's existing commit
point. Its rules are pure Dart in core: an immutable state and a function that returns
the next state from the current one and a rated attempt. The session page holds that
state, and a ui_kit strip draws it. There is no adapter, no coordinator, no event bus
and no correction event.**

- **A rated attempt** carries the question, the rating (correct, wrong or no count) and,
  in Level Learning, the level the question was asked at. A ceiling-held wrong is
  passed as wrong. *Almost* never reaches a game.
- **The state is the snapshot.** The strip draws whatever state it is handed. Animation
  follows the state and never decides anything; a round is won in the rules, not in an
  animation callback.
- **Nothing flows back.** No game value is read by question selection, evaluation,
  statistics or the end of a session, and no game value is ever stored in a deck, a mask
  or a statistics file.
- **The game's start input is empty for Tug of War.** It grows when a game that needs
  one (Territory's list of questions) is specified. The pure signature is cheap to
  change.

## Consequences

- **Exactly-once is free.** One apply per commit, and commits cannot be repeated or
  revised, so there is nothing to deduplicate, undo or replay.
- **Feedback arrives as the next card appears.** The game moves when the learner
  presses Continue, not at reveal. Whether the strip should also preview the selected
  rating before that is left to the playground. A preview would be the same pure
  function applied for display only, never stored.
- **Each shell adds one call at its commit point** and keeps the state with the session
  it already owns. When the commit code moves, the game call moves with it.
- **Android can reuse everything** but the call site: same rules, same strip, a level
  that is always empty.
- **A future correction feature would reopen this.** If ratings ever become editable
  after Continue, games will need a replacement event, and this ADR should be
  superseded rather than worked around.

## Alternatives rejected

- **The concept's adapter and coordinator.** They exist to translate and route an event
  flow, and there is none. Building one only to feed games would add a framework with a
  single caller per shell.
- **Reacting at reveal and correcting on change.** Livelier, but it needs undo for every
  game effect (round wins, resets, later territory and treasure), and it scores a rating
  the learner has not settled on yet.
- **Feeding games from the statistics delta** (the record's `RecordedAttempt`). It is
  already emitted, but it cannot tell a no count from a ceiling-held wrong, and it
  carries the record's meaning rather than the learner's.
- **Giving *Almost* its own game effect.** The learner already decides what an *Almost*
  was. Scoring it separately would put a second judgement on the screen beside theirs.

## Amendment (2026-12-17) — Territory is told the askable questions

Territory needs more than the start input this ADR foresaw. Its board is laid out for
the questions the session can ask, and that set changes while the session runs:
**Extend session** with a wider range, **Continue** after editing the setup, units
added or deleted while the session was suspended, and a *Difficult units only* session
whose flags change. A board fixed at the start would leave the new part of an extended
session out of the game.

- **A game may receive the session's askable questions**: once when the session
  starts, and again whenever the session page changes them. The page already computes
  that set at each of these points; it hands the game the result, as it hands it a
  rated attempt at Continue.
- **An update only adds or removes places.** A newly askable question gets an empty
  place; one that drops out before it was rated gives its empty place back; a rated
  question keeps its place and its state, unless its unit was deleted. An update never
  changes the state of a question that stays, so ratings remain the only thing that
  moves the game.
- **Questions are followed by content.** The game names questions by unit position,
  like the session's order. After deck edits the page carries the game's questions over
  with the same `UnitsChange` it uses for its order, so an edited unit keeps its place
  and its state.
- **Everything above still holds**: one apply per committed rating, nothing flows back,
  nothing is stored. Tug of War ignores the askable questions.

## Amendment (2026-12-22) — a game may be told which questions are mastered

On screen, a Territory board turned fully claimed in a Drill session while two of its
questions had not reached the mastery threshold yet: one correct rating made a question
correct, and the session was not done. In Drill mode and Level learning, mastery is what
ends a session, so a board that ignores it suggests an end that has not come.

- **A game may receive the session's mastered questions**: at every draw, beside the
  askable questions, the page tells the game which of the session's questions count as
  mastered, by the same rule that takes a question out of that mode's pool (Drill
  mode's mastery, Level learning's own). The page already decides this from the
  statistics to build the pool; it hands the game the result.
- **Only in modes that end on mastery.** Once through and Endless mode keep asking
  mastered questions, so mastery means nothing to their session, and the page tells the
  game nothing there. A game's rules may therefore differ by mode; Territory shows
  mastery only in Drill mode and Level learning, and a later game (Rally) may be played
  only in those modes.
- **The askable set is not used for this.** A question leaves the askable set for
  several reasons (mastered, a narrowed range, an unflagged unit, a mode change on
  Continue), and the game cannot tell them apart. Mastery is told, never inferred.
- **The game shows mastery and never decides it.** A wrong rating still moves the game
  at once; a question shows as mastered only while its latest rating is correct and the
  page says it is mastered.
- **Everything above still holds**: ratings are the only thing that scores, nothing
  flows back into drawing, evaluation, statistics or the end of the session, and nothing
  is stored. Tug of War ignores the mastered questions.
