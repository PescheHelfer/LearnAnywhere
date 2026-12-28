# Core — glossary

The vocabulary `packages/core` owns. This is a glossary and nothing else: it says what a
term means and what it is not, never how it is implemented or what the product should
do. For the mechanism, see the ADRs; for the on-disk shape, see
[`../../docs/file-formats.md`](../../docs/file-formats.md).

Use these words as written. If a concept you need is not here, either you are inventing
language the project does not use, or there is a real gap worth adding.

## The two records

**Current statistics** — the working record of a deck. It is the record the program
learns from: it decides which units are asked, which count as mastered, and where the
learner stands on the Level-Learning ladder. It can be loaded, saved and cleared by the
learner. Also called *the working record* when contrasting it with the one below; never
"the session statistics", which collides with *session file*.

**All-time statistics** — the lifetime record of a deck. It holds everything ever
answered for that deck and only ever grows. It decides nothing — no pool, no mastery, no
ladder position — and none of its figures is shown during a learning session except its
**total time**. Also called *the
lifetime record*. In German it is **Allzeit-Statistik**; never "Gesamt-Statistik".

The two are separate records of the same deck, not two views of one. They can disagree
about a unit, and that is a fact about the domain rather than an inconsistency.

## The word "session"

Four things nearby carry the word, and only two of them are domain terms:

**Learning session** — one run of practice: the learner starts it, answers questions,
and ends it. A thing that happens, bounded in time. Stepping away from it is not ending
it: a session the learner leaves to do something else and comes back to is still the
same learning session (on the desktop, a *suspended session*). The learner-facing word is
*session* in English and **Sitzung** in German. Never *sitting*, a retired synonym the
English interface once used for the same thing.

**Session file** — a `.sta` file holding a snapshot of the **current statistics**,
written in the deck's **statistics folder** and named after the deck and the moment the
run began. A thing on disk. It is a snapshot, not a log: it records the state of the working record, not what
happened during one learning session. Several session files may therefore describe
overlapping history, and they are not a partition of the deck's past.

Two further uses are *not* domain terms and should never be introduced into prose:

- The working record's scope is spelled `session` in code and in the `.sta` format, for
  historical reasons — it predates the lifetime record. Read it as *current
  statistics*.
- "Session" in the ordinary computing sense (a process run, a connection) does not
  appear in this domain at all.

## Time

**Unit time** — how long the unit now in front of the learner has been there. It
starts afresh with every unit and belongs to nothing else; it is what a time limit is
measured against. It stands still while the learner is away from the session. In German
**Einheitszeit**.

**Session time** — the learning time of one learning session: the sum of the unit
times of the units the learner rated, each counted only up to a cap, beyond which the
learner is taken to have been away. A unit left unrated when the session ends adds
nothing, and time spent away from a suspended session adds nothing either. Learning time
belongs to the deck, not to a direction. In German **Sitzungszeit**. Formerly called
*sitting time* in English; never use that name.

**Statistics time** — the learning time held by the **current statistics**: every
learning session's time since that record was last cleared. It grows by exactly a
session's time,
travels with the working record into each session file, and goes back to zero only
when the working record is cleared. In German **Statistikzeit**. Not the time of one
learning session, and not a lifetime figure.

**Total time** — the learning time held by the **all-time statistics**: every learning
session's time since that record began, never reset. It only counts sessions since the
record
learned to keep time, so it can fall short of the deck's true history. In German
**Allzeit** — never *Gesamtzeit*, for the same reason the record is never
*Gesamt-Statistik*.

## Neighbouring terms these lean on

**Deck** — a `.vok` file and the units in it. The learner-facing word in English; in
German the catalogue says **Lern-Datei**. Never "vocabulary file" in English prose.

**Statistics folder** — the subfolder named `statistics` beside a deck, holding its
session files and its all-time statistics, and the only place they are looked for. The
name is fixed: lower case, never translated, the same on every platform. Android's
private library is the exception: there a deck's single statistics file sits beside it
and no statistics folder exists.

**Unit** — one entry in a deck: the fields that make a question and an answer, in either
direction. Statistics are recorded per unit and per direction.

**Equal group** — answer fields whose values may be given in any order, each given value
judged against the stored value it best matches. The stored value a given value was
judged against is its **paired** value. An equal group changes how an answer is judged,
never how the deck stores it: the solution keeps its own order.

