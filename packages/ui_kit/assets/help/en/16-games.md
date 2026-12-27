# Games

A learning session can come with a small game that reacts to how you answer. The game
only watches: it never changes which question is asked, how your answer is judged, what
is recorded in the statistics, or when the session ends. Winning or losing decides
nothing about your learning.

## Choosing a game

On **Practice setup**, the **Game** field next to **Mode** offers **None**, the default,
**Tug of War** and **Territory**. With **None** the session screen looks exactly as it
would if games did not exist.

The choice is remembered like the other setup fields: **Learn ▸ Learn with last
settings** uses it, and so does the next start of the program. A session keeps the game
it started with. When you change the field on **Practice setup** while a session exists,
**Continue** is unavailable until you either press **Start new session**, which plays the
new game, or set the field back; see [Setting up a
session](06-learning-sessions.md#setting-up-a-session). The other fields don't touch the
game: changed on **Practice setup**, **Continue** takes them, and the game and its round
carry on. **Extend session** with another game is a new session too. Both games work in
every mode, by the same rules in each.

## Tug of War

You and an opponent pull a rope. Every card you rate moves it:

- **Correct** pulls it one step toward you, **Wrong** one step toward the opponent.
- **No count** moves nothing, and does not count toward the round.
- How you rate a card is what counts, not the program's verdict: a near miss you accept
  with **Close enough** counts as correct, and a correct answer you rate **Actually
  wrong** counts as wrong. A wrong answer counts as wrong even when **Wrong-answer
  ceiling** keeps it out of the statistics.
- In Level learning every level counts the same.

A **round** ends as soon as the rope is four steps out: on your side you win it, on the
opponent's side you lose it. A round that reaches ten ratings without getting that far
is decided by the side the rope is on, and a rope in the middle is a draw. The next
round starts at once, with the rope back in the middle.

The rope moves when you press **Continue**, not when you pick a rating with `F5`–`F7`:
until you move on, you can still change your mind.

## Territory

The session's questions are ground to win. When the session starts, the questions it can
ask are split as evenly as possible over a row of at most ten hexagonal territories: ten
territories for ten questions or more, one per question below that. In Drill mode and
Level learning a question you have already mastered is not one of them.

- A question takes its place in the first territory with room left the first time you
  rate it, and keeps it for the rest of the session, so the territories fill from left
  to right in the order you meet the questions.
- Each question is **correct** or **wrong** by your latest rating, or **open** while no
  correct or wrong rating has decided it. **No count** leaves it as it was: a question
  rated **No count** the first time takes its place but stays open.
- In **Drill mode** and **Level learning**, which end once every question is mastered, a
  correct question is not yet **mastered**: it becomes mastered when the statistics
  count it mastered, by the same rule that takes it out of the questions the mode still
  asks (in Level learning, at free recall). Until then it is correct. A wrong answer
  makes even a mastered question wrong again; being mastered never turns a wrong or open
  question green. In **Once through** and **Endless mode**, which keep asking mastered
  questions, the board knows no mastered: correct is as far as a question goes.
- A question you meet again changes its own share and never takes a second place: answer
  a wrong one correctly and the territory wins it back.
- As in Tug of War, how you rate a card is what counts, a wrong answer kept out of the
  statistics by **Wrong-answer ceiling** still counts as wrong, every level of Level
  learning counts the same, and nothing moves until you press **Continue**.

The board follows the questions the session can ask when they change: **Extend session**
with a wider range, **Continue** on **Practice setup** after changing the settings or
the mode, a unit marked difficult or unmarked while **Difficult units only** is on, and
units added, edited or deleted during a break. Nothing that already has a place moves:

- A new question adds a place: a new territory at the end while there are fewer than
  ten, otherwise one more place in the territory with the fewest.
- A question that drops out before you rated it gives its place back. One you have rated
  keeps its place and state, as a question you mastered in Drill mode does. A correct
  question that drops out before it was mastered, after you narrowed the range for
  example, stays correct for the rest of the session.
- An edited unit's questions keep their places and states. A deleted unit's questions
  leave the board, and a territory left with no places disappears.

Each territory fills from the top with its correct questions and from the bottom, in red,
with its wrong ones, with gray for the open ones between. In Drill mode and Level
learning the top is green for the mastered questions, with blue beneath it for the
correct ones not mastered yet; in Once through and Endless mode correct questions are
green. Beneath the row, a line counts the territories by their state, for example
**Claimed 3 · Advancing 2 · Contested 1 · Neutral 4**:

- **Claimed**: every question of the territory is at the highest it can reach: mastered
  in Drill mode and Level learning, correct in Once through and Endless mode. So in Drill
  mode and Level learning the row turns all green only when the session is done.
- **Advancing**: some are correct or mastered, none is wrong, and not all have reached
  the highest yet. A territory whose questions are all correct but not all mastered is
  still advancing.
- **Contested**: at least one is wrong. A wrong is never final, so even a territory with
  every question wrong is contested, not lost.
- **Neutral**: all are open.

The line counts territories, never questions or attempts, so it is no statistic. A
session that ends early leaves the territories you never reached gray.

## The game strip

During the session a strip above the card shows the game. It stays put while the card
scrolls beneath it, and it is not shown on **Practice setup** or when the session is
finished. It sits on the session's own background and keeps to the card's edges, so the
picture stands over the card whether **Options ▸ Centred content frame** is on or off.

The strip shows a picture of the two teams. Your team, in green, pulls from the right,
the opponent's from the left, each behind its own line and flag, and the small flag on
the rope shows where it stands against the dashed marker in the middle.

With **Territory**, the strip shows the row of territories instead, starting at the
card's left edge, with the line that counts them beneath it. Both change when you press
**Continue**. Each territory is a hexagon outlined in the text colour, and thin lines in
the same colour separate its green, blue, gray and red, so the zones stay apart without
relying on colour. Each zone's area matches its share of the territory's questions, and a zone
with even one question always stays visible. Point at a territory, or touch and hold it,
for a tooltip that counts out what it holds, top to bottom as the picture shows it, for
example **Territory 4**, **8 questions**, **2 mastered**, **1 correct**, **3 open** and
**2 wrong**; the mastered line appears only in Drill mode and Level learning. Each of its
zone lines starts with a small territory in that zone's colour. A territory's outline
thickens while the pointer rests on it, and a screen reader reads each territory out the
same way. Territories never take the keyboard focus, so typing your answer and the rating
keys work wherever the pointer rests.
Where the counts line does not fit, it shortens to four coloured hexagons, each with its
count: filled green for claimed, a green outline for advancing, red for contested and gray
for neutral. A screen reader reads each of them out in words.

To the right of the row, a tally counts the questions of all territories by zone, each
count with a small territory in its zone's colour: in Drill mode and Level learning
**mastered**, **correct**, **open** and **wrong**, for example 11 **mastered**, 11
**correct**, 9 **open** and 9 **wrong**; in Once through and Endless mode **correct**, in
green, **open** and **wrong**. **Open** also counts the questions not asked yet, so the
counts always add up to the board's questions. The tally changes when you press
**Continue**, like the counts line. Where two lines of its text fit beside the picture,
at **Medium** and **Large** for example, it takes two rows; otherwise one line. It is
only a legend and gives way: where the row would no longer fit beside it, the tally
disappears, and it never makes the picture smaller. The compact strip has no tally. A
screen reader reads it as one item, for example **Questions: 11 mastered, 11 correct, 9
open, 9 wrong**.

When you press **Continue** the rope slides to its new place. When a round ends, it slides
on to the line, the winners jump for joy (after a draw the marker in the middle pulses),
and then it goes back to the middle. None of this ever holds you up: the line beneath
shows the new score at once, and if you move on before the picture has caught up, it
heads straight for the latest position.

With Territory, pressing **Continue** moves the territory you just changed to its new
fill, while its outline lights up for a moment: green for a correct answer, red for a
wrong one. The correct answer that masters a question moves its territory straight to
green, with the same green light. A question rated again the same way changes no fill,
so its territory's outline only pulses faintly; **No count** shows nothing. Territories
that appear or leave because the questions the session can ask have changed take their
place at once, and so does a question that turns mastered or back without an answer of
its own, after you changed **Mastery threshold (%)** on **Practice setup** for example.
This never holds you up either: the counts line changes at once, and the next card
does not wait for the row.

Beneath the picture a line reads the game out in three parts: the round on the left, for
example **Round 3**; in the middle one mark for each of the round's ten ratings; and on
the right the rounds won, lost and drawn so far, for example **Won 2 · Lost 1 · Drawn
0**. The marks are a circle in your team's colour for each correct, a square in the
opponent's colour for each wrong, and an empty ring for each rating still to come. Point
at them for a tooltip that counts them out. Where the words do not fit, the round
shortens to **R3** and the score to a trophy, a cross and an equals sign with the rounds
won, lost and drawn. A screen reader reads the whole line out in words.

The picture is as tall as **Picture size** says, and it keeps that height when you zoom;
the text beneath it follows the zoom. In a window too short for the size you chose, the
strip takes the next smaller size that fits. In a narrower window the picture gets
narrower before anything else gives way. Territory's hexagons keep their size instead: in
a narrower window the gaps between them tighten first, then the row takes the next
smaller size, and below **Small** the strip turns compact.

In a window too short even for **Small**, or narrower than 280 pixels (more when you zoom
in), the strip turns **compact** by itself: the picture and the marks give way, and one
line remains. It starts with a small gauge, a row of dots from the opponent's line to
yours with the rope's place in the colour of the rope's flag, followed by the score, for
example **Round 3 · 5/10 · Won 2 · Lost 1 · Drawn 0**, with the ratings the round has
used of its ten. In a narrow window the text shortens to **R3 · 5/10**, followed by the
trophy, the cross and the equals sign. With Territory, the compact strip shows the
territories in miniature, followed by the line that counts them, shortened to the coloured
hexagons where the words do not fit.

The game lasts as long as its session. It survives [stepping
away](06-learning-sessions.md#stepping-away-and-coming-back) and comes back with the
card, and **Extend session** carries on the same game, with the same round or the same
territories. It ends with the session, and nothing about it is saved. When the session
reaches its end, the game's result is shown in a box of its own below **Extend
session**: Tug of War's rounds, or Territory's final row with its counts; see
[Finishing](06-learning-sessions.md#finishing). A session ended any other way, with
**Start new session** for example, shows no result.

## Less motion or less picture

**Options ▸ Games...** has two switches and a choice for the strip, described under
[Settings](11-settings.md#games). They apply to Tug of War and Territory alike:

- Switch **Animate games** off and the picture jumps to each new position, with no
  sliding and no celebration. It does the same when your operating system is set to turn
  animations off. Territory's row then takes each new fill at once, and no outline
  lights up.
- Switch **Compact game strip** on and the strip always shows only its line of text, as
  it does by itself in a small window.
- Set **Picture size** to **Small**, the default, **Medium** or **Large** for a lower or
  taller picture. A window too short for it shows the next smaller size that fits.

None of them changes the game itself: the score is the same either way.
