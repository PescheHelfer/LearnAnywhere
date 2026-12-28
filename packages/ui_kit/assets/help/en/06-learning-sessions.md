# Learning sessions

A session is you being asked cards, one at a time, from the deck you have loaded.
Everything about how a session picks and presents cards starts on the **Practice
setup** screen (**Learn ▸ Practice setup**, `Alt+L` then `P`).

## Setting up a session

| Setting | What it does |
|---|---|
| **Direction** | Which of the mask's two directions to be asked in, or **Both** to mix them |
| **Mode** | **Level learning**, **Drill mode**, **Endless mode** or **Once through** — see below |
| **Game** | Beside **Mode**: **None**, or **Tug of War** or **Territory** to play a small game that reacts to your ratings and decides nothing — see [Games](16-games.md) |
| **Entry level** | Level Learning only — caps how much support a newly seeded unit may start with; see [Level learning](07-level-learning.md) |
| **Shuffle units** | Ask in random order instead of deck order |
| **Difficult units only ({count})** | Ask only the units that are difficult, each only in the direction it is difficult in, in every mode; the count shows how many there are — see [Asking difficult units only](#asking-difficult-units-only) |
| **Mastery threshold (%)** | Drill mode only — a unit counts as mastered once its correct rate reaches this |
| **Require typed answers** | Off, cards wait for you to judge yourself instead of typing; hidden for Level learning, which always requires typing |
| **Start unit** / **End unit** | Restrict the session to a range of the deck; clearing either field expands it to the first/last unit. The **Use all units ({count})** button above them sets both to the whole deck in one click. The range is remembered for each deck — see below |

Press **Start session** to begin. While a session exists — running, or
[suspended](#stepping-away-and-coming-back) — this screen offers two buttons in its
place. **Continue** (`F3`) takes you back to the card you left, and the session carries
on with the settings as they now stand here, together with its game and its **Session
time**:

- A wider range, **Difficult units only** switched off or a higher **Mastery threshold (%)**
  brings more units into the session. **Once through** asks the ones it has not asked
  yet and never asks a unit twice; a narrower scope leaves out what it no longer covers.
- Another **Mode** starts drawing afresh in that mode, as **Extend session** does: the
  card you left is set aside unrated. Switching to **Level learning** over statistics
  from another mode asks the same question as starting it would.
- Settings that leave nothing to ask, such as **Difficult units only** with no difficult
  unit, make **Continue** unavailable, as they do **Start session**.

**Start new session** ends the session and starts a new one with the settings as they now
stand here; its tooltip says so, and that the statistics are kept.

**Game** is the exception: a session keeps the game it started with, so when you pick
another game here, **Continue** is unavailable, and so are `F3` and **Learn ▸
Continue**. A note below the buttons says why. **Start new session** starts the new
game; setting **Game** back to the session's own game brings **Continue** back.

**Learn ▸ Learn with last settings** skips this screen and starts a session straight
away, with the choices you last made here. While a session exists the entry reads
**Learn ▸ Continue** and takes you back to its card instead.

Each deck on your **Recent decks** list remembers its own **Start unit** and **End
unit**, even after you close the program. Opening the deck again — with **Load
deck...**, from **Recent decks**, or by taking a new version with **Update deck from new
version...** — brings its range back, both on this screen and for **Learn with last
settings**. A deck that has fewer units than before has its range cut back to fit; if
even the start unit no longer exists, the deck opens with all its units. **Save deck
as...** takes the range along to the new file. **Clear units from memory...** and **Load
mask...** always start at the full range. A deck that drops off the **Recent decks** list
forgets its range.

When **End unit** is the deck's last unit, it stays the last unit as the deck grows:
units added in the unit editor, with **Add/merge deck...** or by **Update deck from new
version...** are taken into the range, also after a restart. That holds whether you typed
the number or it was already there. An **End unit** before the last unit stays where you
put it.

If every unit in the remembered range is already mastered, **Learn with last settings**
goes straight to the [end of the session](#finishing), where **Extend session** brings
you back here to widen the range.

## The four modes

- **Level learning** walks each unit down a ladder of decreasing support until you can
  produce it from nothing. This mode has a chapter of its own:
  [Level learning](07-level-learning.md).
- **Drill mode** keeps a pool of every unit that is not yet **mastered** — correct rate
  at or above your mastery threshold, and with the **Minimum-correct guard** on, enough
  correct answers — and asks from that pool until it is empty. The pool is recomputed
  from your statistics every time, so raising the threshold, or widening the unit range,
  brings items back in without losing anything you already recorded. You can stop
  mid-session and resume later, even after restarting the program.
- **Endless mode** picks randomly from the whole range for as long as you keep going;
  nothing is ever removed from the pool.
- **Once through** asks every in-range unit exactly once, then finishes.

If the statistics you already have were recorded under a different mode — specifically,
on the other side of the Level-Learning/non-Level-Learning divide — starting a session
asks first: **keep statistics** and carry on as-is, **use for levels** (seed each unit's
starting level from its existing accuracy), or **start fresh** (clears everything,
including Level-Learning progress — this cannot be undone).

## During a session

The header reads **"Unit {index}/{total}"**. Below it:

- **Prompt** — the question fields for this direction.
- An input box for **Your answer**, if **Require typed answers** is on; otherwise the
  card waits for you to judge yourself.
- **Remarks**, if the mask has any fields with that role.

Press `F3` or `Enter` to **Check**. What happens next depends on whether your answer
matched — covered in full in [How answers are judged](08-answer-evaluation.md) — but in
every case you then either continue automatically or choose how to rate the attempt
from a row of buttons (`F5`/`F6`/`F7`) shown right after **Continue** and **Cancel**, so
both groups stay within reach of each other. On a narrow window the rating buttons drop
to a line of their own rather than being cut off.

Within each group the buttons run in the order of their keys, and **Cancel** comes last
in its group: **Continue** (`F3`), **Read aloud** (`F4`), the answer view switch (`F9`)
and **Cancel** (`Esc`); then the rating buttons (`F5`/`F6`/`F7`); then **Difficult**
(`F12`) on its own. Before the answer is shown the row reads the same way: **Less help**
and **More help** in [Level learning](07-level-learning.md), **Read aloud** where there is
something to read, **Check**, **Reveal** or **Hide & type** (`F10`) and **Cancel** in one
group, then **Difficult**. A group never splits across lines.

`F10` **Reveals** the card without you answering, if you would rather see it than guess.
`F9` cycles what the answer area shows: **Correction** (your answer with differences
highlighted against the solution) → **Solution** → **Your answer** → **Correction**. A
correct answer typed exactly as stored opens on **Solution** instead, and its cycle
leaves **Correction** out: **Solution** → **Your answer** → **Solution**. See
[How answers are judged](08-answer-evaluation.md#the-three-outcomes).

A small speaker icon beside a field reads that field aloud. It appears wherever the mask
allows the field to be spoken and its value is on screen — so the prompt can be heard
straight away, and the answer once you have checked. See
[Speech](15-speech.md#hearing-a-field).

With **automatic speech** switched on, the answer reads itself out at every reveal,
right or wrong, and `F4` reads it again whenever you want it — see
[Reading the answer automatically](15-speech.md#reading-the-answer-automatically).
The **Read aloud** button does the same with the mouse. It is there exactly when `F4`
would read something: once the answer is on screen, if the mask lets an answer field be
spoken and your computer can speak at all.

A live panel tracks **Attempts**, **Mastered**, **Remaining**, **Accuracy**, **Unit
accuracy** — the current unit's own figure — and, if enabled in
[Settings](11-settings.md#learning-options), **Unit time**: how long the current unit has
been on screen. With a **Time limit (seconds)** set, a tone sounds and the pill is
highlighted once a unit reaches it; the session goes on.

**Session time**, also switched on in [Settings](11-settings.md#learning-options), is how
long you have been learning in this session. Every unit you rate adds its unit time — a **No
count** rating too, and a card you rate yourself without typing — but one unit adds at
most five minutes: beyond that you are taken to have been away, while **Unit time** keeps
showing the real figure. The pill ticks every second while a unit is on screen — whether
or not **Unit time** is shown — and rating the unit does not make it jump. A unit left
unrated when the session ends adds nothing, even though the pill was already counting it.
While the session is [suspended](#stepping-away-and-coming-back) the pill stands still, so
time away is never counted. **Extend session** carries on with the same session; **Start
new session**, and **Start session** or **Learn ▸ Learn with last settings** after a
session has ended, begin a new one at zero, in any mode. Session time is never stored.

**Statistics time**, switched on in [Settings](11-settings.md#learning-options) as well,
is the learning time the current statistics hold: every session since they were last
cleared, counted exactly like **Session time** — it grows by just what the session adds,
ticks along with it, does not jump when you rate, and a unit you leave unrated adds nothing
to it either. Unlike the session, it is kept. Each answer saves it together with the
statistics, so it is still there after you close and reopen the program; loading a session
file brings back the time that file holds; and it goes back to zero only when the current
statistics are cleared, as **Clear current stats...** does. It is one figure for the whole deck, whichever direction you are asked. The
[Statistics](09-statistics.md#overview) screen shows the same figure after **Correct
Attempts**.

**Total time**, the last of these options in [Settings](11-settings.md#learning-options),
is the learning time the deck's [all-time statistics](09-statistics.md#the-two-records)
hold: every session since that record began keeping time, counted exactly like **Session
time** and ticking along with it. It is the one figure of the all-time statistics shown
during a session. Each answer saves it into the deck's all-time file, a **No count**
rating too; clearing the current statistics leaves it alone, and only **Clear all-time
stats...** sets it back to zero. All-time files written by earlier versions of the program
hold no time, so **Total time** counts only from the version that began keeping it and can
be smaller than your real history with the deck. If the all-time file cannot be written,
it misses the time exactly as it misses the answers, and the session goes on. The
[Statistics](09-statistics.md#overview) screen shows it after **Correct Attempts** in the
**All-time** scope.

**Attempts**, **Mastered**, **Remaining** and **Accuracy** each describe **the whole deck,
in the direction this session asks** — not only what you answered in this session, and not the unit range. (The
readouts after them are deliberately narrower: **Unit accuracy** is about that one unit,
**Unit time** times that one unit, starting afresh with each, and **Session time** covers
this session alone. **Statistics time** and **Total time** are the ones that go wider: the
whole deck, in both directions together.) Restricting the range
narrows what you are asked, never what is counted, so the four figures standing side by
side always describe
the same population: a session on units 5–10 of a 200-unit deck still reports **Mastered**
and **Remaining** out of all 200 (**Remaining** then adds a second figure, below). With
one of the mask's two directions chosen under **Direction** they cover that direction
alone; with **Both**, every unit in both directions.

**Remaining** adds a second figure when the session asks less than the whole deck — a
unit range, or [Difficult units only](#asking-difficult-units-only): **Remaining: 120 (4)**
means 120 questions of the deck are not yet mastered, and 4 of them are in what this
session asks. That second figure is the one to watch: Drill mode ends with everything
mastered exactly when it reaches 0. Whether it is shown is decided when the session
starts, so the readout keeps its shape until the session ends. Both figures count questions, so
with **Both** a unit counts once per direction. Level Learning has no **Remaining**.

Hover over any of these readouts to read what it counts.

**Attempts** and **Accuracy** are read from the deck's statistics — they are not counters
for this session. They open on whatever the deck has already recorded, keep their value
when you leave a session and start another, and are still there after you close and reopen
the program. That makes them the same figures the [Statistics](09-statistics.md) screen
reports as **Total Attempts** and **Correct Attempts** when its **Direction** switch matches the
session: **Combined** for a **Both** session, **Direction 1** or **Direction 2** for a
single-direction one. (The screen opens on **Direction 1**, so switch it to compare.) There
is only one set of numbers to trust. Loading another deck shows that deck's own totals and
nothing from the previous one. An attempt rated **No count** records nothing, so it does
not move them either.

## Stepping away and coming back

`Esc` takes you to the workspace without ending the session: it is **suspended**, kept
exactly as you left it — the card on screen, whether its answer was shown, what you had
typed, the questions still to come in their order, and **Session time**. Going to any
other screen in the middle of a session does the same: the unit editor, **Statistics**,
the **Lexicon**, the options screens. **Learn ▸ Continue** brings you back to the card
you left, and so does **Continue** on **Practice setup**. **Once through** goes on with
the next question in its order, not with the first.

If you change the deck while you are away, in the unit editor for example, the session
takes in the changes when you come back:

- The card you left keeps its place, even when units were added or deleted before it.
  If you edited its unit, it starts again from its question with the new content, and
  nothing is recorded for the answer you had begun. If you deleted it, the session goes
  on with the next question.
- **Once through** keeps its order. It skips questions whose unit you deleted, and units
  you added wait for your next session.
- **Drill mode** and **Level learning** ask from the deck as it now stands, so added and
  edited units take part as they would in a new session. A unit range that reached the
  last unit still does, so units added at the end of the deck fall inside it.
  **Endless mode** takes in added units once it has been through its range.

A changed field or category counts as an edit. Marking a unit difficult, or unmarking
it, does not.

While you are away the session's keys do nothing, nothing is read aloud, and **Unit
time** stands still; it carries on from where it stopped when you come back. It also
stands still while a dialog is open over the card, the **User guide** (`F1`) included.
**Session time** therefore counts only time spent learning.

A session really ends only when:

- nothing is left to ask (see [Finishing](#finishing));
- you press **Start new session** on **Practice setup**;
- another deck replaces the open one;
- you confirm **Clear current stats...** or **Load stats...** (see
  [Statistics](09-statistics.md)). **Clear all-time stats...** does not end it;
- you close the program. A suspended session does not survive closing the program.

Everything that waits for the end of a session waits for this real end, among them
[difficult units found automatically](#difficult-units-found-automatically): stepping away
adds no automatic flags. In Drill mode even an ended session loses nothing, because the
pool is rebuilt from your statistics the next time you start.

## Marking a unit difficult

When a unit gives you trouble, say so the moment you feel it: press `F12`, or click the
**Difficult** button beside the session's other buttons. That works while you are
answering and after the answer is shown, and it never rates, reveals or moves on — the
card stays exactly where it was.

A unit is difficult **in a direction**: a word can be hard to produce and easy to
recognise. `F12` and the button always act on the direction you are being asked right
now, and leave the other direction exactly as it was.

A unit that is difficult in the direction being asked shows a badge on its header line.
It says nothing about the other direction. The badge shows who flagged it — a flag icon
for your manual flag, a sparkle for the automatic one, or both — followed by
**Difficult**. Hover over it to read which:

- **Manual flag** — you marked it.
- **Automatic flag** — the program found it hard from the unit's all-time statistics
  (see [Difficult units found automatically](#difficult-units-found-automatically)).
- **Manual and automatic flag** — both.

The **Difficult** button is filled while the unit is difficult in the direction being
asked. Pressing `F12` (or the button) there removes its difficulty in that direction
altogether — the automatic flag as well as your own — because "not difficult" means not
difficult. Where the unit is not difficult in that direction, it sets your manual flag
for it.

If the unit carried an automatic flag in that direction, a press made by mistake can be
undone: `F12` then cycles through three states. The first press leaves no flag, the
second sets your manual flag, and the third brings back the flags the first press
removed, exactly as they were — the automatic flag, or your manual and the automatic flag
when it had both. A fourth press starts over. Bringing the program's own flag back does
not count as setting it by hand. The cycle lasts while the card is on screen; when the
unit is asked again later, it starts from the flags the deck then holds. A direction
without an automatic flag simply switches between no flag and your manual flag.

The flag belongs to the unit and is stored in the deck file, so clearing either kind of
statistics does not remove it. It is written to the file **at once**, not at the next
save, so a forgotten save or a crash cannot lose your verdict. Two things follow from
that:

- Marking a unit is not an edit: the deck's **Last edited** date on the workspace does
  not change.
- The whole deck file is written, so any change you made in the unit editor during the
  same session is saved along with the flag — and that change does move **Last edited**.

If the file cannot be written — it is read-only, or its folder is gone — a message names
the file and the session carries on. The flag is kept in memory only: use **File ▸ Save
deck** once the file can be written again, or the change is lost when you close the
program.

Older versions of Learn Anywhere open a deck with flags, but drop every flag if they
save it. Update every computer on which you edit your decks.

## Difficult units found automatically

Whenever a learning session really ends — nothing left to ask, you press **Start new
session**, another deck replaces it, or you close the program (see
[Stepping away and coming back](#stepping-away-and-coming-back)) — Learn Anywhere looks
through the deck for units you keep getting wrong and
gives them the automatic flag. The rule is: a unit is difficult when you have answered
it wrong **at least twice** and **at least a third of the time**, and — if you have never
answered it correctly — only once you have tried it **at least six times**. Those are the
defaults: you can change all three numbers, or switch the check off, under
[Difficult units](11-settings.md#difficult-units).

- It judges each unit by its own **all-time statistics** alone, never by how the rest of
  the deck is going, so clearing the current statistics does not blind it, and a deck
  you have never practised gains no flags.
- Each direction is judged on its own statistics, and the automatic flag is set only in
  the direction that meets the rule; a unit hard both ways gets it in both.
- Level Learning answers count only when given at level 0, free recall; answers with
  support on the lower levels do not.
- It only ever adds flags. A unit you have since learned keeps its automatic flag until
  you remove it — with `F12`, with **Unmark selected** in the
  [unit list](09-statistics.md#unit-list--finding-what-to-practice-again), or for the
  whole deck with
  [Recompute automatic flags...](09-statistics.md#recomputing-and-removing-flags).
- The deck file is written only when a flag was added, and like marking a unit that is
  not an edit: **Last edited** does not change. If the file cannot be written, a message
  names it; your statistics are not affected.

## Asking difficult units only

Switch on **Difficult units only** on the setup screen to be asked just the units that
are difficult — those with either flag, yours or the program's. Each unit is asked only
in the direction it is difficult in: with **Both** directions, a unit that is difficult
only one way is never asked the easy way round. It works in every mode: it narrows
whatever the mode would ask, within the unit range. The flags outlive the statistics, so
you can clear the statistics for a fresh run and then drill only the words that gave you
trouble, in the same deck.

- Mastering a unit takes it out of the session as usual, but does not take its flag
  away. When you are sure you know it, unmark it with `F12`.
- A unit you unmark with `F12` during the session is not asked again, and unmarking the
  last one ends the session with "No difficult units left to ask." rather than claiming
  you mastered them all.
- **Attempts**, **Mastered** and **Accuracy** still describe the whole deck, just as they
  do when you restrict the unit range; **Remaining** shows the deck's figure followed by
  what this session has left, such as **Remaining: 120 (4)**.
- If no unit in the range is difficult in the chosen direction, the setup says so and
  **Start session** stays unavailable until you switch the option off, widen the range,
  choose another direction or mark a unit. While you are typing in **Start unit** or
  **End unit** it waits until you leave the field or press `Enter`, so the 5 on the way
  to 50 is not judged on its own.
- The option shows how big the session will be, in units: **(3)** when the range holds
  every unit that is difficult in the chosen direction (always so after **Use all units
  ({count})**), **(1/3)** when the range leaves some out — one of the deck's three. With
  **Both** a unit difficult either way counts once. The count follows **Start unit**,
  **End unit** and the direction as you change them, and its tooltip spells it out.
- The option is remembered with the other setup choices.

## Finishing

Once through and Drill mode both end when there is nothing left to ask —
Drill mode with everything mastered, Once through after the last unit. A session on
[Difficult units only](#asking-difficult-units-only) that runs out because you unmarked
the last difficult unit says "No difficult units left to ask." instead. Either way you
can press **Extend session** (or `Enter`) to keep going past the end rather than stopping
there.

The end of the session keeps the row of figures you were watching above the card, with
the same pills and the same time pills, as they stood after your last answer. Below
them come the message, **Extend session** and **Close** (`Esc`), which takes you back to
the workspace.

With [Tug of War](16-games.md#tug-of-war), a box of its own follows, titled with the
game's name, **Game: Tug of War**. It shows **Rounds won**, **Rounds lost** and **Rounds
drawn**. When the last round was started but not finished, the box adds a line for it by
the side the rope is on: **Unfinished round: you are ahead**, **Unfinished round: you
are behind** or **Unfinished round: level**. That line only shows where you stopped:
**Extend session** carries on the same round from there. Pick another **Game** before
starting again and it is a new session instead: the new game, or none, and **Session
time** from zero. A round without a single rating
yet is not a round and gets no line.

With [Territory](16-games.md#territory), the box is titled **Game: Territory**. It shows
the row of territories as the session left it, standing still, at the **Medium**
**Picture size** whatever the strip used, with the tally of their questions beside it
and the line that counts them under it, for example **Claimed 3 · Advancing 2 ·
Contested 1 · Neutral 4**. Point at a territory for its tooltip, as in the strip. In a
window too narrow for the tally beside the row, the box leaves the tally out; too narrow
for the row itself, it shows the territories in miniature beside the counts instead, as
the compact strip does.

The game's result never counts toward your statistics, and with **Game** set to **None**
there is no box.

Reaching the end ends the session, so once you leave this screen there is nothing to come
back to: **Learn ▸ Learn with last settings** then starts a new one.