**Question** — one unit in one direction: the thing a learning session asks. A unit
asked in both directions is two questions. In German **Frage**. Prefer it to "item" or
"scope item".

**Rating** — the learner's final say on a card they have answered or revealed:
**correct**, **wrong** or **no count**. It is fixed the moment the learner moves on, and
nothing changes it afterwards. It is not the program's own judgement of a typed answer:
*Almost* is a judgement and never a rating, because the learner turns it into one of the
three. In German **Bewertung**.

**Attempt** — one rated answer to one unit in one direction. Attempts are what move a
record's counters; nothing else does. A *no count* rating is therefore not an attempt.
A *wrong* rating stays a wrong rating even when a statistics setting stops it from
moving a counter.

**Mastery** — a unit having met the criteria that take it out of the practice pool.
Decided from the current statistics only: the hit rate reaches the mastery threshold
and, when the minimum-correct guard is on, the unit has at least that many correct
ratings. The guard counts correct ratings, never attempts, so only a correct rating
can make a unit mastered.

## Difficult units

**Difficult** — a unit the learner should drill again in a direction, whatever their
statistics say now. Difficulty belongs to a unit **in one direction**: a unit is
difficult in a direction when that direction carries a manual flag, an automatic flag,
or both, and nothing else makes it difficult. A unit can be difficult one way and easy
the other. Where no single direction is in view, a unit counts as difficult when either
of its directions is, and it is still one unit, never two. Difficulty travels with the
deck, so it outlives clearing either record. It belongs to **one copy** of the deck: two
learners who share a deck each have their own. In German **schwierig**; a flag is a
**Kennzeichnung** (*als schwierig gekennzeichnet*), never *Markierung*, which the German
interface already uses for text highlight.

**Manual flag** — the learner's own verdict that a unit is difficult in a direction.
Set and removed only by the learner; never by the program. It is the only record of that
verdict.

**Automatic flag** — the program's verdict that a unit is difficult in a direction,
judged from that direction's lifetime record alone against thresholds the learner can
set, never from how the rest of the deck is going. It is added when a learning session
ends, if the learner has not switched detection off, and removed only by the learner: by
recomputing the automatic flags, or by unmarking the unit in that direction, which says
"not difficult" and so removes both of that direction's flags. It can always be derived
again from the lifetime record, so losing one is not losing data.

**Last edited** — when a deck's units last changed: a field value or a unit's category,
or a unit added or removed. Changing a flag is not an edit, and neither is a change to
the deck's mask.

**Last learned** — when a deck was last practised, taken from the files in its
statistics folder. It is never stored as a date of its own.

**New version** (of a deck) — the same deck's content revised elsewhere, typically by
whoever shared it: on the same mask, with typos fixed or units added or removed. Taking
a new version keeps the learner's own flags and never adopts the flags the new version
arrived with. It is not a *merge*, which adds another deck's units to this one.

Avoid "label" for either flag: in this project a label is a piece of interface text.
Avoid "mark" as a noun for the manual flag; the learner *marks* a unit, and what that
leaves behind is a manual flag.

## Speech

**Spoken language** — the language a *field* holds, as a BCP-47 tag (`fr-FR`), stored in
the mask and carried with the deck to any machine. It says what the text *is*, not who
reads it: it is the same tag whether the field is the question, the answer or a remark,
and in either direction. In German it is **Vorlesesprache** — deliberately not *Sprache*,
which the Options menu already uses for the **interface language**, an unrelated setting
about the program's own labels. It is never a property of a direction or of a deck (see
[ADR-0003](../../docs/adr/0003-spoken-language-belongs-to-the-field.md)), never guessed
from a field's content, and never a voice.

**Voice** — one installed way of speaking a language, as the *machine* reports it. A
voice is a property of the machine and is never portable: it lives in that machine's
settings, is resolved afresh from a spoken language every time, and is never written into
a mask or a deck. A stored choice names an engine as well as a voice, because two engines
identify voices incompatibly. It is not the spoken language — several voices may speak
one language, and a language may resolve to no voice at all, which is silence with an
explanation rather than an error.

