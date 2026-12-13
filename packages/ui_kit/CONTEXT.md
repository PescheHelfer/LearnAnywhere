# UI kit — glossary

The vocabulary `packages/ui_kit` owns: presentation that both shells share. This is a
glossary and nothing else: it says what a term means and what it is not, never how it is
implemented or what the product should do. What a game *is* belongs to core; see
[`../core/CONTEXT.md`](../core/CONTEXT.md) under *Games*.

Use these words as written. If a concept you need is not here, either you are inventing
language the project does not use, or there is a real gap worth adding.

**Game strip** — the strip that shows the learning session's game: a picture of the game
and a line of text that reads the same state out. It sits with the card it belongs to,
on the same background and within the same edges, never over it, and takes only the
space it is given. Not a toolbar: it is content, never chrome. It shows; it decides nothing, and
nothing in it is a statistic. In German **Spielleiste**. Not a progress bar: it says how
the game stands, never how much of the session is left.

**Compact strip** — the game strip reduced to its line of text, with no picture. Same
game, same state, nothing lost but the drawing. The program chooses it when there is not
room enough for the picture, and the learner can ask for it always. In German **kompakte
Spielleiste**.

**Picture size** — how tall the game strip's picture is drawn: Small, Medium or Large, one
fixed height each. A ceiling: a window too short for it takes the next smaller size, and
the compact strip overrides it. Never a share of the window. In German **Bildgröße**.
