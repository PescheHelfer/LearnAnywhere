# Desktop — glossary

The vocabulary `packages/desktop` owns. This is a glossary and nothing else: it says
what a term means and what it is not, never how it is implemented or what the product
should do.

Use these words as written. If a concept you need is not here, either you are inventing
language the project does not use, or there is a real gap worth adding.

**Start folder** — the folder every file dialog opens at when one is set. Not the "home
directory": the operating-system home is already what the file picker falls back to on
its own, and the two must stay distinguishable in prose. Not the *Learn Anywhere folder*
either, which is only the one proposed at the *welcome*; the learner may choose any
other, or none. German: **Startordner**.

**Learn Anywhere folder** — the folder named `LearnAnywhere` inside the learner's
Documents folder: the home for decks proposed to a first-time learner. A suggestion and a
fallback, never a requirement; nothing breaks when it does not exist.

**Welcome** — the one-time greeting at a learner's very first start, which proposes the
Learn Anywhere folder as start folder and offers the *examples*. Not an installer: it
belongs to the program, whichever way it was installed. German: **Willkommen**.

**What's new** — the short notice of a release's few noteworthy changes, shown once at
the first start of a version that brings a new one, and only to a learner who used an
earlier version. It belongs to the version that introduced it and stays the current one
until a later release brings its own; a learner who skipped versions sees only the
newest. Not the *version history* in the About box, which lists every release's
changes; not the *welcome*, which only a first-time learner sees; not release notes,
which live outside the program. German: **Was ist neu**.

**Examples** — the ready-made English deck and its mask that ship inside the program and
are copied out for the learner to practise. Once copied they are an ordinary deck and
mask of the learner's, with statistics and flags of their own. German: **Beispiele**.

**Content frame** — the width-limited box a screen's content sits in: centred when
**Centred content frame** is on, otherwise held at the window's start (session and Unit
Editor only; every other screen then spans the window). Not the
mask, which sits inside it. Not the window, which the frame sits inside in turn. German:
**Inhaltsrahmen**.

**Zoom level** — the factor by which the program's text is scaled. Distinct from the
window size and from the operating system's own display scaling; changing one does not
change the others. German: **Zoomstufe**.

**Recent decks** — the short ordered list of decks the learner has opened, newest first.
Distinct from *last deck*, the single most recent entry it supersedes. German:
**Zuletzt verwendete Lern-Dateien**.

**Suspended session** — a learning session the learner has stepped away from without
ending it, by pressing Esc or by going to another screen. It is still the same learning
session: **Continue** takes the learner back to the card they left, with its game and its
session time. Only something that really ends a session ends it: running out of
questions, starting a new session, another deck, clearing or loading the current
statistics, or closing the program. It does not survive the program closing. Not a
finished session: nothing that waits for a session's end has happened yet. German:
**unterbrochene Sitzung**.

**Search folder** — the folder whose decks the lexicon searches, every deck below it
included, when the learner searches a folder rather than the current deck. Chosen once
and kept until the learner chooses another; searching again does not ask for it again.
Not the *start folder*: the start folder only decides where a file dialog opens, while
the search folder decides what is searched. German: **Suchordner**.