**Speech engine** — what actually makes sound: the seam (`TtsEngine`) core describes and
a shell injects an implementation of. Which engine is present is a fact about the host:
Windows and Android get `FlutterTtsEngine`, Linux gets `SpeechDispatcherEngine`, and any
other host is handed one that reports itself unavailable rather than none at all (see
[ADR-0004](../../docs/adr/0004-flutter-tts-first-linux-mute.md) and
[ADR-0008](../../docs/adr/0008-linux-speaks-through-speech-dispatcher.md)). An engine
whose service is missing — Linux without Speech Dispatcher — is still available and
reports **no voices**, so the learner is told what to install instead of seeing no speech
at all. It is not the voice it speaks with, and it decides nothing about *what* is said —
that is the policy's business, and the engine keeps no state between two utterances.

Speech is **presentation only**. Hearing a field is not an *attempt*: it moves no counter
in either record, and touches neither mastery nor the Level-Learning ladder.

## Games

**Game** — optional play that reacts to the **ratings** of a learning session and to
nothing else. It never changes what is asked, what is recorded, or when the session
ends: winning or losing decides nothing about learning. A learning session has at most
one game, chosen before it starts. The game lives exactly as long as that session and is
never stored. Choosing no game is simply the absence of one, not a mode of its own. In
German **Spiel**. Avoid "game session", "campaign" and "Classic".

**Round** — the unit of play in Tug of War: it ends in a win or a loss when the rope
reaches a **win line**, or at the **round limit**, and the next one starts at once. A
round says nothing about how many questions remain. Other games name their own chunks of
play; "round" is not a shared term. In German **Runde**.

**Win line** — the rope position, on either side, that ends a round at once: on the
learner's side a win, on the opponent's side a loss. In German **Siegeslinie**.

**Round limit** — the most ratings that count toward one round. When a round reaches it
without touching a win line, the side the rope stands on decides, and the middle is a
draw. A *no count* rating does not count toward it. Never call it a "cap": the cap is
learning time's. In German **Rundenlimit**.

**Territory** (the game) — a game played on one row of at most ten **territories**. Each
question of the session belongs to one territory, and each territory shows how many of
its questions the learner's latest rating has made correct or wrong, and in Drill mode
and Level learning how many are **mastered**. A repeated question
changes its own share and never adds one, so the board shows where the session stands,
not how much was answered. In German **Eroberung**.

**Territory** (one piece) — one hexagon of the Territory game: a fixed group of the
session's questions. The board is laid out when the session starts, for the questions
it can ask then (in Drill mode and Level learning a question already mastered is not
one), split as evenly as possible over at most ten territories, the larger ones first.
A question takes a place in the first territory with room left at its first rating, a
*no count* included, and keeps it for the rest of the session. Questions that become
askable later add places and never move one; a question whose unit is deleted leaves
its territory. In German **Gebiet**.

**Open** — a question of a territory that no correct or wrong rating has decided: not
met yet, or rated only *no count*. Its other states are **correct**, **mastered** and
**wrong**; a *no count* leaves the state as it was. Never "unanswered": a *no count* was
answered. In German **offen**.

**Mastered** (a question of a territory) — in Drill mode and Level learning, a question
whose latest rating is correct and which the statistics count as mastered; until then a
correct question stays **correct**. The game never decides mastery: the session page
tells it which questions are mastered, by the same rule that takes a question out of
that mode's pool. In Once through and Endless mode, which keep asking mastered
questions, no question is ever mastered on the board and a correct question counts as
the board's highest state. A wrong rating makes a mastered question wrong. In German
**beherrscht**.

**Claimed**, **advancing**, **contested**, **neutral** — the state of a whole territory,
decided in this order: contested when any of its questions is wrong; claimed when every
one is at the board's highest state (mastered in Drill mode and Level learning, correct
in Once through and Endless mode); advancing when some are correct or mastered and the
rest open or not yet at the highest state; neutral when all are open. A wrong is never
final, so a territory with every question wrong is contested, not lost. In German
**erobert**, **im Vormarsch**, **umkämpft**, **neutral**.

**Tally** (of a Territory board) — the legend beside the row: the board's questions
counted by state, mastered (Drill mode and Level learning only), correct, open and
wrong, each count beside a small territory in that state's colour (a **swatch**). Open
includes the questions not met yet, so the counts add up to the board's questions. It
counts questions, where the counts line under the row counts territories. It is a
legend, not a statistic, and it gives way wherever the row would no longer fit beside
it. In German **Übersicht**.

A game is presentation, like speech: a game result is not a measure of mastery, and no
figure of a game is a statistic. Territory may *show* mastery the statistics decided;
it never decides it.
