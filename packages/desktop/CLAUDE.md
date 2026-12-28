# packages/desktop — Claude notes

Cross-platform rules (never edit the other OS's runner, path/case/font/line-ending
constraints) live in the repo-root [`CLAUDE.md`](../../CLAUDE.md) — read it before
touching `windows/`, `linux/`, or anything path- or font-related.

## Menu bar ALT mnemonics (read before editing the menu in `lib/main.dart`)

The top-level menu accelerators are scoped by custom code, **not** by Flutter's
default `MenuAcceleratorLabel` (which registers globally and makes closed top-level
menus steal `Alt+<letter>` from the open submenu's items). Two patterns:

- **Top-level bar entries** (File/Edit/Learn/Statistics/Lexicon/Options/Help): use
  `MenuAcceleratorDisplayLabel` for the label (renders the underline, registers no
  shortcut) and add the entry to `_buildTopLevelAccelerators`. Opening/activation
  goes through `_handleMenuAccelerator` (a `HardwareKeyboard` handler — needed so
  the key is marked handled and Windows doesn't "ding"; it also swallows bare
  left-Alt but leaves AltGr alone), gated by `_menuActive` / `_openMenuCount`. Wire
  `onOpen: _onMenuOpened, onClose: _onMenuClosed` + a `MenuController` on top-level
  **submenus**; give direct-action top-level `MenuItemButton`s a
  `FocusNode(skipTraversal: true)` so arrow nav skips them.
- **Submenu items**: use the stock `MenuAcceleratorLabel(..., builder:
  menuAcceleratorBuilder)`. Their letters only need to be unique within their own
  submenu (top-bar letters may be reused).

When adding/renaming/reordering menus, follow the checklists and letter-assignment
rules in [`../../docs/menu-alt-mnemonics.md`](../../docs/menu-alt-mnemonics.md),
and keep the inline `// top-bar X` / `// X` mnemonic comments in the i18n catalog
(`packages/core/lib/i18n/i18n.dart`) accurate.

## Bumping the app version

Whenever the app version changes, update both of these together — never just one:

- `version:` in `pubspec.yaml` (`X.Y.Z+B`; this also drives the Windows exe's
  `FileVersion`/`ProductVersion` automatically at build time, no `Runner.rc` edit
  needed).
- The version history in the About box: add a new `aboutVersionNNN` entry to the
  `LearnAnywhereMessage` enum and both catalogs (EN + DE) in
  `packages/core/lib/i18n/i18n.dart`, then prepend it (newest first) to the
  `labels` list in `packages/desktop/lib/src/about/about_page.dart`.
- The version string asserted by the About test in `test/widget_test.dart`
  ("help about shows legacy and conversion credits"). It pins the **newest**
  entry on purpose, so it fails loudly when a bump forgets the two steps above.
  Don't "fix" it by pointing it at an older version: the history is a
  fixed-height lazy `ListView` that only builds its first ~3 rows, so an older
  entry stops existing in the widget tree as soon as newer ones push it down.

- `app_info.version` in
  [`packaging/linux/AppImageBuilder.yml`](../../packaging/linux/AppImageBuilder.yml).
  Nothing derives it from `pubspec.yaml`, and no test or build on Windows reads
  it, so it drifts silently and only shows up in the shipped AppImage's
  metadata.

Also update the root `README.md` "Status" line, which names the current desktop
version. Tagging and the two-product version split are covered in the root
[`CLAUDE.md`](../../CLAUDE.md) under "Versions and tags".

Every desktop release also ships to the **Microsoft Store**, not only as the ZIP. Build
the Store upload package (`msix:create --store`, version `X.Y.Z.0`, see "Building the
Store package (MSIX)" below) from the same clean release build as the ZIP. A release
ticket lists that build in its acceptance criteria, and lists the upload to Partner
Center as a step for the user, who is the only one who can do it.

At every desktop release, **ask the developer whether it brings a new What's new
notice** (`lib/src/whats_new/whats_new_notice.dart`); never decide it yourself.

- **If it does,** help write it: a few sentences, the noteworthy changes only (not the
  version history), UI labels quoted verbatim from the catalogues, and a user guide
  chapter for **Open the guide** to open. Replace the notice's title and text (EN + DE
  `whatsNewTitle` / `whatsNewText` in `packages/core/lib/i18n/i18n.dart`), its chapter,
  and its `label`, set by hand to the new version (never derived from `pubspec.yaml`).
  Update the shell tests that quote its wording, then have the developer review it on
  screen through **Help ▸ What's new...** before the release.
- **If it does not,** leave the notice untouched, label included: the learners who saw
  it are then not shown it again.

The new label alone is what makes a returning learner see the notice once at their next
start (`DesktopPrefs.takeWhatsNewDue`). Every release ticket records the answer in its
acceptance criteria.

Grep for the **outgoing** version (the one being replaced), not the incoming one,
when hunting for stragglers — searching for the new number finds nothing by
definition, which is how the AppImage version silently sat a release behind.

## Releasing the Windows ZIP

The release ZIP is packed by hand from `build/windows/x64/runner/Release/`, with no
top-level folder inside it. If `msix:create` has run on that build, leave out the
`resources*.pri` files it leaves behind there: they belong to the MSIX, not the ZIP. It carries no `Examples` folder any more: the example deck
and mask are app assets (`assets/examples/English/`), copied out by the welcome dialog
and **Help ▸ Copy examples…**. One step is easy to forget:

- Both quick-start files link straight to the ZIP
  (`.../releases/download/desktop-vX.Y.Z/Learn_Anywhere-X.Y.Z-x86_64.zip`) and name the
  version in the link text. Update both whenever the version changes. Grep for the
  outgoing version, as above. The link breaks if the asset is renamed, so keep the file
  name pattern.

## Building the Store package (MSIX)

The Microsoft Store build is an MSIX made by the `msix` tool from the `msix_config`
block in `pubspec.yaml`. The tool is activated **globally at a pinned version**, never
added as a dependency — why is in the comment above `msix_config`:

```powershell
dart pub global activate msix 3.18.0      # once per machine
cd packages/desktop
dart pub global run msix:create           # local test package, signed with msix's test certificate
dart pub global run msix:create --store   # unsigned upload package; the Store signs it
```

Both run `flutter build windows --release` first and write
`build/msix/Learn_Anywhere.msix`; add `--build-windows false` to package an existing
release build instead.

- **Local test package.** Signed with the test certificate bundled in `msix`. Never let
  the tool install that certificate (`install_certificate: false` keeps it from
  asking): it would import it into **LocalMachine\Root**, and its private key is public
  (password `1234`) with no usage restrictions, so anyone could sign something this
  machine then trusts for anything. Trust only its public part, in **TrustedPeople**.
  Export it as the developer account (no admin needed). The pub cache sits in that
  account's profile, so `$env:LOCALAPPDATA` in a separate admin account misses it.
  Write the file to a folder both accounts can read:

  ```powershell
  $pfx = "$env:LOCALAPPDATA\Pub\Cache\hosted\pub.dev\msix-3.18.0\lib\assets\test_certificate.pfx"
  [IO.File]::WriteAllBytes('C:\Users\Public\msix-test.cer', [Security.Cryptography.X509Certificates.X509Certificate2]::new($pfx, '1234').Export('Cert'))
  ```

  Then, in an **elevated** PowerShell (any admin account):

  ```powershell
  Import-Certificate -FilePath C:\Users\Public\msix-test.cer -CertStoreLocation Cert:\LocalMachine\TrustedPeople
  ```

  Then `Add-AppxPackage build\msix\Learn_Anywhere.msix`, or double-click it. It installs
  beside the ZIP build without touching it. Remove it with
  `Get-AppxPackage *LearnAnywhere* | Remove-AppxPackage`, and the certificate with
  `Get-ChildItem Cert:\LocalMachine\TrustedPeople | ? Subject -match 'Msix Testing' | Remove-Item`.
- **Store package.** `identity_name`, `publisher` (`CN=...`) and
  `publisher_display_name` are the real values from **Partner Center ▸ Product
  identity** (Store ID `9PLJLJZXZHK6`, package family
  `PescheHelfer.LearnAnywhere_xvhvhe2f1pn0g`). Never change `identity_name` or
  `publisher`: they are the app's identity, and changing them makes a different app.
  `publisher_display_name` must match Partner Center character for character; if the
  display name changes there, change it here. The `--store` flag, not `store: true`
  in the config, makes the upload package, so a plain `msix:create` still builds the
  test-signed local package.
- **Version.** Taken from `version:` as `X.Y.Z.0`. Every Store upload needs a higher
  version than the last, so a resubmission of the same code still bumps the patch number
  (and the About history, per the bump rule above).
- **Taskbar identity.** A packaged process runs under the package's own AppUserModelID;
  `windows/runner/main.cpp` sets `kAppUserModelId` only when unpackaged. Check that
  pinning works after any change there.
- **Never commit** `.msix`, `.pfx` or `.cer` files; `.gitignore` covers them.

## Keep `test/*.dart` in sync with UI drift

Widget tests here find things by exact string/key, so they silently rot when the UI
changes. **After any change that could break a finder, run `flutter test` in this
package and fix every file that fails to compile or fails an assertion — don't just
fix the file you were touching.** `flutter test` shares one compiler process across
all test files in a run: one file with a stale required-constructor-arg can make an
unrelated, still-correct test file report as "failed to load" too — check each
failure's own error text before assuming it's actually broken.

Changes with the most breaking potential:
- Adding/renaming a **required** constructor param on a page widget instantiated
  directly by a test (`LearnAnywhereDesktopApp`, `StatisticsPage`, `LexiconPage`,
  `MaskEditorPage`, `QueryOptionsPage`, ...) — compile error in that widget's test.
- Moving a menu command between top-level and a submenu, or renaming/removing an
  i18n message used in `find.text(...)` — breaks `widget_test.dart` taps/asserts.
  (Note: `MenuAcceleratorLabel`/`MenuAcceleratorDisplayLabel` render as plain
  `Text` with `&` stripped when ALT isn't held, so `find.text('Label')` — no `&`,
  no `findRichText: true` — is the correct finder; don't add rich-text finders.)
- Removing/renaming a `ValueKey` a test uses via `find.byKey(...)`.
- Swapping a screen's root scrollable type (e.g. `ListView` → `SingleChildScrollView`)
  — breaks `find.byType(...)` drags.
- Widening a screen's default layout — can overflow the default 800×600 test
  surface; widen it in the test via `tester.view.physicalSize` instead of shrinking
  the UI.

## A shell test that must verify real loaded content is expensive — scope tickets accordingly

`start_folder_test.dart`'s `_RecordingFilePicker` deliberately never returns a real path
from `openPath` — it only records which directory a dialog was asked to open. That's
the cheap, fast, default shape for a "drive the whole app with a subclassed picker" test,
and it's enough whenever the assertion is about *which folder/file was requested*.

It is **not** enough when the assertion needs to be about content the app actually
loaded through that path (e.g. "the reference shown is X", "the field now says Y"). That
requires a real, non-fake `dart:io` read to complete inside a `testWidgets` body, which
only works if the *triggering tap itself* runs inside `tester.runAsync` — one call
wrapping the whole interaction, settled with plain `pump()`/`pump(Duration)`, never
`pumpAndSettle` (nested inside `runAsync` it silently never completes; nothing errors,
assertions just fail as if the load never happened). See
`packages/desktop/test/mask_sync_shell_test.dart` for the worked pattern and the
`shell-test-real-io-needs-runasync-around-the-tap` memory for the full why.

**When writing a ticket:** don't write "covered at the shell seam" as if it were
`start_folder_test.dart`-cheap unless it only needs to check a requested path. If the
acceptance criteria need loaded *content* verified through the real UI, say so explicitly
and expect the slower, more fragile real-I/O pattern — or prefer testing that content at
a lower seam (the file-service layer, or the relevant dialog with fakes) instead.
