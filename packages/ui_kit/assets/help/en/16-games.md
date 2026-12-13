# Games

A learning session can come with a small game that reacts to how you answer. The game
only watches: it never changes which question is asked, how your answer is judged, what
is recorded in the statistics, or when the session ends. Winning or losing decides
nothing about your learning.

## Choosing a game

On **Practice setup**, the **Game** field next to **Mode** offers **None**, the default,
and **Tug of War**. With **None** the session screen looks exactly as it would if games
did not exist.

The choice is remembered like the other setup fields: **Learn ▸ Learn with last
settings** uses it, and so does the next start of the program. A session keeps the game
it started with. When you change the field on **Practice setup** while a session exists,
**Continue** is unavailable until you either press **Start new session**, which plays the
new game, or set the field back; see [Setting up a
session](06-learning-sessions.md#setting-up-a-session). The other fields don't touch the
game: changed on **Practice setup**, **Continue** takes them, and the game and its round
carry on. **Extend session** with another game is a new session too. Tug of War works in
every mode.

## Tug of War

You and an opponent pull a rope. Every card you rate moves it:

- **Correct** pulls it one step toward you, **Wrong** one step toward the opponent.
- **No count** moves nothing, and does not count toward the round.
- How you rate a card is what counts, not the program's verdict: a near miss you accept
  with **Close enough** counts as correct, and a correct answer you rate **Actually
  wrong** counts as wrong. A wrong answer counts as wrong even when **Wrong-answer
  ceiling** keeps it out of the statistics.
- In Level Learning every level counts the same.

A **round** ends as soon as the rope is four steps out: on your side you win it, on the
opponent's side you lose it. A round that reaches ten ratings without getting that far
is decided by the side the rope is on, and a rope in the middle is a draw. The next
round starts at once, with the rope back in the middle.

The rope moves when you press **Continue**, not when you pick a rating with `F5`–`F7`:
until you move on, you can still change your mind.

## The game strip

During the session a strip above the card shows the game. It stays put while the card
scrolls beneath it, and it is not shown on **Practice setup** or when the session is
finished. With **Options ▸ Centred content frame** on, the strip is as wide as the card;
with it off, as wide as the window.

The strip shows a picture of the two teams. Your team, in green, pulls from the right,
the opponent's from the left, each behind its own line and flag, and the small flag on
the rope shows where it stands against the dashed marker in the middle.

When you press **Continue** the rope slides to its new place. When a round ends, it slides
on to the line, the winners jump for joy (after a draw the marker in the middle pulses),
and then it goes back to the middle. None of this ever holds you up: the line beneath
shows the new score at once, and if you move on before the picture has caught up, it
heads straight for the latest position.

Beneath the picture a line reads the game out, for example **Round 3 · 5/10 · Won 2 ·
Lost 1 · Drawn 0**: the round, the ratings it has used of its ten, and the rounds won,
lost and drawn so far. Next to it, one mark for each of the round's ten ratings: a
circle in your team's colour for each correct, a square in the opponent's colour for
each wrong, and an empty ring for each rating still to come. Point at the marks for a
tooltip that counts them out.

The picture grows and shrinks with the window, up to a height it never passes, and it
keeps its size when you zoom; the text beside it follows the zoom. In a window too short
for a readable picture, or narrower than 400 pixels (more when you zoom in), the strip
turns **compact** by itself: the picture and the marks give way, and only the line remains. In a narrow
window the line shortens to **R3 · 5/10**, followed by a trophy, a cross and an equals
sign with the rounds won, lost and drawn. A screen reader reads each of them out in
words.

The game lasts as long as its session. It survives [stepping
away](06-learning-sessions.md#stepping-away-and-coming-back) and comes back with the
card, and **Extend session** carries on the same game and the same round. It ends with
the session, and nothing about it is saved. When the session reaches its end, the game's
result is shown in a box of its own below **Extend session**; see
[Finishing](06-learning-sessions.md#finishing). A session ended any other way, with
**Start new session** for example, shows no result.

## Less motion or less picture

**Options ▸ Games...** has two switches for the strip, described under
[Settings](11-settings.md#games):

- Switch **Animate games** off and the picture jumps to each new position, with no
  sliding and no celebration. It does the same when your operating system is set to turn
  animations off.
- Switch **Compact game strip** on and the strip always shows only its line of text, as
  it does by itself in a small window.

Neither changes the game itself: the score is the same either way.
