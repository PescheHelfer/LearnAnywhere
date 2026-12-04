# The lexicon

The **Lexicon** (**Lexicon**, `Alt+X` — a direct action, not a submenu) searches for
text across units: in the deck you have open, or in every deck under a folder.

## Searching the current deck or a folder

The toggle **Current deck | Folder** at the top chooses what is searched:

- **Current deck** searches the units currently loaded.
- **Folder** searches every `.vok` file under the
  [search folder](#the-search-folder), subfolders included — not just the deck you have
  open. This is for finding a card you know you wrote at some point but cannot remember
  which deck it ended up in.

Type the **Search text**, optionally pick a single **Category** (or **Any category**),
and press **Search** — or simply `Enter` in the search text. Either searches whichever
source the toggle shows.

Leaving **Search text** empty (or typing nothing but spaces) means "everything": every
unit is listed. Combined with a **Category**, that is how you review one category of a
deck — pick the category, leave the box empty, search. Such results name no matched
fields, because no text was searched for.

Both sources respect the **Case sensitive** and **Accent sensitive** options from
[Advanced Learning Options](11-settings.md#learning-options) — the same settings that
govern how a typed answer is judged during a session.

## The search folder

When you switch to **Folder** and no **search folder** is set yet, a folder picker asks
for one.
Cancel it and the toggle stays on **Current deck**. Once chosen, the page shows
**Search folder** with its path, and you can search as many times as you like without
being asked again. **Change folder...** picks another one.

Choosing a folder this way, or with **Change folder...**, only sets it; it does not
search. Type your search text
first, then press **Search**.

Every search reads the folder afresh, so it finds the decks as they are on disk at that
moment — including one you saved a minute ago.

The source you selected and the search folder are kept in the program's settings.
Leave the lexicon and come back, or restart the program, and it is still searching the
same folder.

If the search folder has gone — deleted, renamed, or on a drive that is not connected —
pressing **Search** shows **Search directory does not exist** with the folder's path and
then opens the folder picker. Pick a folder and it becomes the new search folder and is
searched. Cancel and the old search folder is kept and nothing is searched, so plugging
the drive back in is enough to carry on.

The folder picker opens at your [start folder](11-settings.md#start-folder) when one is
set, like every other file dialog; otherwise it opens at the search folder.

## Search results

The line above the table counts the hits. Each hit shows its **Unit** number, the
**Difficult** column, the question and answer, and the **Matched fields**. Hits from a
folder also carry a **Source file**, so you can tell decks apart when the same text
turns up in more than one; hits from the current deck do not need one.

Two modes govern what happens to what you find:

- **Display only** — the default. Results are shown; nothing in memory changes.
- **Load found units** — replaces your currently loaded units with the results, after
  you confirm (this discards whatever was in memory). It is refused outright rather
  than risking a mess if the results belong to more than one mask, or if bringing them
  in line with the newest mask revision among them would lose data.

With **Load found units** selected and results on screen, use **Load results** to bring
them into memory the same way loading a deck would.

Searching stops at 2000 hits, so that a broad search over a large folder cannot leave
the program building a table for minutes. When that happens the line above the table
reads **Results: showing the first 2000 — there are more. Narrow the search.** instead of
the usual count — a capped search is never reported as if nothing was found. Narrow it
with a **Category**, or with search text.

## Finding difficult units

Switch on **Difficult only** to find just the units flagged as
[difficult](06-learning-sessions.md#marking-a-unit-difficult), by you or by the program,
in either direction. It works with both sources and combines with **Search text** and
**Category**: a hit has to match all three. Like **Category**, it applies to the next search, not to the
results already on screen. With **Search text** left empty it lists every difficult
unit.

The flags are stored in the deck files themselves, so a **Folder** search finds the
difficult units of every deck under the search folder with no statistics loaded at all. That is
the way to gather every difficult unit you own.

The results table has a **Difficult** column: a flag for your manual flag, a sparkle
for the automatic one, both side by side for both — in either direction — and nothing
for a unit that is not difficult. Hover over it to read which flag sits in which
direction, for example **Manual flag: Direction 1 · Automatic flag: Direction 1 and 2**.

Loading hits with **Load results** keeps every flag on every unit, in both directions,
and so does saving them afterwards. So switch on **Difficult only** and **Load found
units**, select **Folder** and press **Search**, then **Load results**, and finally
**File ▸ Save deck**: that gives you one new deck of your difficult units, still flagged.
