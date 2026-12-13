# ADR-0001 (desktop) — Leaving the Learn screen suspends a session instead of ending it

**Status:** accepted (2026-12-07)
**Scope:** `packages/desktop` only. No file format changes. Android's back button and
backgrounding are left for the Android companion's own decision. The terms *suspended
session* and *session time* are pinned in [`../../CONTEXT.md`](../../CONTEXT.md) and
[`../../../core/CONTEXT.md`](../../../core/CONTEXT.md).

## Context

Until now, any departure from the Learn screen ended the learning session. That
included Esc, opening the unit editor to fix a typo, looking at Statistics or the
Lexicon, and changing a setting. Coming back started a new session: Once through began
again at its first question, session time went back to zero, and the card in front of
the learner was gone. Drill mode lost little, because its pool is rebuilt from the
statistics, but every other mode lost its place.

Games ([ADR-0009](../../../../docs/adr/0009-games-see-only-committed-ratings.md)) made
the cost visible: a game lives exactly as long as its learning session, so a quick look
at the editor would have thrown away a game in progress. The learner wants to step away
and come back to the same session, game and readouts consistent with each other. Being
able to resume after the program closes is not required.

## Decision

**Esc and every detour off the Learn screen suspend the learning session, keeping it in
memory exactly as it was: the card, the order, session time and the game. Learn ▸
Continue and the setup screen's Continue resume it. A session ends only on natural
completion, Start new session, another deck, clearing or loading the current
statistics, or closing the program.**

- **Practice setup offers both Continue and Start new session.** A tooltip on Start new
  session says it ends the current session and keeps the statistics.
- **Continue takes the setup as it now stands, except the game** (2026-12-13). The game
  sees only ratings (ADR-0009), so range, mode or Difficult units only can change under
  it: an ordered mode keeps what it asked and asks the rest of the new scope, and a new
  mode draws afresh, as Extend session does. A changed Game makes Continue unavailable,
  because a game covers a whole session; Extend session with another game is a new
  session. Before this, Continue silently dropped every setup edit.
- **Clearing or loading the current statistics ends the session**, whether it is running
  or suspended. Its confirmation says so. A game must never outlive the statistics it
  was played against. Clearing the all-time statistics decides nothing and ends nothing.
- **Time stands still while away.** The current card's unit time pauses and resumes on
  Continue, so session time holds only time spent learning.
- **Deck edits are picked up on resume.** An edited card shows its new content, and a
  deleted one gives way to the next question. Once through skips removed questions and
  leaves new units for a later session. Drill, Level Learning and Endless see the
  change through their recomputed pools.
- **Everything that waits for a session's end waits for the real end**, difficult-unit
  detection included.

## Consequences

- **Automatic difficult flags arrive later.** A learner who suspends and looks at the
  unit list sees no new automatic flags until the session really ends. In exchange, a
  resumed *Difficult units only* session never gains questions halfway through.
- **"Session" now spans detours.** Session time, the game and the card all belong to one
  session that may have been left and resumed several times. The English interface's
  *sitting time* becomes *session time* (German *Sitzungszeit* already said so), and
  the user guide's promise that "nothing is kept once you leave" no longer holds.
- **More state outlives the Learn screen.** The page can no longer be the sole owner of
  a running session, because leaving the route disposes it. The state must be handed to
  something that survives the detour and handed back on Continue.
- **A suspended session can be very old.** Nothing expires it while the program stays
  open. A learner who returns after hours resumes mid-card, which is the point.

## Alternatives rejected

- **Keep only the game across a detour.** The smallest change, but Once through would
  restart at its first question while the game carried on mid-round. That is exactly
  the inconsistency between game and readouts the learner asked to avoid.
- **Ask "Continue or start new?" on every return.** A dialog in the path of every
  return, for a choice the setup screen's two buttons already offer.
- **An explicit End session command, with Esc still ending.** Esc is the key a learner
  presses to step away, and losing the session to it is the complaint.
- **Run detection on every suspend.** Flags would show up sooner, but a suspended
  *Difficult units only* session could grow while the learner was away, and automatic
  flags are defined as added "when a learning session ends".
- **Persist the session across restarts.** It would need a new file and a resume policy
  for decks changed outside the program, which is not worth it for a need the learner
  did not have.
