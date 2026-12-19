# Context map

Learn Anywhere is a melos monorepo with four contexts. Each keeps its own `CONTEXT.md`
(the glossary of terms that context owns) and its own `docs/adr/` (decisions scoped to
it). Repo-wide decisions live in [`docs/adr/`](docs/adr/).

| Context | Path | What it owns |
|---|---|---|
| Core | [`packages/core`](packages/core) | The domain: decks, masks, units, the learning engine, statistics, path derivation, the message catalogues. Pure Dart, no Flutter, no `dart:io` beyond what the shells hand it. |
| UI kit | [`packages/ui_kit`](packages/ui_kit) | Shared widgets, design tokens, bundled fonts, and the in-app user guide under `assets/help/`. Consumed by both shells. |
| Desktop | [`packages/desktop`](packages/desktop) | The Windows and Linux shell: menus, screens, file dialogs, the file service that owns every read and write. |
| Mobile | [`packages/mobile`](packages/mobile) | The Android companion. Depends on core and ui_kit, never on desktop. |

A term belongs to the context that decides its meaning. Statistics vocabulary is core's,
even though the desktop shell is what shows it, because core is what defines when a
counter moves.

## Where to look first

- **A word you are unsure of** — the owning context's `CONTEXT.md`. Don't reach for a
  synonym the glossary explicitly avoids.
- **Why something is built the way it is** — [`docs/adr/`](docs/adr/) for repo-wide
  decisions, then `packages/<context>/docs/adr/`.
- **How the pieces fit together** — [`ARCHITECTURE.md`](ARCHITECTURE.md).
- **What the on-disk files contain** — [`docs/file-formats.md`](docs/file-formats.md).
- **Cross-platform working rules** — [`CLAUDE.md`](CLAUDE.md).

## Existing files

| File | |
|---|---|
| [`packages/core/CONTEXT.md`](packages/core/CONTEXT.md) | Statistics vocabulary — the two records, session files, the statistics folder, learning sessions — difficult units (manual and automatic flags, new version, last edited, last learned), learning time (unit, session, statistics and total time), speech vocabulary (spoken language, voice, speech engine), questions and ratings, and games (game, round, win line, round limit; Territory, territory, open, claimed / advancing / contested / neutral). |
| [`packages/ui_kit/CONTEXT.md`](packages/ui_kit/CONTEXT.md) | Shared presentation vocabulary — the game strip and the compact strip. |
| [`docs/adr/0001-all-time-statistics-accumulate-live-deltas.md`](docs/adr/0001-all-time-statistics-accumulate-live-deltas.md) | Why the lifetime record is accumulated live and never derived. |
| [`docs/adr/0002-zoom-scales-the-theme-not-the-text-scaler.md`](docs/adr/0002-zoom-scales-the-theme-not-the-text-scaler.md) | Why zoom scales the theme's font sizes and never the text scaler. |
| [`docs/adr/0003-spoken-language-belongs-to-the-field.md`](docs/adr/0003-spoken-language-belongs-to-the-field.md) | Why a spoken language is a property of a field and never of a direction or a deck. |
| [`docs/adr/0004-flutter-tts-first-linux-mute.md`](docs/adr/0004-flutter-tts-first-linux-mute.md) | Why the simpler speech engine ships first, and why Linux shipped mute until ADR-0008. |
| [`docs/adr/0005-difficult-flags-live-in-the-deck.md`](docs/adr/0005-difficult-flags-live-in-the-deck.md) | Why the manual and automatic difficult flags are additive keys in the `.vok`, not statistics or a sidecar — and, since its amendments, why they are kept per direction and how a learner keeps theirs when taking a new version of a shared deck. |
| [`docs/adr/0006-learning-time-is-a-capped-deck-wide-total.md`](docs/adr/0006-learning-time-is-a-capped-deck-wide-total.md) | Why learning time counts only rated units, each capped at 5 minutes, as one deck-wide total in both records — and why total time is the one lifetime figure shown during a session. |
| [`docs/adr/0007-statistics-live-in-a-statistics-folder.md`](docs/adr/0007-statistics-live-in-a-statistics-folder.md) | Why a deck's session files and all-time statistics live only in a `statistics` folder beside it, with no fallback or migration, and why Android's sidecar is exempt. |
| [`docs/adr/0008-linux-speaks-through-speech-dispatcher.md`](docs/adr/0008-linux-speaks-through-speech-dispatcher.md) | Why Linux speaks through Speech Dispatcher over SSIP instead of waiting for a successor engine, and why a Linux machine without the service shows speech that says what is missing rather than no speech. |
| [`docs/adr/0009-games-see-only-committed-ratings.md`](docs/adr/0009-games-see-only-committed-ratings.md) | Why games observe only the learner's committed rating, through pure rules in core held by the session page, with no adapter, coordinator, event bus or correction event; amended so a game may also be told the session's askable questions (Territory). |
| [`packages/desktop/CONTEXT.md`](packages/desktop/CONTEXT.md) | Desktop shell vocabulary — start folder, content frame, zoom level, recent decks, search folder, suspended session. |
| [`packages/desktop/docs/adr/0001-leaving-learn-suspends-the-session.md`](packages/desktop/docs/adr/0001-leaving-learn-suspends-the-session.md) | Why Esc and every detour off the Learn screen suspend a learning session instead of ending it, what still ends one, and why difficult-unit detection waits for the real end. |
| [`packages/mobile/CONTEXT.md`](packages/mobile/CONTEXT.md) | Android companion vocabulary — the Library, and the deck title (a file's base name, never its mask's). |
| [`packages/mobile/docs/adr/0001-library-recency-from-the-session-file.md`](packages/mobile/docs/adr/0001-library-recency-from-the-session-file.md) | Why the Library's order is derived from the session file's modification time and no timestamp is stored. |

Anything not listed above does not exist yet —
only `packages/desktop` and `packages/mobile` have a context-scoped `docs/adr/`. That is not a gap to fill
upfront — they get written when a term or a decision actually needs pinning down.
