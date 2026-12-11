# Statistics

The **Statistics** screen (**Statistics ▸ Show statistics**, `Alt+S` then `S`) reads
the same counters your sessions write to. The menu's **Manage difficult units** submenu
holds two commands for the flags of the open deck, described in
[Recomputing and removing flags](#recomputing-and-removing-flags). The screen has three tabs:
**Overview**, **Unit list**, and **Level Learning**.

Two rows sit above the tabs. The first holds the **Direction** switch — **Combined**,
**Direction 1** or **Direction 2** — and the **Current** / **All-time** scope control
described in [The two records](#the-two-records); in the **All-time** scope a
three-dot overflow button, **All-time actions**, joins them. The second holds the file
commands, which follow the scope: in **Current** they are **Load stats... / Save stats /
Save stats as... / Clear current stats...**, the same commands found on the
[File menu](03-managing-files.md#statistics); in **All-time** it holds nothing but
**Cancel**, because none of those commands acts on the record you are looking at.
**Load stats...** and **Clear current stats...** end a learning session that is running
or [suspended](06-learning-sessions.md#stepping-away-and-coming-back), because it must not
go on over numbers that vanished or were swapped for others. Both say so and ask first;
with no session, **Load stats...** asks nothing. What
happens to these counters when the deck itself
changes is covered under
[When the deck was edited elsewhere](03-managing-files.md#when-the-deck-was-edited-elsewhere).

## The two records

Every deck keeps two separate records of what you have answered, and all three tabs can
show either of them. The **Current** / **All-time** control chooses which one you are
looking at; the screen always opens on **Current**.

- **Current** — the working record. This is the one the program learns from: it decides
  which units go into the practice pool, which count as mastered, and where you stand on
  the [Level learning](07-level-learning.md) ladder. It is what **Load stats...** and
  **Save stats** read and write, and it is the record a session file holds — together
  with its **Statistics time**, the learning time since it was last cleared.
- **All-time** — the deck's whole history. It only ever grows: every answer you give is
  added to it as you give it, together with its time, and nothing else ever changes it.
  Loading a statistics file, merging another deck or clearing the current record leaves
  it exactly as it was. It decides nothing — no practice pool, no mastery, no ladder
  position — and the only figure of it shown during a session is its **Total time**, the
  learning time it holds. That time counts only from the program version that began
  keeping it, so it can be smaller than the deck's real history.

The all-time record is kept whether or not **Auto-save statistics** is switched on. That
option governs session files only; the lifetime record is written on every answer
regardless of it, into a file of its own named after the deck — `mydeck_alltime.sta`
in the `statistics` folder beside `mydeck.vok` — which is created the first time you
answer a question.

In the **All-time** scope, the **Level Learning** tab's level column reads as the
**last** level reached rather than a current one, because the lifetime record has no
current position on the ladder.

Occasionally the screen shows a standing warning in the all-time scope: **These all-time
statistics are no longer being saved: the file in the deck's statistics folder belongs
to another deck, or could not be read.** The program never overwrites a lifetime file it did not manage
to read, so from that point on your answers are counted on screen only. Opening the deck
again from where it now sits is what restores the recording.

## Clearing a record

Each record is cleared on its own, from its own scope, and neither clear touches the
other.

- **Clear current stats...**, in the **Current** scope, erases every recorded attempt in
  the working record after confirming, and sets its **Statistics time** back to zero.
  The all-time statistics are not affected, their **Total time** included — the
  dialog says so. This is the everyday reset: start the deck over without losing its
  history. With a learning session running or suspended, the dialog adds that the
  session ends; confirming ends it first and then clears.
- **Clear all-time stats...**, in the **All-time** scope, erases the deck's complete
  learning history. It is deliberately kept out of sight, because it is the one command
  in the program that destroys something you cannot rebuild by practising. It exists
  nowhere in the menu bar, and it is not on the screen either: open the three-dot
  **All-time actions** button beside the scope control and it is the single entry
  inside, marked with a warning symbol in the warning colour. From the keyboard, `Tab`
  reaches that button, `Enter` or `Space` opens it — the command takes the focus at once
  — and `Esc` closes it again unused.
- Choosing it asks first. The dialog **names the deck** whose history is about to go, so
  you can be certain which record you are destroying, and asks whether you **really**
  want this. Cancel holds the focus, so pressing `Enter` dismisses the dialog rather
  than confirming it; only clicking **Clear** goes through with it.

**Clearing the all-time record cannot be undone.** There is no copy to restore it from:
the numbers live in `<deck name>_alltime.sta` in the deck's `statistics` folder, and
confirming zeroes
that file, its **Total time** included. Your current statistics, your session files and the deck itself are
untouched, and answers given afterwards start accumulating a new history from zero. If
you want the old figures kept, copy that file somewhere else before you clear.

## Practising from the all-time record

The all-time record cannot decide what is practised — but you can hand it over to the
working record deliberately, when you want a run driven by the units you have got wrong
most across the deck's whole life.

Choose **Load stats...** and pick the deck's `_alltime.sta` file from the `statistics`
folder beside it. Because that file is
not an ordinary session file, the program warns you first, spelling out what happens:
the numbers replace the current statistics and decide which units are asked next,
further answers go to a **new** session file, and the all-time statistics themselves
stay untouched. Decline and nothing at all changes.

Accept and the practice pool is rebuilt from those figures. The record's **Total time**
comes along with them and becomes the **Statistics time** of the current statistics; the
all-time record keeps its own. The program will not offer
to auto-save into that file, and never treats it as the file **Save stats** writes to,
so no ordinary save can reach it. Meanwhile the lifetime record carries on accumulating
in the background exactly as it would have done anyway.

## The seven buckets

Every unit's accuracy sorts it into one of seven buckets, used throughout this screen:

| Bucket | Accuracy |
|---|---|
| Perfect | 100% |
| Good | 75–99% |
| Fair | 50–74% |
| Unsure | 25–49% |
| Very unsure | 1–24% |
| Never known | 0% (attempted, never correct) |
| Not yet practiced | No attempts recorded |

## Overview

Total units, practiced units, total attempts and correct attempts for the current
scope, then a table and bar chart breaking every unit down by bucket — count, percent
of all units, and percent of practiced units. Each bar is its row's share of all units,
like **% of all**: a full bar is the whole deck.

In the **Current** scope, **Statistics time** follows **Correct Attempts**: the learning
time the current statistics hold, the same figure as the
[session pill](06-learning-sessions.md#during-a-session). It is always shown here, whether
or not its pill is switched on for sessions, and the **Direction** switch does not change
it, because learning time belongs to the whole deck, not to a direction.

In the **All-time** scope the same place holds **Total time**: the learning time the
all-time statistics hold, the same figure as its
[session pill](06-learning-sessions.md#during-a-session), shown and left unchanged by the
**Direction** switch in the same way. It counts only from the program version that began
keeping it.

Below **Not yet practiced**, after a stronger line, the table counts the deck's
[difficult](06-learning-sessions.md#marking-a-unit-difficult) units. These rows are not
buckets: a difficult unit is still counted in its bucket too, so the buckets still add
up to the whole deck.

- **Difficult** — how many units are difficult.
- Indented beneath it, which flags make them so — **Manual flag only** (a flag),
  **Automatic flag only** (a sparkle) and **Both flags** (both side by side). Every
  difficult unit sits in exactly one of the three, so they always add up to
  **Difficult**.

Only **Count** and **% of all** are filled in, and their bars are drawn in the flag
colour rather than the buckets' colour. The rows follow the **Direction** switch, like
the unit list: under **Direction 1** or **Direction 2** they count that direction's
flags; under **Combined** a unit difficult in either direction counts once, and it is
under **Both flags** when it has a manual flag and an automatic flag anywhere, even in
different directions. The **Current** / **All-time** control does not change them,
because the flags belong to the deck, not to either record.

## Unit list — finding what to practice again

A sortable table of every unit: **Unit**, **Difficult**, **Question**, **Answer**,
**Attempts**, **Accuracy**. This is the screen to build a fresh deck out of exactly the
units giving you trouble:

1. Narrow the list — click a bucket chip to toggle it, `Ctrl`+click one to isolate it
   (`Ctrl`+click it again to show all buckets), or set explicit **Min %** / **Max %**
   bounds. Switch on **Difficult only** to show just the units difficult in the
   direction shown (see below); it combines with the bucket chips and the bounds, and
   is a plain on/off switch — `Ctrl`+click does
   nothing special to it.
2. **Select visible** to select everything currently shown, or click individual rows.
   **Clear selection** starts over. The buttons act only on selected units the list
   shows — including rows you would have to scroll to. A unit hidden by a filter stays
   ticked, but nothing is done to it until the filter shows it again.
3. **Save selected units** writes them out as a brand-new `.vok` deck — your current
   deck and its statistics are untouched; this only creates a new file. Each unit keeps
   its difficulty flags in the new deck, so **Difficult only**, **Select visible**,
   **Save selected units** gives you a deck of your difficult units, still flagged.

This works the same way in either scope, so a deck of lifetime problem units is built
exactly like a deck of this week's.

The **Difficult** column, **Difficult only**, **Mark selected** and **Unmark selected**
all follow the **Direction** switch above the tabs, because a unit is
[difficult](06-learning-sessions.md#marking-a-unit-difficult) in a direction.

- Under **Direction 1** or **Direction 2** they concern that direction only. The column
  shows the unit's flags there — a flag for your manual flag, a sparkle for the
  automatic one, both side by side for both — and hovering reads **Manual flag**,
  **Automatic flag** or **Manual and automatic flag**. **Difficult only** shows the
  units difficult in that direction, and sorting by the column ranks them by that
  direction's flags.
- Under **Combined** they mean either direction. The column shows every flag the unit
  has in either direction, and hovering names where each one sits, for example
  **Manual flag: Direction 1 · Automatic flag: Direction 1 and 2**. **Difficult only**
  shows a unit difficult in either direction.

To mark units in bulk, select them and press **Mark selected**: each gets your manual
flag in the direction shown — in both directions under **Combined** — and an automatic
flag it already has stays. **Unmark selected** removes both flags in the direction
shown, and every flag under **Combined** — "not difficult" means not difficult, as with
`F12` in a session. Under **Direction 1** or **Direction 2** the other direction is
never touched. The list shows the change at once and the
deck file is written straight away; like any flag change, this is not an edit, so the
deck's **Last edited** date stays as it was. With nothing selected, both say **No units selected.** and change nothing.

A note under the table flags when the figures **include the last level from Level
Learning** — level-0 results count toward these ordinary statistics too, so a unit
mastered there is not invisible here.

## Recomputing and removing flags

Two commands under **Statistics ▸ Manage difficult units** change the difficulty flags of
every unit in the open deck at once — that deck only. Each warns you first, naming the
deck, and changes nothing if you press **Cancel**. The deck file is written straight
away (a deck never saved takes its flags along with its first save), and like any flag
change neither counts as an edit: **Last edited** stays as it was. While the
**Unit editor** is open, both only ask you to leave it first — `F10` keeps your
changes, `Esc` discards them — because writing the deck would save your unfinished edits
with it.

- **Recompute automatic flags...** checks every unit against its
  all-time statistics again, by the rule in
  [Difficult units found automatically](06-learning-sessions.md#difficult-units-found-automatically).
  Each direction is judged on its own: where a unit meets the rule it has the automatic
  flag afterwards; where it no longer does, it loses it. This is the way stale automatic
  flags go, because the check at the end of a session only ever adds them. Manual flags
  are never touched. A deck made with **Save selected units** starts without
  statistics, so recomputing it may remove all its automatic flags. A message then
  reports how many flags were added and how many removed, counting each direction of a
  unit separately. If the deck's all-time statistics could not be read when it was
  opened, it says so and changes nothing, rather than judging every unit by statistics it could not see. It
  judges by the numbers set under
  [Difficult units](11-settings.md#difficult-units), and cannot be chosen while
  detection is switched off there.
- **Remove all manual flags...** removes every manual flag, in both
  directions, so you can start your own selection over. Automatic flags are never
  touched. A message reports how many were removed, counting each direction of a unit
  separately.

## Level Learning

A matrix with one row per level and one column per accuracy bucket, plus row and column
**Total**s, showing how your practice pool is distributed across both dimensions at
once. Click a cell to drill into the units it represents — the same unit list as above,
scoped to that level and bucket, with **Difficult only** and the marking buttons too,
following the **Direction** switch the same way; **Back** returns to the matrix.

This tab only has data once you have practised in
[Level learning](07-level-learning.md) mode.
