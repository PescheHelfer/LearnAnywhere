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
it started with. Changing the field on **Practice setup** while a session exists takes
effect only with **Start new session**. Tug of War works in every mode.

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

During the session a line above the card reads the game out, for example **Round 3 ·
5/10 · Won 2 · Lost 1 · Drawn 0**: the round, the ratings it has used of its ten, and
the rounds won, lost and drawn so far. The line stays put while the card scrolls
beneath it. It is not shown on **Practice setup** or when the session is finished.

In a narrow window the line shortens to **R3 · 5/10**, followed by a trophy, a cross
and an equals sign with the rounds won, lost and drawn. A screen reader reads each of
them out in words.

The game lasts as long as its session. It survives [stepping
away](06-learning-sessions.md#stepping-away-and-coming-back) and comes back with the
card, and **Extend session** carries on the same game and the same round. It ends with
the session, and nothing about it is saved.
