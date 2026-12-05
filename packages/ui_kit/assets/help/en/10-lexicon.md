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

Type the **Search text** and press **Search** — or simply `Enter` in the search text.
Either searches whichever source the toggle shows.

The **Category** selector narrows the search. Click it to open a list with
checkboxes: **Any category** first, then the categories in the order the mask lists
them — for **Current deck**, those of the open deck. Tick as many as you like. The
selector shows **Any category**, the name of the one ticked category, or how many are
ticked, such as **2 categories**. Ticking works as for masks: ticking a category unticks
**Any category**, and ticking **Any category**, or unticking the last ticked category,
goes back to it.

Like the masks, the ticked categories are kept in the program's settings, so they
survive leaving the lexicon and restarting the program. They belong to the deck's mask:
a deck on another mask starts at **Any category**, and once a deck on the first mask is
open again, its ticked categories are back.

A **Folder** search adds a [Mask](#narrowing-a-folder-search-by-mask) selector beside
**Category**, because the decks in a folder can be on many different masks. There
**Category** works only while exactly one mask is ticked.

Leaving **Search text** empty (or typing nothing but spaces) means "everything": every
unit is listed. Combined with **Category**, that is how you review one or a few
categories of the current deck — tick them, leave the box empty, search. Such results
name no matched fields, because no text was searched for.

Both sources respect the **Case sensitive** and **Accent sensitive** options from
[Advanced Learning Options](11-settings.md#learning-options) — the same settings that
govern how a typed answer is judged during a session.

## The search folder

When you switch to **Folder** and no **search folder** is set yet, a folder picker asks
for one. Cancel it and the toggle stays on **Current deck**. Once chosen, the page shows
**Search folder** with its path, and you can search as many times as you like without
being asked again. **Change folder...** picks another one.

Choosing or changing the folder only sets it; it never searches. Type your search text
first, then press **Search**.

Every search reads the folder afresh, so it finds the decks as they are on disk at that
moment — including one you saved a minute ago.

The source you selected and the search folder are kept in the program's settings.
Leave the lexicon and come back, or restart the program, and it is still searching the
same folder.

If the search folder has gone — deleted, renamed, or on a drive that is not connected —
pressing **Search** shows **Search directory does not exist** with the folder's path and
then opens the folder picker. Pick a folder and it becomes the new search folder; press
**Search** again to search it. Cancel and the old search folder is kept and nothing is
searched, so plugging the drive back in is enough to carry on.

The folder picker opens at your [start folder](11-settings.md#start-folder) when one is
set, like every other file dialog; otherwise it opens at the search folder.

## Narrowing a folder search by mask

With **Folder** selected, the **Mask** selector appears beside **Category**. Click
it to open a list with checkboxes: **Any mask** first, then every mask found in the
decks under the search folder, sorted by name. Tick as many as you like — for example
all the mask versions you have for one language, to search that whole language. The
selector shows **Any mask**, the name of the one ticked mask, or how many are ticked,
such as **2 masks**.

- Ticking a mask unticks **Any mask**.
- Ticking **Any mask**, or unticking the last ticked mask, goes back to **Any mask**,
  which searches every deck in the folder.

The list comes from the masks stored inside the `.vok` decks themselves, not from
`.inf` files, so a deck is found even when its mask file lies elsewhere. Decks whose
masks are copies or revisions of the same mask count as one entry, named after the
newest revision; ticking it searches all of those decks. When two different masks have
the same name, each entry adds the folder of one deck that uses it, relative to the
search folder, for example **English (School\English 2)** on Windows or
**English (School/English 2)** on Linux.

The list is read when the lexicon opens on **Folder**, when you switch to **Folder**,
when you choose a search folder, and with every search. A ticked mask no longer found
in the folder drops out of the selection; with none left, the selector is back at
**Any mask**.

The ticked masks are kept in the program's settings along with the search folder, so
they survive leaving the lexicon and restarting the program. Choosing a different
search folder goes back to **Any mask**.

With exactly one mask ticked, **Load results** can never meet hits from different
masks.

**Category** is available only while exactly one mask is ticked. With **Any mask** or
several masks ticked it is greyed out and shows **Any category**: a category means
something only within its own mask. With one mask ticked, it lists that mask's
categories across every revision found under the search folder, one entry per category.
Each entry is named, and placed, as in the newest revision that has it; categories found
only in older revisions follow after those, so a category deleted in the newest revision
but still used by an older deck can still be ticked. Ticking works as for
**Current deck**, and a search keeps only the units in the ticked categories, in every
deck on that mask.

These are the same ticked categories as for **Current deck**. With one mask ticked here
and a deck on the same mask open, switching between **Folder** and **Current deck**
keeps them, and ticking in either replaces them. A different mask shows
**Any category** and leaves them alone. A ticked category no longer found in any deck
simply stops applying. Separate masks are never matched by category name, not even two
mask files you made for the same language.

That is how you gather, for example, all French verbs from a whole folder of French
decks into one new deck: select **Load found units**, tick the French mask under
**Mask** and the verbs under **Category**, leave **Search text** empty and press
**Search**, then **Load results**, and finally **File ▸ Save deck**. As with any
**Load results**, the units are brought onto the newest revision of the mask.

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
with search text, a **Category**, or a **Mask** for a folder.

## Finding difficult units

Switch on **Difficult only** to find just the units flagged as
[difficult](06-learning-sessions.md#marking-a-unit-difficult), by you or by the program,
in either direction. It works with both sources and combines with **Search text**,
**Category** and, for a folder, **Mask**: a hit has to match all of them. Like **Category**, it applies
to the next search, not to the results already on screen. With **Search text** left empty it lists every difficult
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
