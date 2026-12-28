import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:learn_anywhere_core/core.dart';
import 'package:learn_anywhere_ui_kit/learn_anywhere_ui_kit.dart';
import 'package:path_provider_linux/path_provider_linux.dart';
import 'package:path_provider_windows/path_provider_windows.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

import 'services/window_geometry_service.dart';
import 'src/about/about_page.dart';
import 'src/editor/unit_editor_page.dart';
import 'src/examples/example_copier.dart';
import 'src/examples/example_dialogs.dart';
import 'src/file_operations/desktop_document.dart';
import 'src/file_operations/desktop_file_picker.dart';
import 'src/file_operations/desktop_file_service.dart';
import 'src/home/recent_decks.dart';
import 'src/learn/desktop_query_options.dart';
import 'src/learn/learn_session_page.dart';
import 'src/learn/query_options_page.dart';
import 'src/lexicon/lexicon_category_selection.dart';
import 'src/lexicon/lexicon_page.dart';
import 'src/mask_editor/mask_editor_page.dart';
import 'src/mask_editor/mask_sync_dialog.dart';
import 'src/preferences/desktop_prefs.dart';
import 'src/settings/detection_settings_dialog.dart';
import 'src/settings/games_settings_dialog.dart';
import 'src/settings/settings_save.dart';
import 'src/settings/speech_settings_page.dart';
import 'src/statistics/statistics_page.dart';
import 'src/whats_new/whats_new_dialog.dart';
import 'src/whats_new/whats_new_notice.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();
  // Intercept the window close (title-bar X) so statistics/settings can be
  // auto-saved before the process exits; see `_DesktopHomeState.onWindowClose`.
  await windowManager.setPreventClose(true);
  final SharedPreferences sharedPrefs = await SharedPreferences.getInstance();
  final DesktopPrefs prefs = DesktopPrefs(sharedPrefs);
  // Settled before anything else writes a preference or the settings file,
  // both of which would make a first-time learner look like an old hand.
  final bool showWelcome = prefs.takeWelcomeDue(
    settingsFileExists: File(
      const DesktopFileService().settingsFilePath(),
    ).existsSync(),
  );
  // Right after the Welcome's rule, whose answer it takes: a learner the
  // Welcome is due for is new and is never told what is new.
  final bool showWhatsNew = prefs.takeWhatsNewDue(
    welcomeDue: showWelcome,
    label: currentWhatsNewNotice.label,
  );
  final String? documentsFolder = await _documentsFolder();

  final WindowGeometryService geometryService = WindowGeometryService();

  const WindowOptions windowOptions = WindowOptions(
    size: Size(1024, 700),
    center: true,
    skipTaskbar: false,
  );

  await windowManager.waitUntilReadyToShow(windowOptions, () async {
    await geometryService.restoreGeometry();
    await windowManager.show();
    await windowManager.focus();
  });

  runApp(
    LearnAnywhereDesktopApp(
      prefs: prefs,
      filePicker: DesktopFilePicker(documentsFolder: documentsFolder),
      showWelcome: showWelcome,
      showWhatsNew: showWhatsNew,
    ),
  );
}

/// The user's Documents folder as the operating system reports it, or null.
///
/// Windows' known folder rather than `%USERPROFILE%\Documents`, which is
/// wrong wherever OneDrive has moved Documents; the XDG documents directory on
/// Linux, which a desktop may localize.
Future<String?> _documentsFolder() async {
  try {
    if (Platform.isWindows) {
      return await PathProviderWindows().getApplicationDocumentsPath();
    }
    if (Platform.isLinux) {
      return await PathProviderLinux().getApplicationDocumentsPath();
    }
  } on Object {
    // Unresolvable: the file picker falls back to the home folder.
  }
  return null;
}

/// Desktop shell for Learn Anywhere.
final class LearnAnywhereDesktopApp extends StatefulWidget {
  /// Creates the desktop shell.
  const LearnAnywhereDesktopApp({
    super.key,
    required this.prefs,
    this.filePicker = const DesktopFilePicker(),
    this.speechEngine,
    this.settingsPath,
    this.showWelcome = false,
    this.showWhatsNew = false,
    this.exampleCopier,
  }) : assert(
         !(showWelcome && showWhatsNew),
         'A learner the Welcome is due for is never shown What\'s new',
       );

  /// Whether to show the first-start welcome dialog once the settings are
  /// loaded. `main` decides it ([DesktopPrefs.takeWelcomeDue]); it is off by
  /// default so a widget test sees the program as an existing learner does,
  /// unless it is testing the welcome itself.
  final bool showWelcome;

  /// Whether to show the current What's new notice once the settings are
  /// loaded, over whatever screen the start opens. `main` decides it
  /// ([DesktopPrefs.takeWhatsNewDue]) and has already recorded the notice as
  /// seen; it is never set together with [showWelcome]. Off by default, like
  /// the welcome.
  final bool showWhatsNew;

  /// Copies the bundled examples out. Null uses the root bundle; a test
  /// passes one with a fake asset loader.
  final ExampleCopier? exampleCopier;

  /// Desktop-specific preferences (theme, locale, dialog dirs, window bounds).
  final DesktopPrefs prefs;

  /// Bridge to the native file dialogs. Defaults to the real one; a test passes
  /// a recording subclass to observe the directory each dialog opens at.
  final DesktopFilePicker filePicker;

  /// The host's speech. Null picks the engine this platform can speak through.
  ///
  /// Injected for the same reason the file picker is: whether this host can
  /// speak decides what the menu offers, and a test must be able to exercise
  /// both answers whichever machine it is running on.
  final TtsEngine? speechEngine;

  /// Where the settings file is read and written. Null uses the per-user
  /// location (`DesktopFileService.settingsFilePath`); a test that opens decks
  /// passes a temporary file, so it neither sees nor rewrites the learner's
  /// own recent-deck list.
  final String? settingsPath;

  @override
  State<LearnAnywhereDesktopApp> createState() =>
      _LearnAnywhereDesktopAppState();
}

final class _LearnAnywhereDesktopAppState
    extends State<LearnAnywhereDesktopApp> with WindowListener {
  late _AppTheme _appTheme;
  late Locale _locale;
  // The learner's zoom level in per cent (N3). It is applied by building the
  // themes below at that size — every screen and the menu bar scale because
  // they all read the theme — and NEVER as a text-scaler override, which the
  // mask's field-box measurement cannot see. See
  // `docs/adr/0002-zoom-scales-the-theme-not-the-text-scaler.md`.
  late int _zoomPercent;
  // Whether each screen's content sits in a centred frame (N4). Held here
  // beside the zoom level because the two are the same kind of setting — how
  // the program uses the screen it is given — and both have to reach every
  // route through [_DesktopHome].
  late bool _contentFrameEnabled;
  final WindowGeometryService _geometryService = WindowGeometryService();
  // Speech is INJECTED rather than reached for, one engine per host. Windows
  // speaks through the plugin behind FlutterTtsEngine, which has no Linux
  // implementation; Linux speaks through Speech Dispatcher, the desktop's own
  // speech service. A Linux machine without that service still gets the
  // engine: it reports no voices, so speaker icons and the Speech screen stay
  // and the "no voice" messages say what is missing. Any other host is handed
  // the engine that reports itself unavailable, so nothing there offers
  // speech it cannot make. See `docs/adr/0008-linux-speaks-through-speech-dispatcher.md`.
  late final TtsEngine _speechEngine =
      widget.speechEngine ??
      (Platform.isWindows
          ? FlutterTtsEngine()
          : Platform.isLinux
          ? SpeechDispatcherEngine()
          : const UnavailableTtsEngine());

  ThemeData get _lightTheme => _appTheme == _AppTheme.lightBlue
      ? LearnAnywhereTheme.lightBlue(zoomPercent: _zoomPercent)
      : LearnAnywhereTheme.light(zoomPercent: _zoomPercent);

  ThemeData get _darkTheme => _appTheme == _AppTheme.darkBlue
      ? LearnAnywhereTheme.darkBlue(zoomPercent: _zoomPercent)
      : LearnAnywhereTheme.dark(zoomPercent: _zoomPercent);

  ThemeMode get _themeMode => switch (_appTheme) {
        _AppTheme.system => ThemeMode.system,
        _AppTheme.light => ThemeMode.light,
        _AppTheme.dark || _AppTheme.darkBlue => ThemeMode.dark,
        _AppTheme.lightBlue => ThemeMode.light,
      };

  @override
  void initState() {
    super.initState();
    _appTheme = _appThemeFromPrefs(widget.prefs);
    _locale = _localeFromPrefs(widget.prefs);
    _zoomPercent = widget.prefs.zoomPercent;
    _contentFrameEnabled = widget.prefs.contentFrameEnabled;
    windowManager.addListener(this);
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    _geometryService.dispose();
    super.dispose();
  }

  // --- Window manager callbacks ---------------------------------------------

  @override
  void onWindowResize() => _geometryService.saveGeometry();

  @override
  void onWindowMove() => _geometryService.saveGeometry();

  @override
  void onWindowMaximize() => _geometryService.saveGeometry();

  @override
  void onWindowUnmaximize() => _geometryService.saveGeometry();

  // --- Theme / locale (C4) --------------------------------------------------

  void _onAppThemeChanged(_AppTheme value) {
    setState(() => _appTheme = value);
    widget.prefs.setTheme(value.name);
  }

  void _onLocaleChanged(Locale value) {
    setState(() => _locale = value);
    widget.prefs.setLocale(value.languageCode);
  }

  // --- Zoom (N3) ------------------------------------------------------------

  /// Adopts [value] as the zoom level and remembers it for the next run.
  ///
  /// Snapped to an offered level so the menu, the keys and the store can never
  /// disagree about which level is current.
  void _onZoomChanged(int value) {
    final int level = LearnAnywhereZoom.nearest(value);
    if (level == _zoomPercent) {
      return;
    }
    setState(() => _zoomPercent = level);
    widget.prefs.setZoomPercent(level);
  }

  // --- Content frame (N4) ---------------------------------------------------

  /// Adopts [value] as whether content is framed, and remembers it.
  ///
  /// Deliberately without the "already at this value" guard [_onZoomChanged]
  /// has. The menu that sends this is cached, so a checkbox can in principle
  /// render a value one step behind the setting; a guard would then swallow
  /// the very click that would have put the two back in step, and the option
  /// would look stuck. Re-applying the value it already holds costs nothing.
  void _onContentFrameChanged(bool value) {
    setState(() => _contentFrameEnabled = value);
    widget.prefs.setContentFrameEnabled(value);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (BuildContext context) =>
          LearnAnywhereLocalizations.of(context).appTitle,
      theme: _lightTheme,
      darkTheme: _darkTheme,
      themeMode: _themeMode,
      // A theme change takes effect in one frame instead of being animated
      // into place over 200 ms. This is not a matter of taste: the zoom level
      // lives in the theme's font sizes, so an ANIMATED theme lerps them, and
      // for the length of the animation the program runs at sizes between two
      // levels — 137 %, 162 % — that were never laid out or tested, which is
      // exactly what ADR-0002 makes the levels discrete to prevent. Anything
      // that measures the theme during those frames reads a size that belongs
      // to no level at all. The cost is that switching theme no longer
      // cross-fades; see docs/adr/0002-zoom-scales-the-theme-not-the-text-scaler.md.
      themeAnimationStyle: AnimationStyle.noAnimation,
      locale: _locale,
      supportedLocales: LearnAnywhereLocalizations.supportedLocales,
      localizationsDelegates: LearnAnywhereLocalizations.localizationsDelegates,
      home: _DesktopHome(
        prefs: widget.prefs,
        filePicker: widget.filePicker,
        speechEngine: _speechEngine,
        settingsPath: widget.settingsPath,
        showWelcome: widget.showWelcome,
        showWhatsNew: widget.showWhatsNew,
        exampleCopier: widget.exampleCopier ?? ExampleCopier(),
        appTheme: _appTheme,
        locale: _locale,
        zoomPercent: _zoomPercent,
        contentFrameEnabled: _contentFrameEnabled,
        onAppThemeChanged: _onAppThemeChanged,
        onLocaleChanged: _onLocaleChanged,
        onZoomChanged: _onZoomChanged,
        onContentFrameChanged: _onContentFrameChanged,
      ),
    );
  }
}

enum _AppTheme { system, light, dark, darkBlue, lightBlue }

_AppTheme _appThemeFromPrefs(DesktopPrefs prefs) {
  final String? name = prefs.theme;
  if (name != null) {
    for (final _AppTheme t in _AppTheme.values) {
      if (t.name == name) {
        return t;
      }
    }
  }
  return _AppTheme.darkBlue;
}

Locale _localeFromPrefs(DesktopPrefs prefs) {
  final String? code = prefs.locale;
  if (code != null && code.isNotEmpty) {
    return Locale(code);
  }
  return const Locale('en');
}

/// Each offered zoom level with the catalog entry that names it in the menu.
///
/// The levels themselves — and the stepping the Ctrl keys do — belong to
/// [LearnAnywhereZoom]; this list only adds their labels, and must stay in step
/// with it — the shell test asserts the menu offers exactly the levels
/// [LearnAnywhereZoom] defines.
const List<(int, LearnAnywhereMessage)> _zoomMenuEntries =
    <(int, LearnAnywhereMessage)>[
      (75, LearnAnywhereMessage.zoom75),
      (100, LearnAnywhereMessage.zoom100),
      (125, LearnAnywhereMessage.zoom125),
      (150, LearnAnywhereMessage.zoom150),
      (175, LearnAnywhereMessage.zoom175),
      (200, LearnAnywhereMessage.zoom200),
    ];

enum _DesktopRoute {
  home,
  fileOperations,
  editor,
  maskEditor,
  learn,
  queryOptions,
  speechSettings,
  statistics,
  lexicon,
  about,
}

/// The user's choice in the breaking-propagation dialog (Step 6).
enum _PropagationChoice {
  /// Abandon the save; keep editing.
  cancel,

  /// Save the `.inf` as a brand-new mask (mint a new id); leave decks alone.
  fork,

  /// Apply the mask to every matching deck, accepting the data loss.
  force,
}

/// The user's choice in the start-folder prompt (N2). Cancelling returns null
/// and leaves the setting untouched.
enum _StartFolderChoice {
  /// Open a directory picker and adopt whatever folder is chosen.
  choose,

  /// Clear the setting, restoring the remembered-directory behaviour.
  clear,
}

/// Answer to the prompt shown when a session starts in a mode other than the
/// one the current statistics were recorded in.
enum _ModeSwitchChoice {
  /// Do not start the session; keep the setup screen up.
  cancel,

  /// Carry the existing statistics into the new mode.
  keep,

  /// Clear every statistic, then start the session from scratch.
  startFresh,
}

final class _DesktopHome extends StatefulWidget {
  const _DesktopHome({
    required this.prefs,
    required this.filePicker,
    required this.speechEngine,
    required this.settingsPath,
    required this.showWelcome,
    required this.showWhatsNew,
    required this.exampleCopier,
    required this.appTheme,
    required this.locale,
    required this.zoomPercent,
    required this.contentFrameEnabled,
    required this.onAppThemeChanged,
    required this.onLocaleChanged,
    required this.onZoomChanged,
    required this.onContentFrameChanged,
  });

  final DesktopPrefs prefs;
  final DesktopFilePicker filePicker;

  /// The host's speech, chosen by the shell above (see
  /// [LearnAnywhereDesktopApp.speechEngine]).
  final TtsEngine speechEngine;

  /// See [LearnAnywhereDesktopApp.settingsPath].
  final String? settingsPath;

  /// See [LearnAnywhereDesktopApp.showWelcome].
  final bool showWelcome;

  /// See [LearnAnywhereDesktopApp.showWhatsNew].
  final bool showWhatsNew;

  /// See [LearnAnywhereDesktopApp.exampleCopier].
  final ExampleCopier exampleCopier;
  final _AppTheme appTheme;
  final Locale locale;
  final int zoomPercent;

  /// Whether content is centred in a width-limited frame.
  final bool contentFrameEnabled;
  final ValueChanged<_AppTheme> onAppThemeChanged;
  final ValueChanged<Locale> onLocaleChanged;
  final ValueChanged<int> onZoomChanged;
  final ValueChanged<bool> onContentFrameChanged;

  @override
  State<_DesktopHome> createState() => _DesktopHomeState();
}

final class _DesktopHomeState extends State<_DesktopHome> with WindowListener {
  final DesktopFileService _fileService = const DesktopFileService();
  // Memo for [_deckContentFrameWidth]; see there for why it is cached, and
  // for what makes up the key.
  (LearningMask, double, String)? _frameWidthKey;
  double? _frameWidth;
  // Memo for [_maskEditorContentFrameWidth]; keyed on the same measurement
  // basis, minus the mask, which no part of that width is derived from.
  (double, String)? _maskFrameWidthKey;
  double? _maskFrameWidth;
  DesktopFilePicker get _filePicker => widget.filePicker;
  final ScrollController _menuScrollController = ScrollController();
  // The main content area lives in its own FocusScope so that keyboard focus
  // can be re-asserted into it after interactions that park focus on AppBar
  // chrome (the language/theme dropdowns) or transient overlays (dialogs),
  // none of which are inside this scope. See [_restoreContentFocus].
  final FocusScopeNode _contentFocusScope = FocusScopeNode(
    debugLabel: 'desktopContent',
  );
  _DesktopRoute _route = _DesktopRoute.home;
  // Seeded with English defaults; re-seeded from the active locale in initState.
  DesktopDocument _document = DesktopDocument.empty(_defaultMask('en'));
  DesktopQueryOptions _queryOptions = const DesktopQueryOptions();
  SessionParameters _learnParameters = const SessionParameters();
  LearnAnywhereSettings _settings = const LearnAnywhereSettings();
  UnitRangeSelection _range = const UnitRangeSelection(
    startUnit: 1,
    endUnit: 1,
  );
  String _settingsPath = '';
  String? _lastMaskPath;
  // The Mask Editor edits a linked `.inf` file (Step 4), not the deck's
  // embedded read-only cache. These hold the in-progress mask, its `.inf` path
  // (null until a save-as target is chosen), and whether it has unsaved edits.
  LearningMask? _maskEditorMask;
  String? _maskEditorPath;
  bool _maskEditorDirty = false;
  // Mask snapshot captured whenever the editor's baseline changes (open,
  // fork, new-mask), so Cancel can detect unsaved edits and revert without
  // writing anything (see [_cancelMaskEditor]).
  LearningMask? _maskEditorSnapshot;
  // Per-type last-used dialog directories (C1).
  String? _lastVokDir;
  String? _lastStaDir;
  String? _lastInfDir;
  // The lexicon's search folder, selected source and ticked masks, kept here
  // so leaving the lexicon and coming back returns to them.
  String? _lexiconSearchFolder;
  LexiconSource _lexiconSource = LexiconSource.currentDeck;
  Set<String> _lexiconMaskIds = const <String>{};
  LexiconCategorySelection _lexiconCategories = LexiconCategorySelection.none;
  // The learner's start folder (N2): when set it outranks every remembered
  // directory above, which keep being tracked so clearing it restores them.
  String? _startFolder;
  // How a session's game strip looks (Options ▸ Games): display preferences
  // of this program, like theme and zoom, never in the settings file.
  late bool _animateGames;
  late bool _compactGameStrip;
  late GamePictureSize _gamePictureSize;
  // Bumped by Learn ▸ Practice setup; makes an already-open learn page drop
  // back to its practice setup.
  int _learnResetSignal = 0;
  // Set for one frame by Learn ▸ "Learn with last settings"; makes the learn
  // page start a session immediately with the settings on hand - the saved
  // practice choices and the open deck's own unit range - whether it is
  // already open or is being created by that command.
  bool _learnStartRequested = false;
  // Whether a learning session exists, running or suspended, which relabels
  // that entry to "Continue" and keeps the learn page alive behind the other
  // screens. Set by the learn page; cleared only by a real end of the session
  // (see [_setLearnSessionActive]), never by leaving the Learn screen.
  bool _learnSessionActive = false;
  // Keys the learn page. Bumped when the shell itself ends a session, so the
  // page holding it is discarded rather than shown again.
  int _learnPageGeneration = 0;
  String? _lastFileStatus;
  int? _editorInitialIndex;
  // Document snapshot captured when the editor opens, so Cancel/Esc can revert
  // to it after a confirmation (see [_cancelEditor]). Null when not editing.
  DesktopDocument? _editorSnapshot;
  List<Widget>? _cachedMenuChildren;
  // Everything the cached menu RENDERS that can change underneath it. A value
  // shown in the menu but missing from this key freezes at whatever it was
  // when the menu was last built - the checkmark then disagrees with the
  // setting, and clicking it appears to do nothing. Anything the menu reads
  // from [widget] belongs here; anything it reads from this state's own fields
  // clears [_cachedMenuChildren] by hand at the point it changes.
  (String, _AppTheme, int, bool)? _cachedMenuKey;

  // --- ALT-mnemonic scoping (see docs/menu-alt-mnemonics.md) ----------------
  //
  // Flutter's MenuAcceleratorLabel registers every Alt+<letter> into one global
  // ShortcutRegistry with no per-open-menu scoping, so closed top-level menus
  // would steal Alt+<letter> from the items of whichever submenu is open. To fix
  // this, the top-level bar does NOT use MenuAcceleratorLabel; instead each
  // top-level entry is opened/activated through [_topLevelBindings], a gated
  // CallbackShortcuts layer that is disabled whenever a menu is open so the open
  // submenu's items own Alt+<letter> exclusively.
  final MenuController _fileMenuController = MenuController();
  final MenuController _editMenuController = MenuController();
  final MenuController _learnMenuController = MenuController();
  final MenuController _statisticsMenuController = MenuController();
  final MenuController _optionsMenuController = MenuController();
  final MenuController _helpMenuController = MenuController();

  // The one direct-action top-level entry (Lexicon) is a bare MenuItemButton.
  // Without [skipTraversal] the MenuBar's Left/Right arrow navigation lands on
  // it and stalls (it has no submenu to open); skipping it lets arrow nav jump
  // straight to the next submenu-bearing menu. It is still activated via its
  // Alt accelerator and the mouse.
  final FocusNode _lexiconMenuFocusNode = FocusNode(
    skipTraversal: true,
    debugLabel: 'menuLexicon',
  );

  /// Number of top-level submenus currently open (0 or 1 in practice; a counter
  /// keeps the close-one/open-another transition from briefly reading "closed").
  int _openMenuCount = 0;
  bool get _menuActive => _openMenuCount > 0;

  /// Current locale's top-level accelerators (lower-case access char -> action),
  /// refreshed each [build] and consumed by [_handleMenuAccelerator].
  Map<String, VoidCallback> _topLevelAccelerators = <String, VoidCallback>{};

  void _onMenuOpened() {
    setState(() => _openMenuCount++);
  }

  void _onMenuClosed() {
    setState(() {
      if (_openMenuCount > 0) _openMenuCount--;
    });
    // Closing a menu — with Esc, by clicking away, or by activating an item
    // that does not change route — otherwise leaves keyboard focus parked on
    // the MenuBar, and the active page's widget-scoped F-key/Esc shortcuts
    // never see another key event until the user clicks back into the body.
    // Deferred one frame and re-checked, so arrow-key navigation between
    // top-level menus (close one, open the next) leaves focus with the menu
    // that just opened.
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (mounted && !_menuActive) {
        _restoreContentFocus();
      }
    });
  }

  /// Low-level key handler for the top-level menu accelerators.
  ///
  /// Handling them here (rather than via `MenuAcceleratorLabel`/`Shortcuts`)
  /// matters on Windows: a [HardwareKeyboard] handler's return value is what marks
  /// the key event handled for the embedder, which suppresses the system "ding".
  /// We also consume the bare **left** Alt so Windows never enters menu-mode (the
  /// other source of the ding). Right Alt (AltGr) is deliberately left alone so
  /// German keyboards can still type `@ € { }` etc.
  bool _handleMenuAccelerator(KeyEvent event) {
    // Swallow the bare left-Alt press/release to keep Windows out of menu-mode.
    if (event.logicalKey == LogicalKeyboardKey.altLeft) {
      return true;
    }
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return false;
    }
    // While a menu is open, its items own Alt+<letter>; don't intercept.
    if (_menuActive) {
      return false;
    }
    final HardwareKeyboard keyboard = HardwareKeyboard.instance;
    // Require Alt, but reject AltGr (reported as Control+AltRight).
    if (!keyboard.isAltPressed || keyboard.isControlPressed) {
      return false;
    }
    final String? character = event.character?.toLowerCase();
    if (character == null || character.isEmpty) {
      return false;
    }
    final VoidCallback? action = _topLevelAccelerators[character];
    if (action == null) {
      return false;
    }
    action();
    return true;
  }

  /// Opens the bundled user guide on F1, from anywhere in the app.
  ///
  /// A [HardwareKeyboard] handler rather than a `Shortcuts` entry next to the
  /// global ESC binding: a `Shortcuts` entry only fires while focus sits inside
  /// its subtree, and on a freshly launched app nothing in the content scope
  /// has focus yet — F1 would silently do nothing until the user clicked
  /// something. Handling it here also means the Unit Editor and the Learn
  /// session get F1 without binding it themselves; the guide opens *over* them
  /// (see [_showHelpDialog]), so neither is interrupted.
  bool _handleHelpKey(KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.f1 ||
        _menuActive) {
      return false;
    }
    final HardwareKeyboard keyboard = HardwareKeyboard.instance;
    if (keyboard.isAltPressed ||
        keyboard.isControlPressed ||
        keyboard.isShiftPressed) {
      return false;
    }
    // Anything already modal — a confirmation prompt, or the guide itself —
    // makes this route non-current. Don't stack a second dialog on top of it.
    if (ModalRoute.of(context)?.isCurrent == false) {
      return false;
    }
    unawaited(_showHelpDialog());
    return true;
  }

  /// Steps the zoom level on Ctrl+plus / Ctrl+minus, and resets it on Ctrl+0.
  ///
  /// These are the only Ctrl bindings in a program otherwise driven by function
  /// keys and Alt mnemonics. The exception is deliberate: they are what every
  /// learner tries first, and nothing else in the program claims them.
  ///
  /// A [HardwareKeyboard] handler for the same reason as [_handleHelpKey] —
  /// a `Shortcuts` entry would be dead until something inside the content scope
  /// had focus — and because returning true is what stops the keystroke from
  /// reaching the text field the learner may be typing in.
  ///
  /// Both faces of each key are accepted: the main row and the numeric keypad,
  /// and the un-shifted `=` that carries `+` on many layouts.
  bool _handleZoomKey(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return false;
    }
    final HardwareKeyboard keyboard = HardwareKeyboard.instance;
    // Require Ctrl, but reject AltGr (reported as Control+AltRight) so German
    // keyboards keep typing the characters those combinations produce.
    if (!keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed ||
        _menuActive) {
      return false;
    }
    final int current = widget.zoomPercent;
    final bool shift = keyboard.isShiftPressed;
    final int? next = switch (event.logicalKey) {
      // `equal` is the key Windows calls OEM_PLUS and defines, for every
      // country, as "the + key": US, UK, German, AZERTY, Nordic. `add` is the
      // '+' character itself, which is what the Linux shell reports — GTK
      // derives the logical key from the SHIFTED keyval, so a layout whose plus
      // needs Shift still arrives as a plus there.
      LogicalKeyboardKey.equal ||
      LogicalKeyboardKey.add ||
      LogicalKeyboardKey.numpadAdd => LearnAnywhereZoom.stepUp(current),
      // Ctrl+. steps up too, and is the one the guide advertises: it needs no
      // keypad and no Shift, and it sits next to the Ctrl+- that steps back
      // down. OEM_PERIOD is the same "for any country" family as OEM_MINUS.
      LogicalKeyboardKey.period => LearnAnywhereZoom.stepUp(current),
      // A Swiss German keyboard has no + key of its own: + is Shift+1. Windows
      // — unlike GTK above — derives the logical key from what the key means
      // UNSHIFTED, so that gesture arrives there as Digit1 with Shift held.
      // The Shift is required so a bare Ctrl+1 stays unclaimed.
      LogicalKeyboardKey.digit1 when shift => LearnAnywhereZoom.stepUp(current),
      LogicalKeyboardKey.minus ||
      LogicalKeyboardKey.numpadSubtract => LearnAnywhereZoom.stepDown(current),
      LogicalKeyboardKey.digit0 ||
      LogicalKeyboardKey.numpad0 => LearnAnywhereZoom.normal,
      _ => null,
    };
    if (next == null) {
      return false;
    }
    // Already at the end of the ladder: still consumed, so the keystroke never
    // reaches a text field, but nothing changes.
    widget.onZoomChanged(next);
    return true;
  }

  /// Shows the bundled user guide over whatever is currently on screen.
  ///
  /// A dialog rather than a route on purpose. The guide is most wanted in the
  /// middle of an edit or a running session, and routing away would rebuild —
  /// and so discard — the page underneath. As a dialog everything stays
  /// mounted, and Esc or Close returns the reader to exactly where they were.
  ///
  /// [initialChapterFileName] opens the guide at that chapter instead of at
  /// the contents list, as **Open the guide** on the What's new notice does.
  Future<void> _showHelpDialog({String? initialChapterFileName}) async {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        final Size size = MediaQuery.sizeOf(dialogContext);
        const double inset = LearnAnywhereTokens.gapLarge;
        return Dialog(
          insetPadding: const EdgeInsets.all(inset),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            // Nearly the whole window, but capped so the prose does not run to
            // an unreadable line length on a wide monitor.
            width: math.min(1100, size.width - 2 * inset),
            height: size.height - 2 * inset,
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    LearnAnywhereTokens.gapLarge,
                    LearnAnywhereTokens.gapSmall,
                    LearnAnywhereTokens.gapSmall,
                    LearnAnywhereTokens.gapSmall,
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          messages.message(
                            LearnAnywhereMessage.routeHelpTitle,
                          ),
                          style: Theme.of(dialogContext).textTheme.titleMedium,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        tooltip: messages.message(
                          LearnAnywhereMessage.actionClose,
                        ),
                        onPressed: () => Navigator.of(dialogContext).pop(),
                      ),
                    ],
                  ),
                ),
                Divider(
                  height: 1,
                  color: Theme.of(dialogContext).colorScheme.outlineVariant,
                ),
                Expanded(
                  child: HelpViewer(
                    initialChapterFileName: initialChapterFileName,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Shows the current What's new notice over whatever is on screen, and
  /// opens the user guide at its chapter when the learner asks for it.
  ///
  /// Records nothing: Help ▸ What's new… may show the notice any number of
  /// times.
  Future<void> _showWhatsNew() async {
    const WhatsNewNotice notice = currentWhatsNewNotice;
    final bool openGuide = await showWhatsNewDialog(
      context: context,
      notice: notice,
    );
    if (openGuide && mounted) {
      await _showHelpDialog(initialChapterFileName: notice.chapterFileName);
    }
  }

  /// Shows the current What's new notice at a start it is due at, once the
  /// first frame is up. `main` has already recorded it as seen.
  Future<void> _offerWhatsNew() async {
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) {
      return;
    }
    await _showWhatsNew();
    if (mounted) {
      _restoreContentFocus();
    }
  }

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    HardwareKeyboard.instance.addHandler(_handleMenuAccelerator);
    HardwareKeyboard.instance.addHandler(_handleHelpKey);
    HardwareKeyboard.instance.addHandler(_handleZoomKey);
    _settingsPath = widget.settingsPath ?? _fileService.settingsFilePath();
    _range = resetUnitRange(_document.deck.units.length);
    _queryOptions = _optionsFromSettings(_settings);
    _learnParameters = _parametersFromSettings(_settings);
    // Load per-type dialog directories from shared_preferences (C1).
    _lastVokDir = widget.prefs.lastDirVok;
    _lastStaDir = widget.prefs.lastDirSta;
    _lastInfDir = widget.prefs.lastDirInf;
    _lexiconSearchFolder = widget.prefs.lexiconSearchFolder;
    _lexiconSource = widget.prefs.lexiconSearchesFolder
        ? LexiconSource.folder
        : LexiconSource.currentDeck;
    _lexiconMaskIds = widget.prefs.lexiconMaskIds;
    _lexiconCategories = widget.prefs.lexiconCategories;
    _startFolder = widget.prefs.startFolder;
    _animateGames = widget.prefs.animateGames;
    _compactGameStrip = widget.prefs.compactGameStrip;
    _gamePictureSize = widget.prefs.gamePictureSize;
    // Re-seed the default deck's mask in the active UI language, and apply the
    // persisted auto-load/auto-save statistics toggles (C11; both default on).
    _document =
        DesktopDocument.empty(
          _defaultMask(widget.locale.languageCode),
        ).copyWith(
          autoLoadStatistics: widget.prefs.autoLoadStats,
          autoSaveStatistics: widget.prefs.autoSaveStats,
        );
    // The welcome may open a deck, so it waits for the settings that deck
    // opening reads and writes. What's new waits for them too, so it lands
    // over whatever screen the start opens; the two are never both due.
    unawaited(
      _loadSettings().then(
        (_) => widget.showWelcome
            ? _offerWelcome()
            : widget.showWhatsNew
            ? _offerWhatsNew()
            : null,
      ),
    );
  }

  @override
  void didUpdateWidget(_DesktopHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A locale, theme or zoom change is triggered from the Options submenu in the
    // MenuBar, which lives OUTSIDE the content FocusScope. Selecting an item
    // leaves keyboard focus parked on the menu, so the active page's
    // Shortcuts/Actions (F-keys, Esc) stop receiving key events until the user
    // clicks back into the body. We detect either change here, clear the menu
    // cache so radio checkmarks reflect the new state, and pull focus back into
    // the content scope to re-activate page shortcuts immediately.
    if (widget.locale != oldWidget.locale ||
        widget.appTheme != oldWidget.appTheme ||
        widget.zoomPercent != oldWidget.zoomPercent ||
        widget.contentFrameEnabled != oldWidget.contentFrameEnabled) {
      _cachedMenuChildren = null;
      _restoreContentFocus();
    }
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    HardwareKeyboard.instance.removeHandler(_handleMenuAccelerator);
    HardwareKeyboard.instance.removeHandler(_handleHelpKey);
    HardwareKeyboard.instance.removeHandler(_handleZoomKey);
    _menuScrollController.dispose();
    _contentFocusScope.dispose();
    _lexiconMenuFocusNode.dispose();
    super.dispose();
  }

  /// Handles the title-bar X close.
  ///
  /// Routes through the same [_confirmAndExit] sequence as File→Exit — confirm,
  /// auto-save statistics/settings, then `exit(0)` — so the two paths cannot
  /// drift apart. `setPreventClose(true)` in `main` is what routes the close
  /// here; cancelling any prompt leaves the window open.
  @override
  Future<void> onWindowClose() => _confirmAndExit();

  /// Re-asserts keyboard focus into the main content area so the active page's
  /// Shortcuts/Actions keep receiving F-key and Esc events.
  ///
  /// Used as a belt-and-suspenders guard after anything that can move focus
  /// outside the content scope: the AppBar language/theme menus and the modal
  /// file dialogs. Requesting focus on the scope re-homes primary focus to its
  /// most recent descendant — the page's autofocus [Focus] node — which is the
  /// surface the shortcuts are registered above.
  void _restoreContentFocus() {
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (!mounted) {
        return;
      }
      // Never pull focus out from under a modal that is still up (a
      // confirmation dialog, or one a menu item just opened): while a dialog
      // route is current, its own scope owns the keyboard.
      if (ModalRoute.of(context)?.isCurrent == false) {
        return;
      }
      _contentFocusScope.requestFocus();
    });
  }

  // --- Settings persistence -------------------------------------------------

  DesktopQueryOptions _optionsFromSettings(LearnAnywhereSettings settings) {
    return DesktopQueryOptions(
      wrongInputCorrectable: settings.wrongInputCorrectable,
      completeInputRequired: settings.completeInputRequired,
      caseSensitive: settings.caseSensitive,
      accentSensitive: settings.accentSensitive,
      almostEnabled: settings.almostEnabled,
      almostThreshold: settings.almostThreshold,
      showUnitTime: settings.showUnitTime,
      showSessionTime: settings.showSessionTime,
      showStatisticsTime: settings.showStatisticsTime,
      showTotalTime: settings.showTotalTime,
      timeLimitSeconds: settings.timeLimitSeconds,
      minimumAttemptsGuardEnabled: settings.minimumAttemptsGuardEnabled,
      minAttempts: settings.minAttempts,
      wrongAnswerCeilingEnabled: settings.wrongAnswerCeilingEnabled,
      wrongAnswerCeiling: settings.wrongAnswerCeiling,
    );
  }

  SessionParameters _parametersFromSettings(LearnAnywhereSettings settings) {
    return SessionParameters(
      directionSelection: settings.direction,
      withInput: settings.requireTypedAnswers,
      mode: settings.mode,
      shuffle: settings.shuffle,
      difficultOnly: settings.difficultOnly,
      game: settings.game,
      masteryThreshold: settings.masteryThreshold,
      startIndex: _range.startUnit,
      endIndex: _range.endUnit,
    );
  }

  Future<void> _loadSettings() async {
    final LearnAnywhereSettings loaded = await readSettingsFile(_settingsPath);
    if (!mounted) {
      return;
    }
    setState(() {
      _settings = loaded;
      _lastMaskPath = loaded.lastMaskPath;
      _queryOptions = _optionsFromSettings(loaded);
      _learnParameters = _parametersFromSettings(loaded);
      // The menu shows settings (the retention count, whether Recompute is
      // offered) and may have been built before they arrived.
      _cachedMenuChildren = null;
    });
  }

  Future<void> _saveSettings() async {
    final LearnAnywhereSettings next = nextSettingsForSave(
      previous: _settings,
      queryOptions: _queryOptions,
      learnParameters: _learnParameters,
      deckPath: _document.deckPath,
      unitRange: _range,
      maskPath: _lastMaskPath,
    );
    _settings = next;
    await writeSettingsFile(_settingsPath, next);
  }

  // --- Per-deck unit range --------------------------------------------------

  /// Resets Start/End to the full range, with an end that follows the deck:
  /// for a deck with no range of its own (a new deck, a new mask, a deck
  /// assembled in the Lexicon) and for **Use all units**.
  void _resetRangeForDeck() {
    _setRangeForDeck(resetUnitRange(_document.deck.units.length));
  }

  /// Starts the deck just read from disk at the range it was last left at,
  /// clamped to its units ([restoreUnitRange]); a deck with none remembered
  /// starts at the full range.
  void _restoreRangeForDeck() {
    final String? path = _document.deckPath;
    _setRangeForDeck(
      restoreUnitRange(
        path == null ? null : _settings.unitRangeFor(path),
        _document.deck.units.length,
      ),
    );
  }

  void _setRangeForDeck(UnitRangeSelection range) {
    _range = range;
    _learnParameters = _learnParameters.copyWith(
      startIndex: _range.startUnit,
      endIndex: _range.endUnit,
    );
  }

  /// Saves the settings when the range is no longer [before], so a range an
  /// edit or a merge moved is remembered as well as one typed on the setup
  /// screen.
  void _saveIfRangeChanged(UnitRangeSelection before) {
    if (_range != before) {
      unawaited(_saveSettings());
    }
  }

  // --- Auto-load / auto-save statistics toggles (C11) -----------------------

  void _setAutoLoadStats(bool value) {
    setState(() {
      _document = _document.copyWith(autoLoadStatistics: value);
      // The menu is cached across rebuilds; drop the cache so the checkmark
      // reflects the new state.
      _cachedMenuChildren = null;
    });
    widget.prefs.setAutoLoadStats(value);
  }

  void _setAutoSaveStats(bool value) {
    setState(() {
      _document = _document.copyWith(autoSaveStatistics: value);
      _cachedMenuChildren = null;
    });
    widget.prefs.setAutoSaveStats(value);
  }

  /// Options ▸ Statistics ▸ "Keep last N session files...": prompts for the
  /// retention count ([LearnAnywhereSettings.keepStatisticsVersions]) and
  /// persists the choice. `0` disables pruning.
  Future<void> _promptKeepStatisticsVersions() async {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    final TextEditingController controller = TextEditingController(
      text: _settings.keepStatisticsVersions.toString(),
    );
    final int? value = await showDialog<int>(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          title: Text(
            messages.message(LearnAnywhereMessage.keepStatisticsTitle),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              TextField(
                autofocus: true,
                controller: controller,
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: InputDecoration(
                  labelText: messages.message(
                    LearnAnywhereMessage.keepStatisticsLabel,
                  ),
                ),
                onSubmitted: (String value) =>
                    Navigator.of(ctx).pop(int.tryParse(value)),
              ),
              const SizedBox(height: 8),
              Text(
                messages.message(LearnAnywhereMessage.keepStatisticsHint),
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(messages.message(LearnAnywhereMessage.actionCancel)),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(ctx).pop(int.tryParse(controller.text)),
              child: Text(
                messages.message(LearnAnywhereMessage.actionContinue),
              ),
            ),
          ],
        );
      },
    );
    if (value == null || !mounted) {
      return;
    }
    setState(() {
      _settings = _settings.copyWith(keepStatisticsVersions: value.clamp(0, 999));
      _cachedMenuChildren = null;
    });
    unawaited(_saveSettings());
  }

  /// Options ▸ Difficult units: the detection switch and the rule's three
  /// thresholds, persisted in the settings file.
  ///
  /// Changed thresholds judge differently from the flags the open deck
  /// already carries, so saving them — with detection on and a deck open —
  /// goes straight on to Recompute automatic flags, whose own warning is the
  /// offer. Switching detection alone offers nothing: off, every flag stays.
  Future<void> _promptDetectionSettings() async {
    final DetectionSettings? chosen = await showDetectionSettingsDialog(
      context,
      enabled: _settings.detectDifficultUnits,
      thresholds: _settings.detectionThresholds,
    );
    if (!mounted) {
      return;
    }
    if (chosen == null) {
      // Launched from the MenuBar, outside the content FocusScope.
      _restoreContentFocus();
      return;
    }
    final bool thresholdsChanged =
        chosen.thresholds != _settings.detectionThresholds;
    setState(() {
      _settings = _settings.copyWith(
        detectDifficultUnits: chosen.enabled,
        detectionThresholds: chosen.thresholds,
      );
      _cachedMenuChildren = null;
    });
    // Not awaited, like every other settings save: the recompute below
    // reads the settings from memory, and a failed write must not cost the
    // learner the offer.
    unawaited(_saveSettings());
    if (thresholdsChanged &&
        chosen.enabled &&
        _document.deck.units.isNotEmpty) {
      await _recomputeAutomaticFlags();
    } else {
      _restoreContentFocus();
    }
  }

  // --- Games ------------------------------------------------------------------

  /// Options ▸ Games: whether games animate, whether the game strip is
  /// always compact, and how tall its picture may grow. Takes effect on the
  /// running session's strip at once.
  Future<void> _promptGamesSettings() async {
    final GamesSettings? chosen = await showGamesSettingsDialog(
      context,
      animate: _animateGames,
      compact: _compactGameStrip,
      size: _gamePictureSize,
    );
    if (!mounted) {
      return;
    }
    if (chosen != null) {
      setState(() {
        _animateGames = chosen.animate;
        _compactGameStrip = chosen.compact;
        _gamePictureSize = chosen.size;
      });
      widget.prefs.setAnimateGames(chosen.animate);
      widget.prefs.setCompactGameStrip(chosen.compact);
      widget.prefs.setGamePictureSize(chosen.size);
    }
    // Launched from the MenuBar, outside the content FocusScope.
    _restoreContentFocus();
  }

  // --- Start folder (N2) ----------------------------------------------------

  /// Shows the start-folder prompt: pick a folder, clear the setting, or leave
  /// it as it is.
  ///
  /// The setting is stored in the desktop preference store, not the settings
  /// file, and takes effect on the very next dialog — no restart.
  Future<void> _promptStartFolder() async {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    final _StartFolderChoice? choice = await showDialog<_StartFolderChoice>(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          title: Text(messages.message(LearnAnywhereMessage.startFolderTitle)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                _startFolder ??
                    messages.message(LearnAnywhereMessage.startFolderNotSet),
                style: Theme.of(ctx).textTheme.bodyLarge,
              ),
              // A folder that is set but currently unreachable says so: the
              // dialogs are quietly opening elsewhere, and the setting alone
              // would not explain why.
              if (_startFolder != null && _usableStartFolder == null) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  messages.message(LearnAnywhereMessage.startFolderUnreachable),
                  style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                    color: Theme.of(ctx).colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                messages.message(LearnAnywhereMessage.startFolderHint),
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(messages.message(LearnAnywhereMessage.actionCancel)),
            ),
            TextButton(
              // Only offered once there is something to clear.
              onPressed: _startFolder == null
                  ? null
                  : () => Navigator.of(ctx).pop(_StartFolderChoice.clear),
              child: Text(
                messages.message(LearnAnywhereMessage.startFolderClear),
              ),
            ),
            FilledButton(
              autofocus: true,
              onPressed: () => Navigator.of(ctx).pop(_StartFolderChoice.choose),
              child: Text(
                messages.message(LearnAnywhereMessage.startFolderChoose),
              ),
            ),
          ],
        );
      },
    );
    if (choice == null || !mounted) {
      return;
    }
    switch (choice) {
      case _StartFolderChoice.clear:
        _setStartFolder(null);
      case _StartFolderChoice.choose:
        final String? picked = await _filePicker.pickDirectory(
          initialDirectory:
              _usableStartFolder ?? _filePicker.initialDirectory(null),
        );
        if (picked == null || !mounted) {
          return;
        }
        _setStartFolder(picked);
    }
    _restoreContentFocus();
  }

  /// Applies [folder] as the start folder and persists it; null clears it.
  void _setStartFolder(String? folder) {
    setState(() => _startFolder = folder);
    widget.prefs.setStartFolder(folder);
  }

  // --- Welcome and examples -------------------------------------------------

  /// The first-start welcome: proposes the Learn Anywhere folder in Documents
  /// as Start folder and offers to copy the examples into it.
  ///
  /// Closing the dialog leaves the welcome pending, so it returns at the next
  /// start; only OK (once the folder exists) and Don't ask again settle it.
  Future<void> _offerWelcome() async {
    await WidgetsBinding.instance.endOfFrame;
    final String? documents = _filePicker.documentsOrHome();
    if (!mounted || documents == null) {
      return;
    }
    final WelcomeAnswer? answer = await showWelcomeDialog(
      context: context,
      proposedFolder: ExamplePaths.learnAnywhereFolder(documents),
      pickFolder: _pickExampleFolder,
    );
    if (!mounted) {
      return;
    }
    switch (answer) {
      case null:
        break;
      case WelcomeDeclined():
        widget.prefs.markWelcomeDeclined();
      case WelcomeAccepted(:final String folder, :final bool copyExamples):
        bool created = false;
        await _guardedFileOperation(() async {
          await widget.exampleCopier.createFolder(folder);
          created = true;
        });
        if (!created || !mounted) {
          break;
        }
        _setStartFolder(folder);
        widget.prefs.markWelcomed();
        if (copyExamples) {
          await _copyExamplesTo(ExamplePaths.destination(folder));
        }
    }
    if (mounted) {
      _restoreContentFocus();
    }
  }

  /// Help ▸ Copy examples…: asks where to, then copies and opens the deck.
  ///
  /// Offered in the Start folder, else in the Learn Anywhere folder in
  /// Documents — the place a first-time learner was offered at the welcome.
  Future<void> _copyExamples() async {
    final String base = ExamplePaths.examplesBase(
      startFolder: _usableStartFolder,
      documentsFolder: _filePicker.documentsOrHome() ?? Directory.current.path,
    );
    final String? destination = await showCopyExamplesDialog(
      context: context,
      initialDestination: ExamplePaths.destination(base),
      pickFolder: _pickExampleFolder,
    );
    if (destination != null && mounted) {
      await _copyExamplesTo(destination);
    }
    if (mounted) {
      _restoreContentFocus();
    }
  }

  /// Copies the examples into [destination], asking first when they are
  /// already there, and opens the example deck.
  Future<void> _copyExamplesTo(String destination) async {
    bool keepExisting = false;
    if (widget.exampleCopier.anyExist(destination)) {
      final ExampleConflictChoice? choice = await showExampleConflictDialog(
        context,
      );
      if (choice == null || !mounted) {
        return;
      }
      keepExisting = choice == ExampleConflictChoice.openExisting;
    }
    String? deckPath;
    await _guardedFileOperation(() async {
      deckPath = await widget.exampleCopier.copyTo(
        destination,
        keepExisting: keepExisting,
      );
    });
    final String? opened = deckPath;
    if (opened == null || !mounted) {
      return;
    }
    await _openDeckPath(opened);
    // Only a plain success is restated: a note the opening raised (an
    // unreadable lifetime record, a mask remark) says more than this would.
    if (!keepExisting &&
        mounted &&
        _document.deckPath == opened &&
        _lastFileStatus ==
            LearnAnywhereLocalizations.of(
              context,
            ).message(LearnAnywhereMessage.fileOpenDeckDone)) {
      _setFileStatus(
        LearnAnywhereMessage.copyExamplesDone,
        placeholders: <String, String>{'folder': destination},
      );
    }
  }

  /// Lets the learner pick a folder for the examples or the welcome, opening
  /// at [current] or, while that does not exist yet, at its parent.
  Future<String?> _pickExampleFolder(String current) {
    return _filePicker.pickDirectory(
      initialDirectory: _filePicker.directoryExists(current)
          ? current
          : _filePicker.directoryOf(current),
    );
  }

  // --- Session statistics auto-save target (§3.7) ---------------------------
  //
  // Session `.sta` writes are serialized through this chain so overlapping
  // per-answer saves never race, and so a slow write never stalls the UI (each
  // save is queued, not awaited by the caller).
  Future<void> _statsSaveChain = Future<void>.value();

  /// Queues a write of [snapshot]'s statistics to [target] behind any pending
  /// session save. Failures are swallowed: an unwritable auto-save must not
  /// interrupt a live session (manual Save and the pre-switch save still
  /// surface errors normally).
  void _queueStatsSave(DesktopDocument snapshot, String target) {
    _statsSaveChain = _statsSaveChain.then((_) async {
      try {
        await _fileService.writeStatistics(snapshot, target);
      } on Object {
        // Silent during a session; see doc comment.
      }
    });
  }

  /// Queues a write of [snapshot]'s lifetime record to `<deck>_alltime.sta`
  /// behind any pending session save.
  ///
  /// Deliberately on the same serialised chain as [_queueStatsSave] and with
  /// the same silence: two records are written per answer and neither may
  /// stall or interrupt a live session. Unlike the session save this is NOT
  /// gated on the auto-save-statistics option — that option decides whether a
  /// resumable session file exists, and letting it govern the lifetime record
  /// would mean turning off resumable sessions silently stops the learner's
  /// progress record.
  ///
  /// Silent is not the same as unnoticed. A REFUSED write is not a failure —
  /// it is the record saying it may not touch that file, and every write after
  /// it says the same — so the outcome is carried back to the document
  /// ([_noteAllTimeRefusal]) and the all-time statistics report it on screen.
  /// A genuine failure stays swallowed: it may well succeed next answer.
  void _queueAllTimeSave(DesktopDocument snapshot) {
    final String? deckPath = snapshot.deckPath;
    if (deckPath == null) {
      return;
    }
    _statsSaveChain = _statsSaveChain.then((_) async {
      try {
        final AllTimeWriteOutcome outcome = await _fileService
            .writeAllTimeStatistics(snapshot);
        if (outcome == AllTimeWriteOutcome.refused) {
          _noteAllTimeRefusal(deckPath);
        }
      } on Object {
        // Silent during a session; see doc comment.
      }
    });
  }

  /// Marks the live document's lifetime record as refused a write at [path].
  ///
  /// The refusal turns up on a queued write, which by then holds a snapshot,
  /// so it is only applied while the live document is still the same deck at
  /// the same path: a refusal belonging to the deck that has just been
  /// replaced must not warn about the one that replaced it.
  void _noteAllTimeRefusal(String path) {
    if (!mounted || _document.deckPath != path || _document.allTime.isRefused) {
      return;
    }
    setState(() {
      _document = _document.copyWith(
        allTime: _document.allTime.refusedAt(path),
      );
    });
  }

  /// Writes the lifetime record out and waits for the whole save chain to
  /// drain, so nothing is still queued when the deck leaves memory.
  ///
  /// Run before new, open, merge, close and exit — every action that drops the
  /// current units — because the per-answer writes are queued, not awaited.
  Future<void> _flushAllTimeStatistics() async {
    _queueAllTimeSave(_document);
    await _statsSaveChain;
  }

  /// Queues a prune of old timestamped session `.sta` files behind any
  /// pending save, so it runs after [target]'s own write lands and never
  /// races it. A no-op when retention is off (`keepStatisticsVersions == 0`)
  /// or the deck has no folder to scan. Failures are swallowed — the same
  /// "must not interrupt a live session" rule as [_queueStatsSave].
  void _queuePruneOldStatistics(String target) {
    final int keep = _settings.keepStatisticsVersions;
    final String? deckPath = _document.deckPath;
    if (keep <= 0 || deckPath == null) {
      return;
    }
    _statsSaveChain = _statsSaveChain.then((_) async {
      try {
        await _fileService.pruneTimestampedStatistics(
          deckPath,
          keep: keep,
          protectPath: target,
        );
      } on Object {
        // Silent during a session; see doc comment.
      }
    });
  }

  /// Clears the current statistics, draining any queued session write first.
  ///
  /// The drain matters because the clear's own flush goes straight to disk: a
  /// per-answer write still sitting on [_statsSaveChain] would otherwise land
  /// *after* it and put an older snapshot in the file the clear was preserving
  /// — and with the target released, nothing would ever correct it.
  ///
  /// Throws whatever the flush throws; every caller runs it inside
  /// [_guardedFileOperation] so a failed write reports and leaves the numbers
  /// alone rather than losing both.
  Future<DesktopDocument> _clearCurrentStatistics() async {
    await _statsSaveChain;
    return _fileService.clearCurrentStatistics(_document);
  }

  /// Gate run when a session is about to start in [mode].
  ///
  /// Warns when the statistics on hand were recorded in a different kind of
  /// mode, then ensures an auto-save target exists. Returns `false` to abort.
  Future<bool> _prepareSessionStart(SessionMode mode) async {
    if (!await _confirmModeSwitch(mode) || !mounted) {
      return false;
    }
    setState(() {
      _document = _document.copyWith(lastSessionMode: mode);
    });
    _ensureAutoSaveTargetForSession();
    return true;
  }

  /// Prompts when [mode] and the mode the current statistics came from sit on
  /// opposite sides of the Level-Learning divide.
  ///
  /// Only that divide matters: the drill-style modes have always shared the
  /// same counters, so switching among them is not worth a prompt. Silent when
  /// nothing has been recorded yet, or when the recording mode is unknown (a
  /// `.sta` written before the mode was tracked).
  Future<bool> _confirmModeSwitch(SessionMode mode) async {
    final DesktopDocument doc = _document;
    final SessionMode? last = doc.lastSessionMode;
    if (last == null) {
      return true;
    }
    final bool wasLevel = last == SessionMode.levelLearning;
    final bool isLevel = mode == SessionMode.levelLearning;
    if (wasLevel == isLevel) {
      return true;
    }
    if (!hasRecordedStatistics(
      statistics: doc.statistics,
      levelStatistics: doc.levelStatistics,
    )) {
      return true;
    }
    final _ModeSwitchChoice? choice = await _showModeSwitchDialog(
      toLevelLearning: isLevel,
    );
    switch (choice) {
      case null:
      case _ModeSwitchChoice.cancel:
        return false;
      case _ModeSwitchChoice.keep:
        return true;
      case _ModeSwitchChoice.startFresh:
        if (!mounted) {
          return false;
        }
        // Starting fresh is a clear, so it flushes and releases the auto-save
        // target too — _prepareSessionStart then mints the file of the session
        // about to begin. Guarded because this runs inside a session start that
        // nobody awaits: an unguarded throw here would be swallowed whole and
        // leave the Start button looking dead.
        DesktopDocument? cleared;
        await _guardedFileOperation(() async {
          cleared = await _clearCurrentStatistics();
        });
        if (cleared == null || !mounted) {
          return false;
        }
        setState(() {
          _document = cleared!;
        });
        return true;
    }
  }

  /// Shows the mode-switch prompt. [toLevelLearning] picks the wording and the
  /// "keep" button's label (seeding levels vs. plain carry-over).
  Future<_ModeSwitchChoice?> _showModeSwitchDialog({
    required bool toLevelLearning,
  }) async {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    return showDialog<_ModeSwitchChoice>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            messages.message(LearnAnywhereMessage.sessionModeSwitchTitle),
          ),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    messages.message(
                      toLevelLearning
                          ? LearnAnywhereMessage.sessionModeSwitchToLevelBody
                          : LearnAnywhereMessage.sessionModeSwitchToDrillBody,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    messages.message(
                      LearnAnywhereMessage.sessionModeSwitchFreshWarning,
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () =>
                  Navigator.of(context).pop(_ModeSwitchChoice.cancel),
              child: Text(messages.message(LearnAnywhereMessage.actionCancel)),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.of(context).pop(_ModeSwitchChoice.startFresh),
              child: Text(
                messages.message(LearnAnywhereMessage.sessionModeSwitchFresh),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(_ModeSwitchChoice.keep),
              child: Text(
                messages.message(
                  toLevelLearning
                      ? LearnAnywhereMessage.sessionModeSwitchSeed
                      : LearnAnywhereMessage.sessionModeSwitchKeep,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Ensures a session started with no `.sta` loaded gets a fresh timestamped
  /// auto-save target created in the deck's statistics folder. A no-op when
  /// auto-saving is off, a target already exists (loaded/adopted/created), or
  /// the deck is unsaved (no folder to derive from).
  void _ensureAutoSaveTargetForSession() {
    final DesktopDocument doc = _document;
    if (!doc.autoSaveStatistics ||
        doc.autoSaveTargetPath != null ||
        doc.deckPath == null) {
      return;
    }
    final String target = _fileService.timestampedStatisticsPath(
      doc.deckPath!,
      DateTime.now(),
    );
    setState(() {
      _document = _document.copyWith(
        autoSaveTargetPath: target,
        statisticsPath: target,
      );
    });
    // Write the initial file immediately so it appears at session start.
    _queueStatsSave(_document, target);
    _queuePruneOldStatistics(target);
  }

  /// Adds one attempt's learning time to both records and its counters to the
  /// deck's lifetime record, and queues the lifetime write.
  ///
  /// Runs before [_persistSessionStatistics], so the session file written for
  /// this answer already holds its time. [attempt] carries exactly what the
  /// working record took, so a suppressed or uncounted attempt changes no
  /// lifetime counter — but its time still reaches the lifetime file, and only
  /// an attempt carrying neither writes nothing. That write is queued here
  /// rather than in [_persistSessionStatistics] because that one stops when
  /// auto-saving is off, and the lifetime record must not.
  void _recordAttempt(RecordedAttempt attempt) {
    setState(() => _document = _document.withAttempt(attempt));
    if (!attempt.isEmpty) {
      _queueAllTimeSave(_document);
    }
  }

  /// Persists statistics to the auto-save target after each check→continue
  /// cycle (§3.7). A no-op when auto-saving is suspended or off.
  void _persistSessionStatistics() {
    final DesktopDocument doc = _document;
    final String? target = doc.autoSaveTargetPath;
    if (!doc.autoSaveStatistics || target == null) {
      return;
    }
    _queueStatsSave(doc, target);
  }

  /// Auto-saves statistics to the active auto-save target before an action that
  /// would drop the current units from memory (open/new/merge/clear/exit).
  ///
  /// The target is always a file the user opted into (created this session,
  /// chosen via "Save stats as", or adopted on load), so no overwrite prompt is
  /// needed — the whole point of the target is that we keep writing to it. The
  /// `Future<bool>` return is kept so callers can still abort on failure; it
  /// only reports `false` if a caller-visible cancellation is ever reintroduced.
  Future<bool> _confirmAndAutoSaveStats() async {
    // The lifetime record goes first and unconditionally: it is not governed
    // by the auto-save option, and this is the last moment before the deck it
    // belongs to leaves memory.
    await _flushAllTimeStatistics();
    final DesktopDocument doc = _document;
    final String? target = doc.autoSaveTargetPath;
    if (!doc.autoSaveStatistics || target == null || doc.deck.units.isEmpty) {
      return true;
    }
    await _guardedFileOperation(() async {
      _document = await _fileService.saveStatistics(doc, target);
    });
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    // Refresh the top-level accelerator map (char -> action) for the current
    // locale; [_handleMenuAccelerator] reads it. Top-level accelerators are
    // handled there (NOT via MenuAcceleratorLabel) so they can be scoped to "no
    // menu open" and so the key is marked handled at the HardwareKeyboard level,
    // which silences the Windows Alt "ding". See docs/menu-alt-mnemonics.md.
    _topLevelAccelerators = _buildTopLevelAccelerators(messages);
    return Scaffold(
      appBar: AppBar(
        title: Text(messages.appTitle),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Material(
            color: Theme.of(context).colorScheme.surfaceContainer,
            child: Scrollbar(
              controller: _menuScrollController,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: _menuScrollController,
                scrollDirection: Axis.horizontal,
                child: MenuBar(children: _menuChildren(messages)),
              ),
            ),
          ),
          // The content lives in a dedicated FocusScope so focus can be
          // restored here after the AppBar menus or a dialog steal it; see
          // [_restoreContentFocus].
          //
          // The Shortcuts/Actions pair provides a global ESC handler: any
          // non-root screen that does not handle ESC internally (Statistics,
          // Lexicon, About, Options, Mask Editor) is returned to home. Screens
          // with their own inner Shortcuts (UnitEditor, LearnSession) take
          // priority because Flutter processes the innermost Shortcuts first.
          //
          // F1 (the user guide) deliberately does NOT live here — see
          // [_handleHelpKey] for why it needs a HardwareKeyboard handler, and
          // [_showHelpDialog] for why the guide is a dialog and not a route.
          Expanded(
            child: Shortcuts(
              shortcuts: const <ShortcutActivator, Intent>{
                SingleActivator(LogicalKeyboardKey.escape): _GoHomeIntent(),
              },
              child: Actions(
                actions: <Type, Action<Intent>>{
                  _GoHomeIntent: CallbackAction<_GoHomeIntent>(
                    onInvoke: (_) {
                      if (_route != _DesktopRoute.home &&
                          _route != _DesktopRoute.fileOperations) {
                        _selectRoute(_DesktopRoute.home);
                      }
                      return null;
                    },
                  ),
                },
                child: FocusScope(
                  node: _contentFocusScope,
                  child: _framedContentForRoute(context, messages),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Builds the top-level accelerator map (lower-case access char -> action),
  /// keyed off each top-level label's `&` marker so it stays in sync with the
  /// localized strings.
  ///
  /// Submenu entries open their menu via a [MenuController]; the direct-action
  /// entry (Lexicon) selects its route. Consumed by
  /// [_handleMenuAccelerator] only while no menu is open; once a menu opens, its
  /// items' own [MenuAcceleratorLabel] accelerators take over Alt+<letter>.
  Map<String, VoidCallback> _buildTopLevelAccelerators(
    LearnAnywhereLocalizations messages,
  ) {
    final List<(LearnAnywhereMessage, VoidCallback)> entries =
        <(LearnAnywhereMessage, VoidCallback)>[
          (LearnAnywhereMessage.menuFile, () => _fileMenuController.open()),
          (LearnAnywhereMessage.menuEdit, () => _editMenuController.open()),
          (LearnAnywhereMessage.menuLearn, () => _learnMenuController.open()),
          (
            LearnAnywhereMessage.menuStatistics,
            () => _statisticsMenuController.open(),
          ),
          (
            LearnAnywhereMessage.menuLexicon,
            () => _selectRoute(_DesktopRoute.lexicon),
          ),
          (
            LearnAnywhereMessage.menuOptions,
            () => _optionsMenuController.open(),
          ),
          (LearnAnywhereMessage.menuHelp, () => _helpMenuController.open()),
        ];
    final Map<String, VoidCallback> accelerators = <String, VoidCallback>{};
    for (final (LearnAnywhereMessage message, VoidCallback action) in entries) {
      final String? key = MenuAcceleratorDisplayLabel.accessKeyOf(
        messages.message(message),
      );
      if (key != null) {
        accelerators[key] = action;
      }
    }
    return accelerators;
  }

  // Each build() would create new widget objects, causing _MenuAnchorState
  // .didUpdateWidget to fire on every unrelated setState (route changes, session
  // progress, clock ticks, etc.) and cascade through all MenuAcceleratorLabel
  // instances. Flutter's fast-path (skip update when child.widget == newWidget)
  // is never reached, so the resulting churn competes with
  // _MenuAcceleratorLabelState._listenToKeyEvent and causes intermittent ~1 s
  // delays before Alt-key underlines appear. Caching restores the fast-path.
  List<Widget> _menuChildren(LearnAnywhereLocalizations messages) {
    final (String, _AppTheme, int, bool) key = (
      messages.locale.languageCode,
      widget.appTheme,
      widget.zoomPercent,
      widget.contentFrameEnabled,
    );
    if (_cachedMenuKey != key) {
      _cachedMenuChildren = null;
      _cachedMenuKey = key;
    }
    return _cachedMenuChildren ??= _buildMenuChildren(messages);
  }

  List<Widget> _buildMenuChildren(LearnAnywhereLocalizations messages) {
    return <Widget>[
      // 1. File
      SubmenuButton(
        controller: _fileMenuController,
        onOpen: _onMenuOpened,
        onClose: _onMenuClosed,
        menuChildren: <Widget>[
          _commandItem(messages, LearnAnywhereMessage.fileOpenDeck),
          _commandItem(messages, LearnAnywhereMessage.fileAddMergeDeck),
          _commandItem(
            messages,
            LearnAnywhereMessage.fileUpdateFromNewVersion,
          ),
          _commandItem(messages, LearnAnywhereMessage.fileSave),
          _commandItem(messages, LearnAnywhereMessage.fileSaveAs),
          _commandItem(messages, LearnAnywhereMessage.fileNewDeck),
          const _MenuSeparator(),
          _commandItem(messages, LearnAnywhereMessage.fileLoadMask),
          _commandItem(messages, LearnAnywhereMessage.fileSaveMask),
          _commandItem(messages, LearnAnywhereMessage.fileSaveMaskAs),
          const _MenuSeparator(),
          // Load/Save/Save-as/Clear share the Statistics screen's handlers (C12).
          _commandItem(messages, LearnAnywhereMessage.statisticsLoad),
          _commandItem(messages, LearnAnywhereMessage.statisticsSave),
          _commandItem(messages, LearnAnywhereMessage.fileSaveStatsAs),
          _commandItem(messages, LearnAnywhereMessage.statisticsClearCurrent),
          const _MenuSeparator(),
          _commandItem(messages, LearnAnywhereMessage.fileExit),
        ],
        child: MenuAcceleratorDisplayLabel(
          messages.message(LearnAnywhereMessage.menuFile),
        ),
      ),
      // 2. Edit (absorbs Mask Editor)
      SubmenuButton(
        controller: _editMenuController,
        onOpen: _onMenuOpened,
        onClose: _onMenuClosed,
        menuChildren: <Widget>[
          MenuItemButton(
            onPressed: () => _selectRoute(_DesktopRoute.editor),
            child: MenuAcceleratorLabel(
              messages.message(LearnAnywhereMessage.menuEditUnitEditor),
              builder: menuAcceleratorBuilder,
            ),
          ),
          MenuItemButton(
            onPressed: _openEditorSearch,
            child: MenuAcceleratorLabel(
              messages.message(LearnAnywhereMessage.menuEditSearchUnit),
              builder: menuAcceleratorBuilder,
            ),
          ),
          MenuItemButton(
            onPressed: _openEditorJump,
            child: MenuAcceleratorLabel(
              messages.message(LearnAnywhereMessage.menuEditJumpToNumber),
              builder: menuAcceleratorBuilder,
            ),
          ),
          const _MenuSeparator(),
          MenuItemButton(
            onPressed: _openMaskEditor,
            child: MenuAcceleratorLabel(
              messages.message(LearnAnywhereMessage.menuMaskEditor),
              builder: menuAcceleratorBuilder,
            ),
          ),
          MenuItemButton(
            onPressed: _updateMaskCopies,
            child: MenuAcceleratorLabel(
              messages.message(
                LearnAnywhereMessage.menuEditUpdateMaskCopies,
              ),
              builder: menuAcceleratorBuilder,
            ),
          ),
        ],
        child: MenuAcceleratorDisplayLabel(
          messages.message(LearnAnywhereMessage.menuEdit),
        ),
      ),
      // 3. Learn (setup vs. start/resume — see [_openLearnSetup]/[_continueLearn])
      SubmenuButton(
        controller: _learnMenuController,
        onOpen: _onMenuOpened,
        onClose: _onMenuClosed,
        menuChildren: <Widget>[
          MenuItemButton(
            onPressed: _openLearnSetup,
            child: MenuAcceleratorLabel(
              messages.message(LearnAnywhereMessage.menuLearnPracticeSetup),
              builder: menuAcceleratorBuilder,
            ),
          ),
          MenuItemButton(
            onPressed: _continueLearn,
            child: MenuAcceleratorLabel(
              messages.message(
                _learnSessionActive
                    ? LearnAnywhereMessage.menuLearnContinue
                    : LearnAnywhereMessage.menuLearnWithLastSettings,
              ),
              builder: menuAcceleratorBuilder,
            ),
          ),
        ],
        child: MenuAcceleratorDisplayLabel(
          messages.message(LearnAnywhereMessage.menuLearn),
        ),
      ),
      // 4. Statistics (the screen, and the open deck's flag commands)
      SubmenuButton(
        controller: _statisticsMenuController,
        onOpen: _onMenuOpened,
        onClose: _onMenuClosed,
        menuChildren: <Widget>[
          MenuItemButton(
            onPressed: () => _selectRoute(_DesktopRoute.statistics),
            child: MenuAcceleratorLabel(
              messages.message(LearnAnywhereMessage.menuStatisticsShow),
              builder: menuAcceleratorBuilder,
            ),
          ),
          const _MenuSeparator(),
          SubmenuButton(
            menuChildren: <Widget>[
              MenuItemButton(
                // Detection switched off leaves the automatic flags as they
                // are, so rebuilding them is off too.
                onPressed: _settings.detectDifficultUnits
                    ? _recomputeAutomaticFlags
                    : null,
                child: MenuAcceleratorLabel(
                  messages.message(
                    LearnAnywhereMessage.menuStatisticsRecomputeAutomatic,
                  ),
                  builder: menuAcceleratorBuilder,
                ),
              ),
              MenuItemButton(
                onPressed: _removeManualFlags,
                child: MenuAcceleratorLabel(
                  messages.message(
                    LearnAnywhereMessage.menuStatisticsRemoveManual,
                  ),
                  builder: menuAcceleratorBuilder,
                ),
              ),
            ],
            child: MenuAcceleratorLabel(
              messages.message(
                LearnAnywhereMessage.menuStatisticsManageDifficult,
              ),
              builder: menuAcceleratorBuilder,
            ),
          ),
        ],
        child: MenuAcceleratorDisplayLabel(
          messages.message(LearnAnywhereMessage.menuStatistics),
        ),
      ),
      // 5. Lexicon (direct)
      _routeMenu(
        messages,
        LearnAnywhereMessage.menuLexicon,
        _DesktopRoute.lexicon,
        _lexiconMenuFocusNode,
      ),
      // 6. Options (new)
      SubmenuButton(
        controller: _optionsMenuController,
        onOpen: _onMenuOpened,
        onClose: _onMenuClosed,
        menuChildren: <Widget>[
          MenuItemButton(
            onPressed: () => _selectRoute(_DesktopRoute.queryOptions),
            child: MenuAcceleratorLabel(
              messages.message(LearnAnywhereMessage.menuOptionsAdvancedLearning),
              builder: menuAcceleratorBuilder,
            ),
          ),
          // Absent, not disabled, on a host that cannot speak: a screen for
          // choosing between voices a machine does not have would offer
          // nothing, and the whole feature is hidden there already. Linux
          // without Speech Dispatcher is not such a host: its rows say each
          // language has no voice, which is what tells the learner to install it.
          if (widget.speechEngine.isAvailable)
            MenuItemButton(
              onPressed: () => _selectRoute(_DesktopRoute.speechSettings),
              child: MenuAcceleratorLabel(
                messages.message(LearnAnywhereMessage.menuOptionsSpeech),
                builder: menuAcceleratorBuilder,
              ),
            ),
          const _MenuSeparator(),
          SubmenuButton(
            menuChildren: <Widget>[
              RadioMenuButton<_AppTheme>(
                value: _AppTheme.system,
                groupValue: widget.appTheme,
                onChanged: (_AppTheme? v) {
                  if (v != null) widget.onAppThemeChanged(v);
                },
                child: MenuAcceleratorLabel(
                  messages.message(LearnAnywhereMessage.themeSystem),
                  builder: menuAcceleratorBuilder,
                ),
              ),
              RadioMenuButton<_AppTheme>(
                value: _AppTheme.light,
                groupValue: widget.appTheme,
                onChanged: (_AppTheme? v) {
                  if (v != null) widget.onAppThemeChanged(v);
                },
                child: MenuAcceleratorLabel(
                  messages.message(LearnAnywhereMessage.themeLight),
                  builder: menuAcceleratorBuilder,
                ),
              ),
              RadioMenuButton<_AppTheme>(
                value: _AppTheme.dark,
                groupValue: widget.appTheme,
                onChanged: (_AppTheme? v) {
                  if (v != null) widget.onAppThemeChanged(v);
                },
                child: MenuAcceleratorLabel(
                  messages.message(LearnAnywhereMessage.themeDark),
                  builder: menuAcceleratorBuilder,
                ),
              ),
              RadioMenuButton<_AppTheme>(
                value: _AppTheme.darkBlue,
                groupValue: widget.appTheme,
                onChanged: (_AppTheme? v) {
                  if (v != null) widget.onAppThemeChanged(v);
                },
                child: MenuAcceleratorLabel(
                  messages.message(LearnAnywhereMessage.themeDarkBlue),
                  builder: menuAcceleratorBuilder,
                ),
              ),
              RadioMenuButton<_AppTheme>(
                value: _AppTheme.lightBlue,
                groupValue: widget.appTheme,
                onChanged: (_AppTheme? v) {
                  if (v != null) widget.onAppThemeChanged(v);
                },
                child: MenuAcceleratorLabel(
                  messages.message(LearnAnywhereMessage.themeLightBlue),
                  builder: menuAcceleratorBuilder,
                ),
              ),
            ],
            child: MenuAcceleratorLabel(
              messages.message(LearnAnywhereMessage.themeLabel),
              builder: menuAcceleratorBuilder,
            ),
          ),
          // Zoom: a radio submenu of discrete levels, mirroring Theme above.
          // Ctrl+plus / Ctrl+minus / Ctrl+zero reach the same levels without
          // opening the menu; see [_handleZoomKey].
          SubmenuButton(
            menuChildren: <Widget>[
              for (final (int level, LearnAnywhereMessage label)
                  in _zoomMenuEntries)
                RadioMenuButton<int>(
                  value: level,
                  groupValue: widget.zoomPercent,
                  onChanged: (int? v) {
                    if (v != null) widget.onZoomChanged(v);
                  },
                  child: MenuAcceleratorLabel(
                    messages.message(label),
                    builder: menuAcceleratorBuilder,
                  ),
                ),
            ],
            child: MenuAcceleratorLabel(
              messages.message(LearnAnywhereMessage.zoomLabel),
              builder: menuAcceleratorBuilder,
            ),
          ),
          // Beside Zoom, because the two are the pair that decide how the
          // program uses a large screen: zoom makes the content bigger, the
          // frame stops it hugging the corner.
          CheckboxMenuButton(
            value: widget.contentFrameEnabled,
            onChanged: (bool? value) =>
                widget.onContentFrameChanged(value ?? false),
            child: MenuAcceleratorLabel(
              messages.message(LearnAnywhereMessage.menuOptionsContentFrame),
              builder: menuAcceleratorBuilder,
            ),
          ),
          // With the other ways the screen is used: how much a game shows
          // and moves.
          MenuItemButton(
            onPressed: _promptGamesSettings,
            child: MenuAcceleratorLabel(
              messages.message(LearnAnywhereMessage.menuOptionsGames),
              builder: menuAcceleratorBuilder,
            ),
          ),
          SubmenuButton(
            menuChildren: <Widget>[
              RadioMenuButton<Locale>(
                value: const Locale('en'),
                groupValue: widget.locale,
                onChanged: (Locale? v) {
                  if (v != null) widget.onLocaleChanged(v);
                },
                child: MenuAcceleratorLabel(
                  messages.message(LearnAnywhereMessage.languageEnglish),
                  builder: menuAcceleratorBuilder,
                ),
              ),
              RadioMenuButton<Locale>(
                value: const Locale('de'),
                groupValue: widget.locale,
                onChanged: (Locale? v) {
                  if (v != null) widget.onLocaleChanged(v);
                },
                child: MenuAcceleratorLabel(
                  messages.message(LearnAnywhereMessage.languageGerman),
                  builder: menuAcceleratorBuilder,
                ),
              ),
            ],
            child: MenuAcceleratorLabel(
              messages.message(LearnAnywhereMessage.languageLabel),
              builder: menuAcceleratorBuilder,
            ),
          ),
          const _MenuSeparator(),
          SubmenuButton(
            menuChildren: <Widget>[
              CheckboxMenuButton(
                value: _document.autoLoadStatistics,
                onChanged: (bool? value) => _setAutoLoadStats(value ?? false),
                child: MenuAcceleratorLabel(
                  messages.message(
                    LearnAnywhereMessage.menuOptionsAutoLoadStats,
                  ),
                  builder: menuAcceleratorBuilder,
                ),
              ),
              CheckboxMenuButton(
                value: _document.autoSaveStatistics,
                onChanged: (bool? value) => _setAutoSaveStats(value ?? false),
                child: MenuAcceleratorLabel(
                  messages.message(
                    LearnAnywhereMessage.menuOptionsAutoSaveStats,
                  ),
                  builder: menuAcceleratorBuilder,
                ),
              ),
              MenuItemButton(
                onPressed: _promptKeepStatisticsVersions,
                child: MenuAcceleratorLabel(
                  messages
                      .message(LearnAnywhereMessage.menuOptionsKeepStatistics)
                      .replaceAll(
                        '{count}',
                        _settings.keepStatisticsVersions.toString(),
                      ),
                  builder: menuAcceleratorBuilder,
                ),
              ),
            ],
            child: MenuAcceleratorLabel(
              messages.message(LearnAnywhereMessage.menuOptionsStatistics),
              builder: menuAcceleratorBuilder,
            ),
          ),
          MenuItemButton(
            onPressed: _promptDetectionSettings,
            child: MenuAcceleratorLabel(
              messages.message(LearnAnywhereMessage.menuOptionsDifficultUnits),
              builder: menuAcceleratorBuilder,
            ),
          ),
          const _MenuSeparator(),
          MenuItemButton(
            onPressed: _promptStartFolder,
            child: MenuAcceleratorLabel(
              messages.message(LearnAnywhereMessage.menuOptionsStartFolder),
              builder: menuAcceleratorBuilder,
            ),
          ),
        ],
        child: MenuAcceleratorDisplayLabel(
          messages.message(LearnAnywhereMessage.menuOptions),
        ),
      ),
      // 7. Help
      SubmenuButton(
        controller: _helpMenuController,
        onOpen: _onMenuOpened,
        onClose: _onMenuClosed,
        menuChildren: <Widget>[
          MenuItemButton(
            // Opens over the current screen, exactly like F1 — picking it in
            // the middle of a session must not end the session.
            onPressed: () => unawaited(_showHelpDialog()),
            child: MenuAcceleratorLabel(
              messages.message(LearnAnywhereMessage.helpUserGuide),
              builder: menuAcceleratorBuilder,
            ),
          ),
          MenuItemButton(
            // Over the current screen too, like the guide it can lead to.
            onPressed: () => unawaited(_showWhatsNew()),
            child: MenuAcceleratorLabel(
              messages.message(LearnAnywhereMessage.helpWhatsNew),
              builder: menuAcceleratorBuilder,
            ),
          ),
          MenuItemButton(
            onPressed: () => unawaited(_copyExamples()),
            child: MenuAcceleratorLabel(
              messages.message(LearnAnywhereMessage.helpCopyExamples),
              builder: menuAcceleratorBuilder,
            ),
          ),
          MenuItemButton(
            onPressed: () => _selectRoute(_DesktopRoute.about),
            child: MenuAcceleratorLabel(
              messages.message(LearnAnywhereMessage.helpAbout),
              builder: menuAcceleratorBuilder,
            ),
          ),
        ],
        child: MenuAcceleratorDisplayLabel(
          messages.message(LearnAnywhereMessage.menuHelp),
        ),
      ),
    ];
  }

  MenuItemButton _commandItem(
    LearnAnywhereLocalizations messages,
    LearnAnywhereMessage message,
  ) {
    return MenuItemButton(
      onPressed: () => _runFileCommand(message),
      child: MenuAcceleratorLabel(messages.message(message), builder: menuAcceleratorBuilder),
    );
  }

  MenuItemButton _routeMenu(
    LearnAnywhereLocalizations messages,
    LearnAnywhereMessage message,
    _DesktopRoute route,
    FocusNode focusNode, {
    VoidCallback? onPressed,
  }) {
    return MenuItemButton(
      onPressed: onPressed ?? () => _selectRoute(route),
      // Skip-traversal node so arrow navigation jumps over this submenu-less entry.
      focusNode: focusNode,
      // Top-level direct action: display-only label; activation is handled by
      // [_handleMenuAccelerator] so it doesn't collide with open-submenu items.
      child: MenuAcceleratorDisplayLabel(messages.message(message)),
    );
  }

  /// Learn ▸ Practice setup: opens the Learn page on its setup screen.
  ///
  /// The reset signal makes an already-open page leave whatever it is showing
  /// (a running session or the completion view) and return to setup.
  void _openLearnSetup() {
    setState(() => _learnResetSignal++);
    _selectRoute(_DesktopRoute.learn);
  }

  /// Learn ▸ "Learn with last settings" / "Continue".
  ///
  /// With no session this starts one straight away from the saved practice
  /// choices (or the defaults, when nothing has been saved yet) over the unit
  /// range the open deck was opened at or since set to; with one, running or
  /// suspended, the page goes back to its card.
  void _continueLearn() {
    // One-frame request: the page consumes it on creation or on rebuild, so
    // it is cleared again right after this frame.
    setState(() => _learnStartRequested = true);
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (mounted && _learnStartRequested) {
        setState(() => _learnStartRequested = false);
      }
    });
    _selectRoute(_DesktopRoute.learn);
  }

  /// Tracks whether a learning session exists, running or suspended, so the
  /// Learn menu can offer "Continue" instead of a fresh start and the learn
  /// page is kept while the learner is on another screen.
  ///
  /// Every real end of a session passes through here — the pool mastered,
  /// Start new session, another deck replacing this one — so this is also
  /// where the end of a session runs automatic detection. Stepping away to
  /// another screen suspends a session and never comes through here.
  /// Closing the window with a session does not come through here either;
  /// [_confirmAndExit] runs it.
  void _setLearnSessionActive(bool active) {
    if (!mounted || _learnSessionActive == active) {
      return;
    }
    setState(() {
      _learnSessionActive = active;
      // The menu cache is keyed by what comes down from the app; this label
      // depends on session state, so drop the cache by hand.
      _cachedMenuChildren = null;
    });
    if (!active) {
      unawaited(_flagDetectedUnits());
    }
  }

  void _selectRoute(_DesktopRoute route) {
    // Leaving the learn route suspends a session; the page is kept behind the
    // new screen (see [_framedContentForRoute]).
    setState(() {
      // Snapshot the document when first entering the editor so Cancel can
      // revert to it. Re-entering menu actions while already editing keep the
      // original snapshot.
      if (route == _DesktopRoute.editor && _route != _DesktopRoute.editor) {
        _editorSnapshot = _document;
        // Land on the last unit — the common case is appending new ones —
        // rather than the first, which used to require a manual jump.
        final int unitCount = _document.deck.units.length;
        _editorInitialIndex = unitCount == 0 ? null : unitCount - 1;
      }
      _route = route;
    });
    // Learn/Statistics/Lexicon/Edit are opened from MenuBar entries outside
    // the content FocusScope; re-assert focus so the destination page's
    // F-key/Esc shortcuts are live immediately.
    _restoreContentFocus();
  }

  /// Finishes editing (F10/Done): keeps the changes and drops the snapshot.
  void _finishEditor() {
    _editorSnapshot = null;
    _selectRoute(_DesktopRoute.home);
  }

  /// Cancels editing (Esc): if the deck changed since the editor opened, asks
  /// to discard; on confirm, restores the snapshot (deck, statistics, and
  /// range) before returning home.
  Future<void> _cancelEditor() async {
    final DesktopDocument? snapshot = _editorSnapshot;
    final bool changed =
        snapshot != null &&
        encodeDeckJson(_document.deck) != encodeDeckJson(snapshot.deck);
    if (changed) {
      final bool discard = await _confirm(
        LearnAnywhereMessage.confirmDiscardEdits,
      );
      if (!discard) {
        return;
      }
      final UnitRangeSelection rangeBefore = _range;
      setState(() {
        _document = snapshot;
        _range = fitUnitRange(_range, _document.deck.units.length);
        _learnParameters = _learnParameters.copyWith(
          startIndex: _range.startUnit,
          endIndex: _range.endUnit,
        );
      });
      _saveIfRangeChanged(rangeBefore);
    }
    _editorSnapshot = null;
    if (mounted) {
      _selectRoute(_DesktopRoute.home);
    }
  }

  /// Opens the Mask Editor on the `.inf` LINKED to the loaded deck (Step 4).
  ///
  /// Resolves the linked mask by scanning the deck's OWN directory for an
  /// `.inf` whose maskId matches the deck's embedded maskId. If none exists,
  /// offers to create one from the embedded mask (reusing its maskId — never
  /// minting a new one). When no deck is saved yet, edits the in-memory mask
  /// and prompts for a save target on close. The deck's embedded mask is a
  /// read-only cache and is never edited here.
  Future<void> _openMaskEditor() async {
    final String? deckPath = _document.deckPath;
    if (deckPath == null) {
      // _lastMaskPath is "the last .inf this app touched" — unrelated to the
      // in-memory mask's identity unless it demonstrably describes the SAME
      // mask. Reusing it blindly can silently overwrite a completely
      // different mask file (see B8). Only reuse it when its own maskId
      // matches; otherwise the editor targets no file and prompts for a save
      // destination on close.
      String? resolvedPath;
      final String? candidate = _lastMaskPath;
      if (candidate != null) {
        try {
          final LearningMask candidateMask = await _fileService.readMask(
            candidate,
          );
          if (candidateMask.maskId == _document.mask.maskId) {
            resolvedPath = candidate;
          }
        } on Object {
          resolvedPath = null;
        }
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _maskEditorMask = _document.mask;
        _maskEditorSnapshot = _document.mask;
        _maskEditorPath = resolvedPath;
        _maskEditorDirty = false;
        _editorInitialIndex = null;
        _route = _DesktopRoute.maskEditor;
      });
      return;
    }
    String? linked;
    try {
      linked = await _fileService.findLinkedMaskPath(
        deckPath,
        _document.mask.maskId,
      );
    } on Object {
      linked = null;
    }
    if (linked == null) {
      final bool create = await _confirm(
        LearnAnywhereMessage.confirmCreateLinkedMask,
      );
      if (!create) {
        return;
      }
    }
    final String? resolvedLink = linked;
    await _guardedFileOperation(() async {
      final LearningMask editMask;
      final String infPath;
      if (resolvedLink != null) {
        editMask = await _fileService.readMask(resolvedLink);
        infPath = resolvedLink;
      } else {
        infPath = await _fileService.createLinkedMask(deckPath, _document.mask);
        editMask = _document.mask;
        _setLastDir('inf', infPath);
        unawaited(_saveSettings());
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _maskEditorMask = editMask;
        _maskEditorSnapshot = editMask;
        _maskEditorPath = infPath;
        _maskEditorDirty = false;
        _editorInitialIndex = null;
        _route = _DesktopRoute.maskEditor;
      });
    });
  }

  /// Saves the edited `.inf` (bumping its revision) when it has changed, then
  /// propagates it to same-directory decks (Step 6) and returns home. An
  /// unedited session leaves the file untouched.
  Future<void> _closeMaskEditor() async {
    final LearningMask? mask = _maskEditorMask;
    if (mask == null || !_maskEditorDirty) {
      _clearMaskEditorState();
      _selectRoute(_DesktopRoute.home);
      return;
    }
    String? path = _maskEditorPath;
    if (path == null) {
      path = await _pickSavePath(
        extension: 'inf',
        typeLabel: LearnAnywhereMessage.filePickerMaskType,
        suggestedName: _suggestedName(
          _lastMaskPath ?? _settings.lastMaskPath,
          'learn_anywhere.inf',
        ),
      );
      if (path == null) {
        // Cancelled the save target: stay in the editor rather than lose edits.
        return;
      }
    }
    final String infPath = _ensureExtension(path, 'inf');
    // A revision is bumped on each `.inf` save.
    var saved = mask.copyWith(revision: mask.revision + 1);
    final String directory = _filePicker.directoryOf(infPath);

    await _guardedFileOperation(() async {
      // Tier-1 propagation: classify same-directory decks sharing this maskId.
      final MaskPropagationPlan plan = await _fileService.planMaskPropagation(
        maskDirectory: directory,
        newMask: saved,
        excludePaths: <String>[
          if (_document.deckPath != null) _document.deckPath!,
        ],
      );

      if (plan.hasBreaking) {
        final _PropagationChoice? choice =
            await _showBreakingPropagationDialog(plan);
        if (choice == null || choice == _PropagationChoice.cancel) {
          // Nothing written; stay in the editor with edits intact.
          return;
        }
        if (choice == _PropagationChoice.fork) {
          // Fork: the .inf becomes a brand-new mask; no existing deck matches
          // its new id, so nothing propagates. Existing decks keep the old one.
          saved = saved.copyWith(maskId: mintNewMaskId());
          await _fileService.saveMask(saved, infPath);
          _finishMaskSave(infPath, saved, updatedDeckCount: 0);
          return;
        }
        // Force: accept the data loss and overwrite every matching deck.
        await _fileService.saveMask(saved, infPath);
        final List<MaskWriteResult> propagationResults = await _fileService
            .applyMaskPropagation(newMask: saved, deckPaths: plan.allPaths);
        final bool openDeckWritten = await _applyMaskToLoadedDeck(
          saved,
          force: true,
        );
        _finishMaskSave(
          infPath,
          saved,
          updatedDeckCount:
              propagationResults.where((MaskWriteResult r) => r.succeeded).length +
              (openDeckWritten ? 1 : 0),
        );
        return;
      }

      // No breaking decks: ask which compatible siblings to update (unless
      // there are none, in which case there is nothing to confirm).
      List<String> toUpdate = plan.compatible;
      if (plan.compatible.isNotEmpty) {
        final List<String>? checked = await _showPropagationConfirmDialog(
          plan.compatible,
        );
        if (checked == null) {
          // Cancelled: nothing written; stay in the editor with edits intact.
          return;
        }
        toUpdate = checked;
      }
      await _fileService.saveMask(saved, infPath);
      final List<MaskWriteResult> propagationResults = await _fileService
          .applyMaskPropagation(newMask: saved, deckPaths: toUpdate);
      final bool openDeckWritten = await _applyMaskToLoadedDeck(
        saved,
        force: false,
      );
      _finishMaskSave(
        infPath,
        saved,
        updatedDeckCount:
            propagationResults.where((MaskWriteResult r) => r.succeeded).length +
            (openDeckWritten ? 1 : 0),
      );
    });
  }

  /// Confirms which compatible sibling decks to update before writing
  /// anything (Step 6 tier-1 propagation). All entries are checked by
  /// default; unchecking one leaves that deck's file untouched. Returns
  /// `null` on cancel.
  Future<List<String>?> _showPropagationConfirmDialog(
    List<String> paths,
  ) async {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    final Set<String> selected = paths.toSet();
    return showDialog<List<String>>(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setInnerState) {
            return AlertDialog(
              title: Text(
                messages.message(LearnAnywhereMessage.propagationConfirmTitle),
              ),
              content: SizedBox(
                width: 480,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        messages.message(
                          LearnAnywhereMessage.propagationConfirmBody,
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (final String path in paths)
                        Row(
                          children: <Widget>[
                            Checkbox(
                              value: selected.contains(path),
                              onChanged: (bool? value) {
                                setInnerState(() {
                                  if (value ?? false) {
                                    selected.add(path);
                                  } else {
                                    selected.remove(path);
                                  }
                                });
                              },
                            ),
                            Expanded(
                              child: Text(_filePicker.fileNameOf(path)),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    messages.message(LearnAnywhereMessage.actionCancel),
                  ),
                ),
                FilledButton(
                  onPressed: () =>
                      Navigator.of(context).pop(selected.toList()),
                  child: Text(messages.message(LearnAnywhereMessage.maskSyncApply)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// Common bookkeeping after a mask save completes.
  void _finishMaskSave(
    String infPath,
    LearningMask saved, {
    required int updatedDeckCount,
  }) {
    _lastMaskPath = infPath;
    _setLastDir('inf', infPath);
    _clearMaskEditorState();
    _setFileStatus(
      updatedDeckCount > 0
          ? LearnAnywhereMessage.fileStatusDecksUpdated
          : LearnAnywhereMessage.fileStatusMaskSaved,
      count: updatedDeckCount,
    );
    unawaited(_saveSettings());
  }

  /// Applies [saved] to the in-memory loaded deck when it is the same mask and
  /// the change is safe (or [force] is set), then writes the deck to its own
  /// file so it doesn't silently keep a stale embedded mask on disk until the
  /// next explicit File ▸ Save (Batch 12 write-through fix — previously only
  /// sibling decks were written here; see [_reconcileLinkedMask] for the
  /// complementary read-side fix).
  ///
  /// Returns whether the deck's file was written, so the caller can fold it
  /// into the "decks updated" count.
  Future<bool> _applyMaskToLoadedDeck(
    LearningMask saved, {
    required bool force,
  }) async {
    if (_document.mask.maskId != saved.maskId) {
      return false;
    }
    if (!force) {
      final MaskCompatibilityResult result = checkMaskCompatibility(
        oldMask: _document.mask,
        newMask: saved,
        units: _document.deck.units,
      );
      if (!result.isCompatible) {
        return false;
      }
    }
    final LearningDeck updatedDeck = applyMaskToDeck(_document.deck, saved);
    setState(() {
      _document = _document.copyWith(deck: updatedDeck);
    });
    final String? deckPath = _document.deckPath;
    if (deckPath == null) {
      return false;
    }
    // Through writeDeck, not a bare snapshot: the mask change leaves the
    // last-edited date alone, but unit edits still pending in memory land
    // with this whole-file write and have to be dated like any other.
    final DesktopDocument before = _document;
    final DesktopDocument written = await _fileService.writeDeck(
      before,
      deckPath,
    );
    // Adopt the written deck only if nothing replaced the document while the
    // write ran; otherwise a pending edit stays pending and the next save
    // dates it.
    if (mounted && identical(_document, before)) {
      setState(() => _document = written);
    }
    return true;
  }

  Future<_PropagationChoice?> _showBreakingPropagationDialog(
    MaskPropagationPlan plan,
  ) async {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    return showDialog<_PropagationChoice>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            messages.message(LearnAnywhereMessage.propagationBreakingTitle),
          ),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    messages.message(
                      LearnAnywhereMessage.propagationBreakingBody,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final DeckBreak deck in plan.breaking) ...<Widget>[
                    Text(
                      _filePicker.fileNameOf(deck.deckPath),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    for (final MaskBreakingReason reason in deck.reasons)
                      Text('• ${describeBreakingReason(messages, reason)}'),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () =>
                  Navigator.of(context).pop(_PropagationChoice.cancel),
              child: Text(messages.message(LearnAnywhereMessage.actionCancel)),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.of(context).pop(_PropagationChoice.fork),
              child: Text(messages.message(LearnAnywhereMessage.actionForkMask)),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(context).pop(_PropagationChoice.force),
              child: Text(
                messages.message(LearnAnywhereMessage.actionForceUpdate),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Tier-2 sync (Step 7): find every copy of the current mask under a chosen
  /// folder and update the selected ones. The current in-memory mask is the
  /// reference; copies that differ at the same revision, or decks that would
  /// break, are shown but never auto-merged.
  Future<void> _updateMaskCopies() async {
    // The Mask Editor's own mask, edits included, only while that screen is
    // showing: that is the mask the learner is looking at. Gated on the
    // route rather than on `_maskEditorMask` being non-null, because leaving
    // the editor (Escape, a menu item, any route change, opening a different
    // deck) doesn't clear that field — only Close/Cancel do — so a non-null
    // check would keep propagating an abandoned, never-saved edit long after
    // the screen closed. Every other route uses the document's mask.
    final LearningMask reference = _route == _DesktopRoute.maskEditor
        ? (_maskEditorMask ?? _document.mask)
        : _document.mask;
    // Deliberately ignores the start folder (N2): the open deck's own folder is
    // a more specific and more useful root for a copy scan than any global
    // setting, and overriding it would make the common case worse.
    final String? defaultDir = _document.deckPath == null
        ? _lastInfDir
        : _filePicker.directoryOf(_document.deckPath!);
    final String? root = await _filePicker.pickDirectory(
      initialDirectory: defaultDir,
    );
    if (root == null) {
      return;
    }
    await _guardedFileOperation(() async {
      final List<MaskSyncEntry> entries = await _fileService.scanMaskCopies(
        root: root,
        reference: reference,
      );
      if (!mounted) {
        return;
      }
      if (entries.isEmpty) {
        _setFileStatus(
          LearnAnywhereMessage.maskSyncNoneFound,
          placeholders: <String, String>{'folder': root},
        );
        return;
      }
      // The dialog stays open across as many apply rounds as the learner
      // wants, writing and re-scanning through these two callbacks, and
      // returns the paths whose writes actually landed — empty when it is
      // closed having written nothing.
      final MaskSyncOutcome outcome = await MaskSyncDialog.show(
        context,
        entries,
        referenceName: reference.name,
        referenceRevision: reference.revision,
        // Falls back to the last mask path so a standalone loaded mask
        // (deckPath null) still names its source file — the one field
        // identifying the reference must not vanish in exactly the case
        // where several same-named masks are in play.
        referenceSourcePath: _document.deckPath ?? _lastMaskPath,
        onApply: (List<String> paths) =>
            _fileService.applyMaskSync(reference: reference, paths: paths),
        onRescan: () =>
            _fileService.scanMaskCopies(root: root, reference: reference),
      );
      if (!mounted) {
        return;
      }
      // Keep the open deck in sync when its own write actually landed, even
      // if the round that wrote it then failed to re-scan (`outcome.failure`,
      // checked below). Skipping this on failure would leave `_document`
      // holding the old embedded mask while the file on disk already has the
      // new one; the next ordinary save of this deck would silently rewrite
      // that just-synced file back to the stale mask, undoing the sync with
      // nothing anywhere reporting it. So this has to run before the failure
      // is reported, not after.
      final String? deckPath = _document.deckPath;
      if (deckPath != null && outcome.written.contains(deckPath)) {
        setState(() {
          _document = _document.copyWith(
            deck: applyMaskToDeck(_document.deck, reference),
          );
        });
      }
      // Reported even when nothing was written: Cancel, Escape and the
      // barrier all reach here with an empty list, and that "nothing was
      // written" outcome gets its own message rather than reusing "Synced 0
      // copy(ies)" — the same stale-evidence problem the dialog was reworked
      // to end, and the reason how it was closed must not change what the
      // learner is told. A round that wrote nothing must not navigate the
      // learner away from wherever they ran the command — the Mask Editor
      // included, where a route change would strand unsaved edits with no
      // save prompt — whether or not the round also failed to re-scan;
      // `describeMaskSyncOutcome` makes that call, folding in the failure
      // text rather than letting it escape as a raw throw that would lose
      // the write count and navigate unconditionally.
      final MaskSyncReport report = describeMaskSyncOutcome(
        outcome,
        LearnAnywhereLocalizations.of(context),
      );
      setState(() {
        _lastFileStatus = report.text;
        if (report.navigate) {
          _route = _DesktopRoute.fileOperations;
        }
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(report.text)));
    });
  }

  /// Forks the mask currently open in the Mask Editor into a brand-new,
  /// independent mask (fresh `maskId`, revision reset to 0), written to a
  /// user-chosen `.inf` path. The original file is left untouched. This is
  /// the only way to give a mask a new identity on demand — the recovery
  /// path for decks whose identity got tangled by a prior sharing bug.
  Future<void> _forkMask() async {
    final LearningMask? mask = _maskEditorMask;
    if (mask == null) {
      return;
    }
    final String? newPath = await _pickSavePath(
      extension: 'inf',
      typeLabel: LearnAnywhereMessage.filePickerMaskType,
      suggestedName: _suggestedName(_maskEditorPath, 'learn_anywhere.inf'),
    );
    if (newPath == null) {
      return;
    }
    final String infPath = _ensureExtension(newPath, 'inf');
    final LearningMask forked = mask.copyWith(
      maskId: mintNewMaskId(),
      revision: 0,
    );
    await _guardedFileOperation(() async {
      await _fileService.saveMask(forked, infPath);
      if (!mounted) {
        return;
      }
      setState(() {
        _maskEditorMask = forked;
        _maskEditorSnapshot = forked;
        _maskEditorPath = infPath;
        _maskEditorDirty = false;
      });
      _setLastDir('inf', infPath);
      // Only offer to re-link when the currently loaded deck is actually the
      // mask being forked — never relink an unrelated in-memory document.
      if (_document.mask.maskId == mask.maskId &&
          _document.deck.units.isNotEmpty) {
        final bool relink = await _confirm(
          LearnAnywhereMessage.confirmForkRelinkDeck,
        );
        if (relink && mounted) {
          setState(() {
            _document = _document.copyWith(
              deck: applyMaskToDeck(_document.deck, forked),
            );
          });
          if (_document.deckPath != null) {
            // Drain first, for the reason spelled out in [_saveDeck]: this
            // save writes the lifetime record straight to disk.
            await _statsSaveChain;
            // Saving the deck back to its own path: the lifetime record can
            // only be the one read from beside it, so nothing to report.
            _document = (await _fileService.saveDeck(_document)).document;
          }
        }
      }
    });
  }

  void _clearMaskEditorState() {
    _maskEditorMask = null;
    _maskEditorSnapshot = null;
    _maskEditorPath = null;
    _maskEditorDirty = false;
  }

  /// Cancels the Mask Editor: if the mask changed since it was opened (or
  /// last forked/created), confirms discarding those in-memory edits, then
  /// returns home WITHOUT writing anything — mirrors [_cancelEditor] for the
  /// Unit Editor.
  Future<void> _cancelMaskEditor() async {
    final LearningMask? mask = _maskEditorMask;
    final LearningMask? snapshot = _maskEditorSnapshot;
    final bool changed =
        mask != null &&
        snapshot != null &&
        encodeMaskJson(mask) != encodeMaskJson(snapshot);
    if (changed) {
      final bool discard = await _confirm(
        LearnAnywhereMessage.confirmDiscardEdits,
      );
      if (!discard) {
        return;
      }
    }
    _clearMaskEditorState();
    if (mounted) {
      _selectRoute(_DesktopRoute.home);
    }
  }

  Future<void> _openEditorSearch() async {
    if (_document.deck.units.isEmpty) return;
    final int? index = await UnitEditorPage.openSearchDialog(
      context,
      _document.deck,
    );
    if (index != null && mounted) {
      setState(() {
        if (_route != _DesktopRoute.editor) {
          _editorSnapshot = _document;
        }
        _editorInitialIndex = index;
        _route = _DesktopRoute.editor;
      });
      _restoreContentFocus();
    }
  }

  Future<void> _openEditorJump() async {
    if (_document.deck.units.isEmpty) return;
    final int? index = await UnitEditorPage.openJumpDialog(
      context,
      _document.deck,
    );
    if (index != null && mounted) {
      setState(() {
        if (_route != _DesktopRoute.editor) {
          _editorSnapshot = _document;
        }
        _editorInitialIndex = index;
        _route = _DesktopRoute.editor;
      });
      _restoreContentFocus();
    }
  }

  /// The current screen inside its content frame (N4).
  ///
  /// The one place a width is imposed: every screen below is built exactly as
  /// it always was, and the frame is what centres it. Five policies, by route
  /// — and the catch-all is deliberate, so a route added later is framed rather
  /// than silently left in the corner:
  ///
  /// - the **session and editor** are sized from the open deck, so a mask never
  ///   scrolls sideways when it would have fitted. They keep that width with
  ///   centring off too, at the window's start: their pill and button rows
  ///   then wrap at the deck's width instead of running across the window,
  ///   and the game strip's centred picture stays over the card;
  /// - the **mask editor** derives its own width the same way, from the Fields
  ///   table it has to hold. The fixed width no longer covers that table, and a
  ///   fixed width cannot be widened by widening the window;
  /// - the **workspace** and the file-operations status keep the corner. Both
  ///   are a title over a handful of left-aligned status lines, and a frame
  ///   puts that in the middle of a mostly empty screen — which reads as text
  ///   adrift rather than as a centred layout. They are exempt whatever the
  ///   option says, because there is nothing there to centre;
  /// - **About** is exempt because it already centres and constrains itself;
  /// - everything else, the lexicon included, takes the fixed width.
  ///
  /// The learn page is kept alive behind every other screen while a session
  /// exists, so stepping away suspends the session instead of ending it.
  /// Behind another screen it is offstage, takes no focus — so its keys never
  /// fire — runs no tickers, and is told it is hidden, which stops its clock.
  Widget _framedContentForRoute(
    BuildContext context,
    LearnAnywhereLocalizations messages,
  ) {
    final bool learnInFront = _route == _DesktopRoute.learn;
    final bool keepLearn = learnInFront || _learnSessionActive;
    return Stack(
      fit: StackFit.passthrough,
      children: <Widget>[
        if (keepLearn)
          KeyedSubtree(
            key: ValueKey<int>(_learnPageGeneration),
            child: Offstage(
              offstage: !learnInFront,
              child: TickerMode(
                enabled: learnInFront,
                child: ExcludeFocus(
                  excluding: !learnInFront,
                  child: _framed(
                    context,
                    messages,
                    _DesktopRoute.learn,
                    _learnPage(hidden: !learnInFront),
                  ),
                ),
              ),
            ),
          ),
        if (!learnInFront)
          _framed(context, messages, _route, _contentForRoute()),
      ],
    );
  }

  /// [content], the screen for [route], inside its content frame.
  Widget _framed(
    BuildContext context,
    LearnAnywhereLocalizations messages,
    _DesktopRoute route,
    Widget content,
  ) {
    // The deck-sized screens keep their width with centring off too.
    final (double? width, bool sizedFromDeck) = switch (route) {
      _DesktopRoute.home ||
      _DesktopRoute.fileOperations ||
      _DesktopRoute.about => (null, false),
      _DesktopRoute.learn ||
      _DesktopRoute.editor => (_deckContentFrameWidth(context, messages), true),
      _DesktopRoute.maskEditor => (
        _maskEditorContentFrameWidth(context, messages),
        false,
      ),
      _ => (fixedContentFrameWidth(context), false),
    };
    if (width == null) return content;
    final bool centred = widget.contentFrameEnabled;
    return ContentFrame(
      enabled: centred || sizedFromDeck,
      alignment: centred
          ? AlignmentDirectional.center
          : AlignmentDirectional.centerStart,
      maxWidth: width,
      child: content,
    );
  }

  /// The deck-derived frame width, measured once per mask rather than once per
  /// build.
  ///
  /// Measuring walks every field of every category with a [TextPainter], and
  /// the session rebuilds on each answer; the cache is what keeps that off the
  /// per-answer path.
  ///
  /// The key names the **basis of the measurement**, never the setting behind
  /// it: the text scale actually in force in [context], not
  /// `widget.zoomPercent`. The two are not the same thing at the moment the
  /// level changes — the widget field is new while the theme it is measured
  /// against may not have caught up — and keying on the setting cached a width
  /// measured against the previous level, then never asked again. Keyed on the
  /// scale, the entry can only ever describe the theme it was taken from.
  double _deckContentFrameWidth(
    BuildContext context,
    LearnAnywhereLocalizations messages,
  ) {
    final LearningMask mask = _document.deck.mask;
    final (LearningMask, double, String) key = (
      mask,
      LearnAnywhereZoom.factorOf(context),
      messages.locale.languageCode,
    );
    if (_frameWidth == null || _frameWidthKey != key) {
      _frameWidthKey = key;
      _frameWidth = deckContentFrameWidth(
        context,
        mask,
        // Both screens' controls, not just the one on show, so the two share
        // a width and the mask does not shift when the learner moves between
        // them. Each contributes the widest thing on it that cannot be broken
        // across lines — the rows themselves are free to wrap to the deck's
        // width, which is the point of deriving the frame from the deck.
        minimumWidth: math.max(
          learnControlGroupWidth(context, messages),
          editorControlButtonWidth(context, messages),
        ),
      );
    }
    return _frameWidth!;
  }

  /// The Mask Editor's own frame width, memoised on the same terms.
  ///
  /// Measuring walks the table's eight headers with a [TextPainter], and the
  /// page rebuilds on every keystroke in a field name; the cache is what keeps
  /// that off the typing path.
  ///
  /// The key names the **basis of the measurement** and never the setting
  /// behind it, for exactly the reason spelled out on [_deckContentFrameWidth]:
  /// the text scale actually in force in [context], plus the language whose
  /// headers were measured.
  double _maskEditorContentFrameWidth(
    BuildContext context,
    LearnAnywhereLocalizations messages,
  ) {
    final (double, String) key = (
      LearnAnywhereZoom.factorOf(context),
      messages.locale.languageCode,
    );
    if (_maskFrameWidth == null || _maskFrameWidthKey != key) {
      _maskFrameWidthKey = key;
      _maskFrameWidth = maskEditorContentFrameWidth(context, messages);
    }
    return _maskFrameWidth!;
  }

  /// The recent-deck list both the Workspace and File operations show, built
  /// from one set of inputs so the two can never drift apart; null when there
  /// is no other deck to offer, so neither screen leaves a gap for it.
  Widget? _recentDecksList() {
    final List<String> paths = recentDecksExcluding(
      _settings.recentDeckPaths,
      _document.deckPath,
    );
    if (paths.isEmpty) {
      return null;
    }
    return RecentDecksList(
      paths: paths,
      onOpen: _openDeckPath,
      datesOf: _fileService.deckDates,
    );
  }

  Widget _contentForRoute() {
    return switch (_route) {
      _DesktopRoute.home => _HomeScreen(
        document: _document,
        recentDecks: _recentDecksList(),
        lastMaskPath: _lastMaskPath ?? _settings.lastMaskPath,
      ),
      _DesktopRoute.fileOperations => _FileOperationsStatus(
        document: _document,
        status: _lastFileStatus,
        recentDecks: _recentDecksList(),
      ),
      _DesktopRoute.editor => UnitEditorPage(
        deck: _document.deck,
        initialIndex: _editorInitialIndex,
        onChanged: _updateDeckFromEditor,
        onDone: _finishEditor,
        onCancel: _cancelEditor,
        onToggleDifficult: _toggleDifficultInEditor,
      ),
      _DesktopRoute.maskEditor => MaskEditorPage(
        // Edits the linked `.inf` mask, never the deck's embedded cache.
        mask: _maskEditorMask ?? _document.mask,
        onChanged: (LearningMask value) {
          setState(() {
            _maskEditorMask = value;
            _maskEditorDirty = true;
          });
        },
        onClose: _closeMaskEditor,
        onCancel: _cancelMaskEditor,
        linkedPath: _maskEditorPath,
        onFork: _forkMask,
      ),
      _DesktopRoute.learn => _learnPage(hidden: false),
      _DesktopRoute.queryOptions => QueryOptionsPage(
        options: _queryOptions,
        levelNamesEn: _settings.levelNamesEn,
        levelNamesDe: _settings.levelNamesDe,
        onChanged: (DesktopQueryOptions value) {
          setState(() => _queryOptions = value);
          unawaited(_saveSettings());
        },
        onLevelNamesChanged:
            (List<String> levelNamesEn, List<String> levelNamesDe) {
          setState(
            () => _settings = _settings.copyWith(
              levelNamesEn: levelNamesEn,
              levelNamesDe: levelNamesDe,
            ),
          );
          unawaited(_saveSettings());
        },
        onClose: () => _selectRoute(_DesktopRoute.home),
      ),
      _DesktopRoute.speechSettings => SpeechSettingsPage(
        engine: widget.speechEngine,
        deck: _document.deck,
        settings: _settings.speech,
        // Speech Dispatcher makes no lead-in. Decided by the engine in use
        // rather than the platform, and without widening TtsEngine, so the
        // screen offers exactly what that engine does.
        offerWakeAudio: widget.speechEngine is! SpeechDispatcherEngine,
        onChanged: (SpeechSettings value) {
          setState(() => _settings = _settings.copyWith(speech: value));
          unawaited(_saveSettings());
        },
        onClose: () => _selectRoute(_DesktopRoute.home),
      ),
      _DesktopRoute.statistics => StatisticsPage(
        deck: _document.deck,
        statistics: _document.statistics,
        statisticsSeconds: _document.statisticsSeconds,
        levelStatistics: _document.levelStatistics,
        totalSeconds: _document.allTime.learningSeconds,
        allTimeStatistics: _document.allTime.perUnit,
        allTimeLevelStatistics: _document.allTime.perLevel,
        allTimeIsRefused: _document.allTime.isRefused,
        levelNames: widget.locale.languageCode == 'de'
            ? _settings.levelNamesDe
            : _settings.levelNamesEn,
        onLoadStatistics: _loadStatistics,
        onSaveStatistics: _saveStatistics,
        onSaveStatisticsAs: () => _saveStatistics(saveAs: true),
        onClearStatistics: _clearStatistics,
        onClearAllTimeStatistics: _clearAllTimeStatistics,
        onSaveSelectedUnits: _saveSelectedUnits,
        onMarkSelectedUnits:
            (List<int> unitIndices, Set<QueryDirection> directions) =>
                _changeSelectedFlags(
                  unitIndices,
                  (LearningDeck deck, Set<int> units) =>
                      markDifficultAt(deck, units, directions),
                ),
        onUnmarkSelectedUnits:
            (List<int> unitIndices, Set<QueryDirection> directions) =>
                _changeSelectedFlags(
                  unitIndices,
                  (LearningDeck deck, Set<int> units) =>
                      unmarkDifficultAt(deck, units, directions),
                ),
        onClose: () => _selectRoute(_DesktopRoute.home),
      ),
      _DesktopRoute.lexicon => LexiconPage(
        deck: _document.deck,
        textOptions: TextMatchOptions(
          caseSensitive: _queryOptions.caseSensitive,
          accentSensitive: _queryOptions.accentSensitive,
        ),
        onPickSearchFolder: _pickLexiconSearchFolder,
        onReadSearchFolder: _fileService.loadDecksInFolder,
        initialSource: _lexiconSource,
        initialSearchFolder: _lexiconSearchFolder,
        initialMaskIds: _lexiconMaskIds,
        onSourceChanged: (LexiconSource source) {
          _lexiconSource = source;
          widget.prefs.setLexiconSearchesFolder(
            source == LexiconSource.folder,
          );
        },
        onSearchFolderChanged: (String folder) {
          _lexiconSearchFolder = folder;
          widget.prefs.setLexiconSearchFolder(folder);
        },
        onMaskIdsChanged: (Set<String> maskIds) {
          _lexiconMaskIds = maskIds;
          widget.prefs.setLexiconMaskIds(maskIds);
        },
        initialCategories: _lexiconCategories,
        onCategoriesChanged: (LexiconCategorySelection categories) {
          _lexiconCategories = categories;
          widget.prefs.setLexiconCategories(categories);
        },
        onLoadFoundDeck: _loadFoundLexiconDeck,
        onClose: () => _selectRoute(_DesktopRoute.home),
      ),
      _DesktopRoute.about => AboutPage(
        onClose: () => _selectRoute(_DesktopRoute.home),
      ),
    };
  }

  /// The learn page, which holds the learning session. [hidden] while another
  /// screen is in front of it (see [_framedContentForRoute]).
  Widget _learnPage({required bool hidden}) {
    return LearnSessionPage(
      deck: _document.deck,
      statistics: _document.statistics,
      statisticsSeconds: _document.statisticsSeconds,
      totalSeconds: _document.allTime.learningSeconds,
      speechEngine: widget.speechEngine,
      speechSettings: _settings.speech,
      animateGames: _animateGames,
      compactGameStrip: _compactGameStrip,
      gamePictureSize: _gamePictureSize,
      levelStatistics: _document.levelStatistics,
      levelNames: widget.locale.languageCode == 'de'
          ? _settings.levelNamesDe
          : _settings.levelNamesEn,
      entryLevelCap: _settings.entryLevelCap,
      resetToSetupSignal: _learnResetSignal,
      startSessionOnOpen: _learnStartRequested,
      onSessionActiveChanged: _setLearnSessionActive,
      options: _queryOptions,
      parameters: _learnParameters,
      onParametersChanged: (SessionParameters value) {
        setState(() => _learnParameters = value);
        unawaited(_saveSettings());
      },
      onEntryLevelCapChanged: (int value) {
        setState(() => _settings = _settings.copyWith(entryLevelCap: value));
        unawaited(_saveSettings());
      },
      onLevelStatisticsChanged: (List<LevelUnitStats> value) {
        setState(
          () => _document = _document.copyWith(levelStatistics: value),
        );
      },
      onStartUnitChanged: (int value) {
        setState(() {
          _range = fitUnitRange(
            _range.copyWith(startUnit: value),
            _document.deck.units.length,
          );
          _learnParameters = _learnParameters.copyWith(
            startIndex: _range.startUnit,
          );
        });
        // Remembered for this deck, so the next run opens it here.
        unawaited(_saveSettings());
      },
      onEndUnitChanged: (int value) {
        setState(() {
          _range = fitUnitRange(
            _range.copyWith(endUnit: value),
            _document.deck.units.length,
          );
          _learnParameters = _learnParameters.copyWith(
            endIndex: _range.endUnit,
          );
        });
        unawaited(_saveSettings());
      },
      onUseAllUnits: () {
        setState(_resetRangeForDeck);
        unawaited(_saveSettings());
      },
      onStatisticsChanged: (List<UnitStats> value) {
        setState(() => _document = _document.copyWith(statistics: value));
      },
      onSessionStarted: _prepareSessionStart,
      onPersistStatistics: _persistSessionStatistics,
      onAttemptRecorded: _recordAttempt,
      onToggleDifficult: _toggleDifficult,
      onOpenEditor: () => _selectRoute(_DesktopRoute.editor),
      onExit: () => _selectRoute(_DesktopRoute.home),
      hidden: hidden,
    );
  }

  void _updateDeckFromEditor(
    LearningDeck deck, {
    int? insertedAt,
    int? deletedAt,
  }) {
    final int previousCount = _document.deck.units.length;
    final int newCount = deck.units.length;
    // Keep per-unit statistics attached to their units across edits: an insert
    // or delete shifts later indices; an append (or any other count change with
    // no position) keeps existing indices and pads/truncates; a field edit
    // leaves them untouched.
    // The lifetime record is shifted the same way and for the same reason:
    // its counters have to stay attached to the unit that earned them.
    final List<UnitStats> statistics;
    final List<LevelUnitStats> levelStatistics;
    final AllTimeRecord allTime;
    if (insertedAt != null) {
      statistics = statsAfterInsert(_document.statistics, insertedAt, newCount);
      levelStatistics = levelStatsAfterInsert(
        _document.levelStatistics,
        insertedAt,
      );
      allTime = _document.allTime.afterInsert(insertedAt, newCount);
    } else if (deletedAt != null) {
      statistics = statsAfterDelete(_document.statistics, deletedAt, newCount);
      // The deleted unit's ladder entry is dropped, not reported: the delete
      // already asked for confirmation, and losing that unit's history is the
      // point of the action (see levelStatsAfterDelete).
      levelStatistics = levelStatsAfterDelete(
        _document.levelStatistics,
        deletedAt,
      );
      allTime = _document.allTime.afterDelete(deletedAt, newCount);
    } else if (newCount != previousCount) {
      statistics = resizeUnitStats(_document.statistics, newCount);
      levelStatistics = resizeLevelStats(_document.levelStatistics, newCount);
      allTime = _document.allTime.resized(newCount);
    } else {
      statistics = _document.statistics;
      levelStatistics = _document.levelStatistics;
      // A field edit leaves the lifetime counters alone: a typo fix must not
      // cost a term its history, which is also what realignment does on load.
      allTime = _document.allTime;
    }
    final UnitRangeSelection rangeBefore = _range;
    setState(() {
      _document = _document.copyWith(
        deck: deck,
        unitsEdited: true,
        statistics: statistics,
        levelStatistics: levelStatistics,
        allTime: allTime,
      );
      _range = autoExpandEndUnit(
        _range,
        previousCount: previousCount,
        newCount: newCount,
      );
      _learnParameters = _learnParameters.copyWith(
        startIndex: _range.startUnit,
        endIndex: _range.endUnit,
      );
    });
    _saveIfRangeChanged(rangeBefore);
  }

  /// Toggles the difficulty of the unit at the one-based [unitIndex] in
  /// [direction] in the unit editor, in memory only, by the core's plain
  /// toggle rule — the session's three-state cycle does not apply here.
  ///
  /// Unlike [_toggleDifficult], this never writes: the editor's own rule is
  /// that nothing reaches disk until the next save (F10/Done keeps the
  /// change in memory; Esc/Cancel can still discard it). It also leaves
  /// [DesktopDocument.unitsEdited] as it found it, so a save whose only
  /// change is this flag does not date the deck, while one that also has a
  /// pending field edit still does.
  void _toggleDifficultInEditor(int unitIndex, QueryDirection direction) {
    setState(() {
      _document = _document.copyWith(
        deck: toggleDifficultAt(_document.deck, unitIndex, direction),
      );
    });
  }

  // Flag writes from a session are serialized through this chain, so two F12
  // presses in quick succession land on disk in the order they were made.
  Future<void> _difficultWriteChain = Future<void>.value();

  /// Changes the difficulty of the question on screen — its unit in the
  /// direction being asked, [item] — and writes the deck at once: the manual
  /// flag is the only record of the learner's verdict, so it must not wait
  /// for a save (ADR-0005).
  ///
  /// The write goes through [DesktopFileService.writeDeck] like every other
  /// write of the open deck, so a flag alone leaves the last-edited date as it
  /// is, while unit edits still pending from this session land with it and are
  /// dated. A write that fails says so without interrupting the session; the
  /// flag stays in memory only, and goes out with the next write of the deck.
  /// A deck that has never been saved has no file yet: its flags ride along
  /// with the first save.
  ///
  /// The rule is the core's session cycle: a direction that carried an
  /// automatic flag goes none, manual, then back as it was. [cycleStart] is
  /// what the cycle's first press removed, and the flags to remember for the
  /// next press are returned.
  DifficultFlags _toggleDifficult(SessionItem item, DifficultFlags cycleStart) {
    final ({LearningDeck deck, DifficultFlags cycleStart}) result =
        sessionToggleDifficultAt(
          _document.deck,
          item.unitIndex,
          item.direction,
          cycleStart,
        );
    setState(() => _document = _document.copyWith(deck: result.deck));
    unawaited(_writeDifficultFlags());
    return result.cycleStart;
  }

  /// Marks or unmarks the units selected in the statistics unit list — [change]
  /// is the core's [markDifficultAt] or [unmarkDifficultAt] — and writes the
  /// deck at once, exactly as F12 in a session does.
  Future<void> _changeSelectedFlags(
    List<int> unitIndices,
    LearningDeck Function(LearningDeck deck, Set<int> unitIndices) change,
  ) {
    if (unitIndices.isEmpty) {
      _showStatus(LearnAnywhereMessage.statisticsNoSelection);
      return Future<void>.value();
    }
    setState(() {
      _document = _document.copyWith(
        deck: change(_document.deck, unitIndices.toSet()),
      );
    });
    return _writeDifficultFlags();
  }

  /// Adds the automatic flags the core rule finds in the open deck's lifetime
  /// record, and writes the deck only if a flag was added.
  ///
  /// Runs whenever a learning session ends — pool mastered, learner stops,
  /// window closed — and completes once the write has run. Detection only
  /// adds, and never removes a flag; a unit unflagged during the session that
  /// still meets the rule gets its automatic flag back here. A failed write
  /// reports and keeps the flags in memory; the statistics are not involved.
  ///
  /// The rule judges by the thresholds in the settings, and with detection
  /// switched off nothing runs at all.
  Future<void> _flagDetectedUnits() {
    if (!_settings.detectDifficultUnits) {
      return _difficultWriteChain;
    }
    final DifficultFlagChange change = addDetectedDifficult(
      _document.deck,
      _document.allTime.statistics,
      thresholds: _settings.detectionThresholds,
    );
    if (!change.changed) {
      return _difficultWriteChain;
    }
    setState(() => _document = _document.copyWith(deck: change.deck));
    return _writeDifficultFlags(
      failure: LearnAnywhereMessage.learnDetectedWriteFailed,
      // Pinned now: the session may have ended because another deck is about
      // to replace this one, and these flags belong to this deck's file.
      document: _document,
    );
  }

  /// Ends a learning session, running or suspended, from outside its page:
  /// before the open deck is replaced, so its end is judged on the deck that
  /// was practised, not the one arriving, and before the current statistics
  /// are cleared or loaded. The page holding it is discarded with it.
  void _endLearnSession() {
    setState(() => _learnPageGeneration += 1);
    _setLearnSessionActive(false);
  }

  /// Statistics ▸ Recompute automatic flags: after a warning, rebuilds every
  /// automatic flag of the open deck from its lifetime record — stale ones go,
  /// due ones come — and reports how many were added and removed.
  ///
  /// A lifetime file that was there but could not be read leaves the record
  /// empty for that reason alone, and judging by it would strip every
  /// automatic flag; the command refuses instead.
  ///
  /// The rule judges by the thresholds in the settings. The menu offers the
  /// command only while detection is switched on; saving changed thresholds
  /// offers it too (see [_promptDetectionSettings]).
  Future<void> _recomputeAutomaticFlags() => _runFlagCommand(
    title: LearnAnywhereMessage.confirmRecomputeAutomaticFlagsTitle,
    warning: LearnAnywhereMessage.confirmRecomputeAutomaticFlags,
    change: (LearningDeck deck) => recomputeDetectedDifficult(
      deck,
      _document.allTime.statistics,
      thresholds: _settings.detectionThresholds,
    ),
    done: LearnAnywhereMessage.statisticsRecomputeDone,
    refusal: _document.allTime.origin == AllTimeOrigin.unreadable
        ? LearnAnywhereMessage.statisticsRecomputeUnreadable
        : null,
  );

  /// Statistics ▸ Remove all manual flags: after a warning, clears every
  /// manual flag of the open deck and reports how many.
  Future<void> _removeManualFlags() => _runFlagCommand(
    title: LearnAnywhereMessage.confirmRemoveManualFlagsTitle,
    warning: LearnAnywhereMessage.confirmRemoveManualFlags,
    change: clearManualDifficult,
    done: LearnAnywhereMessage.statisticsRemoveManualDone,
  );

  /// Runs a deck-wide flag command on the open deck: shows [warning] under
  /// [title], and only if the learner goes on applies [change], writes the
  /// deck when a flag changed, and reports the counts with [done].
  ///
  /// The write is the flag write every other marking path uses, so it keeps
  /// the last-edited date. A failed write says so in place of the counts.
  ///
  /// [refusal], when given, is shown instead and nothing runs. So is a
  /// refusal while the unit editor is open: the write would carry its pending
  /// edits to disk, past the editor's own Cancel.
  Future<void> _runFlagCommand({
    required LearnAnywhereMessage title,
    required LearnAnywhereMessage warning,
    required DifficultFlagChange Function(LearningDeck deck) change,
    required LearnAnywhereMessage done,
    LearnAnywhereMessage? refusal,
  }) async {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    final String deckName = _openDeckName(messages);
    final LearnAnywhereMessage? refused = _route == _DesktopRoute.editor
        ? LearnAnywhereMessage.statisticsFlagCommandInEditor
        : refusal;
    if (refused != null) {
      _showFlagStatus(messages.message(refused).replaceAll('{deck}', deckName));
    } else if (await _confirmFlagCommand(messages, title, warning, deckName) &&
        mounted) {
      final DifficultFlagChange result = change(_document.deck);
      var written = true;
      if (result.changed) {
        setState(() => _document = _document.copyWith(deck: result.deck));
        written = await _writeDifficultFlags();
      }
      if (written) {
        // {deck} last: a file name holding a placeholder stays as it is.
        _showFlagStatus(
          messages
              .message(done)
              .replaceAll('{added}', result.added.toString())
              .replaceAll('{removed}', result.removed.toString())
              .replaceAll('{deck}', deckName),
        );
      }
    }
    // Launched from the MenuBar, outside the content FocusScope.
    if (mounted) {
      _restoreContentFocus();
    }
  }

  /// Shows a flag command's outcome [status], already filled in, as the
  /// latest status and in a SnackBar.
  void _showFlagStatus(String status) {
    if (!mounted) {
      return;
    }
    setState(() => _lastFileStatus = status);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(status)));
  }

  /// The warning before a deck-wide flag command: [title], and [warning]
  /// naming [deckName], with any `{saveSelected}` shown as that command's
  /// label in bold. Cancel holds the focus, so Enter changes nothing.
  Future<bool> _confirmFlagCommand(
    LearnAnywhereLocalizations messages,
    LearnAnywhereMessage title,
    LearnAnywhereMessage warning,
    String deckName,
  ) async {
    // Split first, then fill {deck} into the pieces, so a file name holding
    // the placeholder is not split itself.
    final List<String> parts = messages
        .message(warning)
        .split('{saveSelected}')
        .map((String part) => part.replaceAll('{deck}', deckName))
        .toList(growable: false);
    final String saveSelected = messages.message(
      LearnAnywhereMessage.statisticsSaveSelected,
    );
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(messages.message(title)),
          content: Text.rich(
            TextSpan(
              children: <InlineSpan>[
                for (var i = 0; i < parts.length; i += 1) ...<InlineSpan>[
                  if (i > 0)
                    TextSpan(
                      text: saveSelected,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  TextSpan(text: parts[i]),
                ],
              ],
            ),
          ),
          actions: <Widget>[
            FilledButton(
              autofocus: true,
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(messages.message(LearnAnywhereMessage.actionCancel)),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(
                messages.message(LearnAnywhereMessage.actionContinue),
              ),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  /// The open deck's file name, or the "Unsaved" stand-in used wherever the
  /// program has to name a deck that has never been written.
  String _openDeckName(LearnAnywhereLocalizations messages) {
    final String? deckPath = _document.deckPath;
    return deckPath == null
        ? messages.message(LearnAnywhereMessage.fileStatusUnsaved)
        : _filePicker.fileNameOf(deckPath);
  }

  /// Queues a write of the open deck on [_difficultWriteChain], after a flag
  /// change already made in memory, and completes once it has run — with
  /// false only when the write failed. A deck never saved has no file to
  /// write yet; its flags ride along with its first save.
  ///
  /// See [_toggleDifficult] for what the write carries and how a failure is
  /// reported; [failure] is the message that says so. [document], when given,
  /// is written instead of whatever is open when the write runs.
  Future<bool> _writeDifficultFlags({
    LearnAnywhereMessage failure =
        LearnAnywhereMessage.learnDifficultWriteFailed,
    DesktopDocument? document,
  }) {
    final Future<bool> write = _difficultWriteChain.then((_) async {
      // Read when the write runs, not when it was queued: a later toggle
      // already in memory goes out now rather than being overwritten by an
      // older state.
      final DesktopDocument before = document ?? _document;
      final String? deckPath = before.deckPath;
      if (deckPath == null) {
        return true;
      }
      try {
        final DesktopDocument written = await _fileService.writeDeck(
          before,
          deckPath,
        );
        // Adopt what was written only while the deck is still the one that
        // was written; statistics moving on meanwhile do not matter here.
        if (mounted && identical(_document.deck, before.deck)) {
          setState(() {
            _document = _document.copyWith(
              deck: written.deck,
              unitsEdited: false,
            );
          });
        }
        return true;
      } on Object catch (error) {
        if (!mounted) {
          return false;
        }
        final String detail = error is FileSystemException
            ? error.osError?.message ?? error.message
            : '$error';
        final String text = LearnAnywhereLocalizations.of(context)
            .message(failure)
            .replaceAll('{file}', _filePicker.fileNameOf(deckPath))
            .replaceAll('{detail}', detail);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(text)),
        );
        return false;
      }
    });
    _difficultWriteChain = write;
    return write;
  }

  Future<void> _runFileCommand(LearnAnywhereMessage command) async {
    switch (command) {
      case LearnAnywhereMessage.fileNewDeck:
        await _newDeck();
      case LearnAnywhereMessage.fileOpenDeck:
        await _openDeck();
      case LearnAnywhereMessage.fileAddMergeDeck:
        await _mergeDeck();
      case LearnAnywhereMessage.fileUpdateFromNewVersion:
        await _updateDeckFromNewVersion();
      case LearnAnywhereMessage.fileSave:
        await _saveDeck(saveAs: false);
      case LearnAnywhereMessage.fileSaveAs:
        await _saveDeck(saveAs: true);
      case LearnAnywhereMessage.fileLoadMask:
        await _loadMask();
      case LearnAnywhereMessage.fileSaveMask:
        await _saveMask();
      case LearnAnywhereMessage.fileSaveMaskAs:
        await _saveMask(saveAs: true);
      case LearnAnywhereMessage.statisticsLoad:
        await _loadStatistics();
      case LearnAnywhereMessage.statisticsSave:
        await _saveStatistics();
      case LearnAnywhereMessage.fileSaveStatsAs:
        await _saveStatistics(saveAs: true);
      case LearnAnywhereMessage.statisticsClearCurrent:
        await _clearStatistics();
      case LearnAnywhereMessage.fileExit:
        await _confirmAndExit();
      default:
        _selectRoute(_DesktopRoute.fileOperations);
    }
    // Every File-menu command runs through a modal (a confirm dialog and/or the
    // native file picker) and is launched from the MenuBar, which lives outside
    // the content FocusScope. Re-assert content focus once the command settles
    // so the destination page's F-key/Esc shortcuts are live again — the same
    // defensive guard applied to the language/theme switch.
    if (mounted) {
      _restoreContentFocus();
    }
  }

  /// New deck: replaces the silent mask carry-over (which let two unrelated
  /// decks accidentally share a `maskId`) with an explicit choice between
  /// reusing an existing mask file or minting a brand-new mask identity.
  Future<void> _newDeck() async {
    final bool confirmed = await _confirm(LearnAnywhereMessage.confirmNewDeck);
    if (!confirmed) {
      return;
    }
    if (!await _confirmAndAutoSaveStats()) {
      return;
    }
    final _NewMaskChoice? choice = await _showNewMaskChoiceDialog();
    if (choice == null || choice == _NewMaskChoice.cancel) {
      return;
    }
    if (choice == _NewMaskChoice.loadExisting) {
      final String? path = await _pickOpenPath(
        extension: 'inf',
        typeLabel: LearnAnywhereMessage.filePickerMaskType,
      );
      if (path == null) {
        return;
      }
      await _guardedFileOperation(() async {
        final LearningMask loadedMask = await _fileService.readMask(path);
        _endLearnSession();
        _document = await _fileService.newDeck(_document, mask: loadedMask);
        _lastMaskPath = path;
        _resetRangeForDeck();
        _selectRoute(_DesktopRoute.fileOperations);
        _setFileStatus(LearnAnywhereMessage.fileNewDeckDone);
        _setLastDir('inf', path);
        unawaited(_saveSettings());
      });
      return;
    }
    // Create new mask: mint a fresh identity and go straight into the Mask
    // Editor so the user can shape it before saving.
    await _guardedFileOperation(() async {
      final LearningMask freshMask = _defaultMask(widget.locale.languageCode);
      _endLearnSession();
      _document = await _fileService.newDeck(_document, mask: freshMask);
      _resetRangeForDeck();
      setState(() {
        _maskEditorMask = freshMask;
        _maskEditorSnapshot = freshMask;
        // Explicitly null (never _lastMaskPath, which is an unrelated file
        // from a previous session — see B8): a brand-new mask must prompt
        // for a save target on close.
        _maskEditorPath = null;
        _maskEditorDirty = false;
        _editorInitialIndex = null;
        _route = _DesktopRoute.maskEditor;
      });
      unawaited(_saveSettings());
    });
  }

  /// Offers a choice between loading an existing mask or minting a new one
  /// for a brand-new deck; returns `null` when the dialog is dismissed.
  Future<_NewMaskChoice?> _showNewMaskChoiceDialog() async {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    return showDialog<_NewMaskChoice>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            messages.message(LearnAnywhereMessage.fileNewMaskChoiceTitle),
          ),
          content: Text(
            messages.message(LearnAnywhereMessage.fileNewMaskChoiceBody),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () =>
                  Navigator.of(context).pop(_NewMaskChoice.cancel),
              child: Text(messages.message(LearnAnywhereMessage.actionCancel)),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.of(context).pop(_NewMaskChoice.loadExisting),
              child: Text(
                messages.message(LearnAnywhereMessage.actionLoadExistingMask),
              ),
            ),
            FilledButton(
              autofocus: true,
              onPressed: () =>
                  Navigator.of(context).pop(_NewMaskChoice.createNew),
              child: Text(
                messages.message(LearnAnywhereMessage.actionCreateNewMask),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openDeck() async {
    final String? path = await _pickOpenPath(
      extension: 'vok',
      typeLabel: LearnAnywhereMessage.filePickerDeckType,
    );
    if (path == null) {
      return;
    }
    await _openDeckPath(path);
  }

  /// Opens the deck at [path] directly (no file dialog).
  ///
  /// Shared by File > Open and the clickable recent-deck links on the
  /// workspace (N1). Persists [path] at the head of the recent-deck list.
  Future<void> _openDeckPath(String path) async {
    if (!await _confirmAndAutoSaveStats()) {
      return;
    }
    await _guardedFileOperation(() async {
      _endLearnSession();
      final LearnAnywhereMessage? maskStatus = await _readDeckIntoMemory(path);
      // A lifetime file that is there but unreadable outranks the mask note:
      // it is the one that says this whole session will not reach the record,
      // and the record refuses to be written over a file it never read.
      _setFileStatus(
        _document.allTime.isUnreadableAt(path)
            ? LearnAnywhereMessage.fileAllTimeUnreadable
            : maskStatus ?? LearnAnywhereMessage.fileOpenDeckDone,
      );
      _setLastDir('vok', path);
      // The recent-deck list is maintained by _saveSettings, which promotes
      // the open deck to its head (single source of truth).
      unawaited(_saveSettings());
    });
    await _maybeAutoLoadStatistics(path);
  }

  /// Makes the deck at [path] the open deck, with its lifetime record and
  /// its linked mask reconciled, and returns the mask note, if any (see
  /// [_reconcileLinkedMask]). Nothing is asked or saved first.
  Future<LearnAnywhereMessage?> _readDeckIntoMemory(String path) async {
    _document = await _fileService.openDeck(_document, path);
    final LearnAnywhereMessage? maskStatus = await _reconcileLinkedMask();
    _restoreRangeForDeck();
    _selectRoute(_DesktopRoute.fileOperations);
    return maskStatus;
  }

  /// File ▸ Update deck from new version: takes another copy of the open
  /// deck — typos fixed, units added — keeping the learner's own flags on the
  /// matching units ([takeNewVersion]), and reports how many flags came across
  /// and how many were lost with their unit.
  ///
  /// The new version is written over the open deck's own file, then read back
  /// as opening it would, so its lifetime record and session statistics
  /// realign onto the new units exactly as after an edit made elsewhere. It
  /// runs no detection and offers no recompute: the next session end does.
  Future<void> _updateDeckFromNewVersion() async {
    if (_document.deckPath == null) {
      _setFileStatus(LearnAnywhereMessage.errorNewVersionUnsaved);
      return;
    }
    final String? incomingPath = await _pickOpenPath(
      extension: 'vok',
      typeLabel: LearnAnywhereMessage.filePickerDeckType,
    );
    if (incomingPath == null) {
      return;
    }
    if (!await _confirmAndAutoSaveStats()) {
      return;
    }
    String? updatedPath;
    await _guardedFileOperation(() async {
      // Ending a session queues detection's write of THIS deck; it must land
      // before the new version does, not on top of it — and the flags it adds
      // are the learner's to carry over.
      _endLearnSession();
      await _difficultWriteChain;
      final String deckPath = _document.deckPath!;
      final ({int carried, int dropped}) taken;
      try {
        taken = await _fileService.updateDeckFromNewVersion(
          _document,
          incomingPath,
        );
      } on NewVersionLossException catch (refusal) {
        final LearnAnywhereLocalizations messages =
            LearnAnywhereLocalizations.of(context);
        _setFileStatus(
          LearnAnywhereMessage.errorNewVersionWouldLoseData,
          placeholders: <String, String>{
            'detail': <String>[
              for (final MaskBreakingReason reason in refusal.reasons)
                '• ${describeBreakingReason(messages, reason)}',
            ].join('\n'),
          },
        );
        return;
      }
      await _readDeckIntoMemory(deckPath);
      updatedPath = deckPath;
      if (_document.allTime.isUnreadableAt(deckPath)) {
        _setFileStatus(LearnAnywhereMessage.fileAllTimeUnreadable);
      } else {
        _setFileStatus(
          LearnAnywhereMessage.fileUpdateFromNewVersionDone,
          placeholders: <String, String>{
            'deck': _filePicker.fileNameOf(deckPath),
            'carried': '${taken.carried}',
            'dropped': '${taken.dropped}',
          },
        );
      }
      _setLastDir('vok', incomingPath);
    });
    if (updatedPath case final String reopened) {
      await _maybeAutoLoadStatistics(reopened);
    }
  }

  /// Reconciles the just-opened deck's embedded mask cache against its
  /// linked `.inf` file, so an edit made in the Mask Editor since the deck
  /// was last written on disk is picked up on open (rather than the deck
  /// silently keeping a stale schema — see the Batch 12 write-through fix in
  /// [_closeMaskEditor], which this complements for decks that were open
  /// elsewhere, or closed without saving, when the mask changed).
  ///
  /// A different but non-breaking `.inf` is applied to the in-memory deck
  /// silently. A breaking difference is left alone — the deck keeps its own
  /// embedded mask rather than risk dropping data — and reported via the
  /// returned status message. Returns `null` when there is nothing to
  /// reconcile: no linked `.inf`, an unreadable one, or one identical to the
  /// deck's own embedded mask.
  Future<LearnAnywhereMessage?> _reconcileLinkedMask() async {
    final String? deckPath = _document.deckPath;
    if (deckPath == null) {
      return null;
    }
    String? linkedPath;
    try {
      linkedPath = await _fileService.findLinkedMaskPath(
        deckPath,
        _document.mask.maskId,
      );
    } on Object {
      return null;
    }
    if (linkedPath == null) {
      return null;
    }
    final LearningMask linkedMask;
    try {
      linkedMask = await _fileService.readMask(linkedPath);
    } on Object {
      return null;
    }
    if (encodeMaskJson(linkedMask) == encodeMaskJson(_document.mask)) {
      return null;
    }
    final MaskCompatibilityResult compat = checkMaskCompatibility(
      oldMask: _document.mask,
      newMask: linkedMask,
      units: _document.deck.units,
    );
    if (!compat.isCompatible) {
      return LearnAnywhereMessage.fileStatusLinkedMaskConflict;
    }
    setState(() {
      _document = _document.copyWith(
        deck: applyMaskToDeck(_document.deck, linkedMask),
      );
    });
    return LearnAnywhereMessage.fileStatusLinkedMaskAdopted;
  }

  /// After opening a deck, offers to auto-load its most recent timestamped
  /// session `.sta` (§3.7). On acceptance the loaded file becomes and stays the
  /// auto-save target; declining leaves auto-saving to start a fresh session
  /// file on the next session. A no-op when auto-loading is off or no matching
  /// file exists.
  Future<void> _maybeAutoLoadStatistics(String deckPath) async {
    if (!_document.autoLoadStatistics || _document.deckPath != deckPath) {
      return;
    }
    final List<TimestampedStatistics> found;
    try {
      found = await _fileService.findTimestampedStatistics(deckPath);
    } on Object {
      return;
    }
    if (found.isEmpty || !mounted) {
      return;
    }
    final TimestampedStatistics latest = found.first;
    final StatisticsFile file;
    try {
      file = decodeStatisticsJson(await File(latest.path).readAsString());
    } on Object {
      return;
    }
    final StatisticsCoverage coverage = _fileService.statisticsCoverage(
      file,
      _document.deck.units.length,
    );
    if (!mounted) {
      return;
    }
    final bool load = await _confirmLoadAvailableStats(
      latest.timestamp,
      coverage,
    );
    if (!load || !mounted) {
      return;
    }
    await _guardedFileOperation(() async {
      final StatisticsLoadResult result = await _fileService.loadStatistics(
        _document,
        latest.path,
      );
      _document = result.document.copyWith(autoSaveTargetPath: latest.path);
      _setLastDir('sta', latest.path);
      _reportStatisticsLoad(result);
    });
  }

  /// Reports the outcome of loading a `.sta`.
  ///
  /// Realignment normally carries every unit's history across silently, so the
  /// plain "loaded" status is all the student sees. Only when the deck was
  /// edited elsewhere and some history could not be carried over does the
  /// status say so, naming the number of units affected.
  void _reportStatisticsLoad(StatisticsLoadResult result) {
    if (result.resetUnits > 0) {
      _showStatus(
        LearnAnywhereMessage.statisticsUnitsReset,
        count: result.resetUnits,
      );
      return;
    }
    _showStatus(LearnAnywhereMessage.statisticsLoaded);
  }

  /// Yes/No prompt offering to load a discovered session `.sta` (§3.7).
  Future<bool> _confirmLoadAvailableStats(
    DateTime when,
    StatisticsCoverage coverage,
  ) async {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    return _confirmYesNo(
      messages: messages,
      body: messages
          .message(LearnAnywhereMessage.confirmLoadAvailableStats)
          .replaceAll('{datetime}', _formatTimestamp(when))
          .replaceAll('{queried}', coverage.queriedUnits.toString())
          .replaceAll('{total}', coverage.totalUnits.toString()),
    );
  }

  /// Shows a Yes/No confirmation with [body] and returns the choice (No when
  /// dismissed). Yes is the default action.
  Future<bool> _confirmYesNo({
    required LearnAnywhereLocalizations messages,
    required String body,
  }) async {
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(messages.message(LearnAnywhereMessage.confirmTitle)),
          content: Text(body),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(messages.message(LearnAnywhereMessage.actionNo)),
            ),
            FilledButton(
              autofocus: true,
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(messages.message(LearnAnywhereMessage.actionYes)),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  /// Formats [when] as a human-readable `YYYY-MM-DD HH:MM:SS` for prompts.
  String _formatTimestamp(DateTime when) {
    String pad(int value) => value.toString().padLeft(2, '0');
    return '${when.year}-${pad(when.month)}-${pad(when.day)} '
        '${pad(when.hour)}:${pad(when.minute)}:${pad(when.second)}';
  }

  Future<void> _mergeDeck() async {
    final String? path = await _pickOpenPath(
      extension: 'vok',
      typeLabel: LearnAnywhereMessage.filePickerDeckType,
    );
    if (path == null) {
      return;
    }
    if (!await _confirmAndAutoSaveStats()) {
      return;
    }
    final int previousCount = _document.deck.units.length;
    final UnitRangeSelection rangeBefore = _range;
    await _guardedFileOperation(() async {
      _document = await _fileService.mergeDeck(_document, path);
      final int newCount = _document.deck.units.length;
      _range = autoExpandEndUnit(
        _range,
        previousCount: previousCount,
        newCount: newCount,
      );
      _learnParameters = _learnParameters.copyWith(
        startIndex: _range.startUnit,
        endIndex: _range.endUnit,
      );
      _selectRoute(_DesktopRoute.fileOperations);
      _setFileStatus(LearnAnywhereMessage.fileMergeDeckDone);
      _setLastDir('vok', path);
      _saveIfRangeChanged(rangeBefore);
    });
  }

  Future<void> _saveDeck({required bool saveAs}) async {
    String? path = saveAs ? null : _document.deckPath;
    if (path == null) {
      path = await _pickSavePath(
        extension: 'vok',
        typeLabel: LearnAnywhereMessage.filePickerDeckType,
        suggestedName: _suggestedName(_document.deckPath, 'learn_anywhere.vok'),
      );
      if (path == null) {
        return;
      }
      path = _ensureExtension(path, 'vok');
    }
    final String resolvedPath = path;
    await _guardedFileOperation(() async {
      // Saving the deck writes the lifetime record straight to disk, so drain
      // the queue first: a per-answer write still pending would otherwise land
      // afterwards and put an older snapshot in the file (the same race the
      // statistics clear drains for).
      await _statsSaveChain;
      final DeckSaveResult result = await _fileService.saveDeck(
        _document,
        path: resolvedPath,
      );
      _document = result.document;
      _selectRoute(_DesktopRoute.fileOperations);
      // A refused lifetime write has two quite different causes and must not be
      // reported with one sentence: a save-as onto a deck that has a record of
      // its own leaves that record where it is (this deck's history is not that
      // deck's), while a plain save of a deck whose OWN record could not be read
      // at open is refused for the opposite reason. Which one it is turns on
      // whether the unreadable file is the one beside THIS target — the
      // record's origin alone cannot tell them apart, since a deck whose own
      // file was unreadable can still be saved as another deck. Naming the
      // wrong one would tell the learner their file belongs to a deck it does
      // not.
      _setFileStatus(
        switch (result.allTime) {
          AllTimeWriteOutcome.refused
              when result.document.allTime.isUnreadableAt(resolvedPath) =>
            LearnAnywhereMessage.fileAllTimeUnreadable,
          AllTimeWriteOutcome.refused =>
            LearnAnywhereMessage.fileSaveDeckAllTimeKept,
          _ => LearnAnywhereMessage.fileSaveDeckDone,
        },
      );
      _setLastDir('vok', resolvedPath);
      unawaited(_saveSettings());
    });
  }

  Future<void> _loadMask() async {
    final bool confirmed = await _confirm(LearnAnywhereMessage.confirmLoadMask);
    if (!confirmed) {
      return;
    }
    final String? path = await _pickOpenPath(
      extension: 'inf',
      typeLabel: LearnAnywhereMessage.filePickerMaskType,
    );
    if (path == null) {
      return;
    }
    if (!await _confirmAndAutoSaveStats()) {
      return;
    }
    await _guardedFileOperation(() async {
      _document = await _fileService.loadMask(_document, path);
      _lastMaskPath = path;
      _resetRangeForDeck();
      _selectRoute(_DesktopRoute.fileOperations);
      _setFileStatus(LearnAnywhereMessage.fileLoadMaskDone);
      _setLastDir('inf', path);
      unawaited(_saveSettings());
    });
  }

  Future<void> _saveMask({bool saveAs = false}) async {
    String? path = saveAs ? null : (_lastMaskPath ?? _settings.lastMaskPath);
    if (path == null) {
      path = await _pickSavePath(
        extension: 'inf',
        typeLabel: LearnAnywhereMessage.filePickerMaskType,
        suggestedName: _suggestedName(
          _lastMaskPath ?? _settings.lastMaskPath,
          'learn_anywhere.inf',
        ),
      );
      if (path == null) {
        return;
      }
    }
    await _guardedFileOperation(() async {
      final String maskPath = _ensureExtension(path!, 'inf');
      await _fileService.saveMask(_document.mask, maskPath);
      _lastMaskPath = maskPath;
      _selectRoute(_DesktopRoute.fileOperations);
      _setFileStatus(LearnAnywhereMessage.fileSaveMaskDone);
      _setLastDir('inf', maskPath);
      unawaited(_saveSettings());
    });
  }

  Future<void> _loadStatistics() async {
    // Loaded statistics are another record, and a session must never go on
    // over numbers swapped from under it: with one running or suspended, the
    // load asks first and ends it.
    final bool endsSession = _learnSessionActive;
    if (endsSession &&
        !await _confirm(LearnAnywhereMessage.confirmLoadStatisticsEndsSession)) {
      return;
    }
    if (!mounted) {
      return;
    }
    final String? path = await _pickOpenPath(
      extension: 'sta',
      typeLabel: LearnAnywhereMessage.filePickerStatsType,
    );
    if (path == null) {
      return;
    }
    // A deck's lifetime record may be loaded deliberately — practising the
    // units missed most over the deck's whole life is the point of it — but
    // never by surprise. Which record the file holds is read BEFORE anything
    // is loaded, so declining the warning leaves the document exactly as it
    // was.
    if (!await _confirmLoadAllTimeStatistics(path)) {
      return;
    }
    // Ended only now that the load really goes ahead, so a cancelled picker
    // or a declined lifetime warning leaves the session alone.
    if (endsSession && _learnSessionActive) {
      _endLearnSession();
    }
    bool loaded = false;
    bool isAllTime = false;
    await _guardedFileOperation(() async {
      final StatisticsLoadResult result = await _fileService.loadStatistics(
        _document,
        path,
      );
      _document = result.document;
      isAllTime = result.scope == StatisticsScope.allTime;
      _setLastDir('sta', path);
      _reportStatisticsLoad(result);
      loaded = true;
    });
    // A manual load asks whether to adopt the file for auto-saving; declining
    // suspends auto-saving until another `.sta` is loaded or created (§3.7).
    if (!loaded || !mounted) {
      return;
    }
    // ...except for a deck's lifetime record, which is never offered: a stray
    // keypress must not start writing a session's counters over the record.
    // The load has already let go of the auto-save target, so answers from
    // here on go to a fresh timestamped file and the record stays a record.
    if (isAllTime) {
      return;
    }
    final bool adopt = await _confirmYesNo(
      messages: LearnAnywhereLocalizations.of(context),
      body: LearnAnywhereLocalizations.of(
        context,
      ).message(LearnAnywhereMessage.confirmAdoptAutoSaveTarget),
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _document = adopt
          ? _document.copyWith(autoSaveTargetPath: path)
          : _document.copyWith(clearAutoSaveTarget: true);
    });
  }

  /// Warns before the `.sta` at [path] is loaded, when it turns out to hold a
  /// deck's all-time record rather than an ordinary session.
  ///
  /// Returns whether loading should go ahead: true for any ordinary file, and
  /// for a lifetime file the learner accepted; false when they declined, or
  /// when the file could not even be read — the error is reported by
  /// [_guardedFileOperation] and there is nothing left to load.
  Future<bool> _confirmLoadAllTimeStatistics(String path) async {
    StatisticsScope scope = StatisticsScope.session;
    bool read = false;
    await _guardedFileOperation(() async {
      scope = await _fileService.readStatisticsScope(path);
      read = true;
    });
    if (!read || !mounted) {
      return false;
    }
    if (scope != StatisticsScope.allTime) {
      return true;
    }
    return _confirmYesNo(
      messages: LearnAnywhereLocalizations.of(context),
      body: LearnAnywhereLocalizations.of(
        context,
      ).message(LearnAnywhereMessage.confirmLoadAllTimeStatistics),
    );
  }

  Future<void> _saveStatistics({bool saveAs = false}) async {
    String? path = saveAs ? null : _document.statisticsPath;
    if (path == null) {
      final String? statsDefault = _statisticsDefaultPath();
      path = await _pickSavePath(
        extension: 'sta',
        typeLabel: LearnAnywhereMessage.filePickerStatsType,
        suggestedName: _suggestedName(statsDefault, 'learn_anywhere.sta'),
      );
      if (path == null) {
        return;
      }
    }
    await _guardedFileOperation(() async {
      final String staPath = _ensureExtension(path!, 'sta');
      _document = await _fileService.saveStatistics(_document, staPath);
      // "Save stats as" retargets auto-saving to the chosen file (§3.7).
      if (saveAs) {
        _document = _document.copyWith(autoSaveTargetPath: staPath);
      }
      _setLastDir('sta', staPath);
      _showStatus(LearnAnywhereMessage.statisticsSaved);
    });
  }

  Future<void> _clearStatistics() async {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    // Clearing the record a session runs on ends that session, running or
    // suspended, and the dialog says so in the same breath.
    final bool endsSession = _learnSessionActive;
    final String body = <String>[
      messages.message(LearnAnywhereMessage.confirmClearCurrentStatistics),
      if (endsSession)
        messages.message(
          LearnAnywhereMessage.confirmClearCurrentStatisticsEndsSession,
        ),
    ].join(' ');
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(messages.message(LearnAnywhereMessage.confirmTitle)),
          content: Text(body),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(messages.message(LearnAnywhereMessage.actionCancel)),
            ),
            FilledButton(
              autofocus: true,
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(messages.message(LearnAnywhereMessage.actionClear)),
            ),
          ],
        );
      },
    );
    if (result != true || !mounted) {
      return;
    }
    // The session ends first, so its end is judged before the numbers go.
    if (_learnSessionActive) {
      _endLearnSession();
    }
    // The clear writes the statistics out to their auto-save target first, so
    // a failed write reports and leaves the numbers alone rather than losing
    // both. It releases the target; the next session start mints a new one.
    await _guardedFileOperation(() async {
      _document = await _clearCurrentStatistics();
      _showStatus(LearnAnywhereMessage.statisticsCleared);
    });
  }

  /// Clears the deck's all-time record, in memory and in its file.
  ///
  /// The one destructive action in the program, and it is deliberately harder
  /// to reach and harder to trigger than the everyday clear: it is offered
  /// only under the all-time numbers, it looks dangerous, and its dialog
  /// focuses Cancel, so the Enter that confirms every other prompt dismisses
  /// this one.
  ///
  /// The lifetime file is **zeroed, not deleted**. A deck whose history was
  /// cleared still has a history — it starts today — and the record left
  /// behind is what the answers given from here on accumulate into. Deleting
  /// the file would leave the in-memory record speaking for a path that holds
  /// nothing, which the next write would recreate anyway.
  ///
  /// This is the single call site allowed to replace a lifetime file the
  /// record was never read from ([AllTimeRecord]'s write policy). It says so
  /// here, at the one place where the learner has just been told what is about
  /// to be erased. Nothing else is touched: the current statistics, the
  /// session files and the deck itself are exactly as they were.
  Future<void> _clearAllTimeStatistics() async {
    if (!await _confirmClearAllTime()) {
      return;
    }
    await _guardedFileOperation(() async {
      // Any per-answer write still queued would otherwise land after the
      // clear and put the counters back.
      await _statsSaveChain;
      DesktopDocument cleared = _document.copyWith(
        allTime: _document.allTime.cleared(),
      );
      final AllTimeWriteOutcome outcome = await _fileService
          .writeAllTimeStatistics(cleared, replaceUnreadFile: true);
      final String? deckPath = cleared.deckPath;
      if (outcome == AllTimeWriteOutcome.written && deckPath != null) {
        // The zeroed file is now this record's own, whatever it was before —
        // so the next answer may write to it rather than being refused.
        cleared = cleared.copyWith(allTime: cleared.allTime.adoptedAt(deckPath));
      }
      _document = cleared;
      _showStatus(LearnAnywhereMessage.statisticsAllTimeCleared);
    });
  }

  /// Asks whether the all-time record may really be erased.
  ///
  /// Four things separate this from [_confirm]: a warning symbol, the word
  /// *really* in the destructive colour inside the sentence, the name of the
  /// deck whose history is about to go, and Cancel holding the focus. The last
  /// is the one that matters most — a learner who answers prompts with Enter
  /// dismisses this one instead of destroying a year of history. Since the
  /// command moved behind the statistics screen's overflow menu, this dialog
  /// is the *only* thing standing in front of the erase, so it says which
  /// record it is about to erase rather than merely that it is erasing one.
  Future<bool> _confirmClearAllTime() async {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    final String deckName = _openDeckName(messages);
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        final ColorScheme colors = Theme.of(context).colorScheme;
        // Split on {really} first, then fill {deck} into the pieces: a deck
        // whose file name happened to contain the placeholder must not get
        // half of itself emphasised.
        final List<String> parts = messages
            .message(LearnAnywhereMessage.confirmClearAllTimeStatistics)
            .split('{really}')
            .map((String part) => part.replaceAll('{deck}', deckName))
            .toList(growable: false);
        return AlertDialog(
          icon: Icon(Icons.warning_amber_rounded, color: colors.error),
          title: Text(messages.message(LearnAnywhereMessage.confirmTitle)),
          content: Text.rich(
            TextSpan(
              children: <InlineSpan>[
                TextSpan(text: parts.first),
                if (parts.length > 1) ...<InlineSpan>[
                  TextSpan(
                    text: messages.message(
                      LearnAnywhereMessage.confirmReallyWord,
                    ),
                    style: TextStyle(
                      color: colors.error,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextSpan(text: parts.sublist(1).join()),
                ],
              ],
            ),
          ),
          actions: <Widget>[
            FilledButton(
              autofocus: true,
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(messages.message(LearnAnywhereMessage.actionCancel)),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: colors.error),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(messages.message(LearnAnywhereMessage.actionClear)),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  Future<void> _saveSelectedUnits(List<int> unitIndices) async {
    if (unitIndices.isEmpty) {
      _showStatus(LearnAnywhereMessage.statisticsNoSelection);
      return;
    }
    final String? path = await _pickSavePath(
      extension: 'vok',
      typeLabel: LearnAnywhereMessage.filePickerDeckType,
      suggestedName: 'selected_units.vok',
    );
    if (path == null) {
      return;
    }
    final Set<int> selected = unitIndices.toSet();
    final LearningDeck selectedDeck = LearningDeck(
      mask: _document.mask,
      units: <LearningUnit>[
        for (var index = 0; index < _document.deck.units.length; index += 1)
          if (selected.contains(index + 1)) _document.deck.units[index],
      ],
      // A new deck made of some of this one's units: its unit set was
      // decided just now.
      lastEdited: LocalTimestamp.of(DateTime.now()),
    );
    await _guardedFileOperation(() async {
      final String vokPath = _ensureExtension(path, 'vok');
      await _fileService.saveDeckSnapshot(selectedDeck, vokPath);
      _setLastDir('vok', vokPath);
      _showStatus(LearnAnywhereMessage.statisticsSelectedSaved);
    });
  }

  /// Asks for the lexicon's search folder; null when the learner cancels.
  ///
  /// The picker opens in the start folder when one is set — this screen must
  /// not contradict that setting — otherwise at the current search folder,
  /// falling back to the last folder a deck was opened from. The lexicon page
  /// reports the folder it accepts through its own callback.
  Future<String?> _pickLexiconSearchFolder() {
    return _filePicker.pickDirectory(
      initialDirectory:
          _usableStartFolder ??
          _lexiconSearchFolder ??
          _lastVokDir ??
          _filePicker.initialDirectory(null),
    );
  }

  void _loadFoundLexiconDeck(LearningDeck deck) {
    // This replaces the open deck exactly as File > Open would, so the
    // outgoing lifetime record is written out and then let go: it belongs to
    // the deck that earned it, and carrying it into a deck arriving with no
    // path of its own would file another deck's history under this one.
    _queueAllTimeSave(_document);
    setState(() {
      _document = _document.copyWith(
        deck: deck,
        // A deck assembled from search hits is a new set of units, so the
        // file it is first saved to is dated.
        unitsEdited: true,
        statistics: clearStatistics(deck),
        statisticsSeconds: 0,
        allTime: AllTimeRecord.unread,
        clearDeckPath: true,
        clearStatisticsPath: true,
        clearAutoSaveTarget: true,
      );
      _resetRangeForDeck();
    });
  }

  /// Shared shutdown sequence used by both File→Exit and the title-bar X.
  ///
  /// Confirms the exit, auto-saves statistics (with the overwrite prompt) and
  /// settings, then terminates via `exit(0)`. Cancelling any prompt aborts the
  /// shutdown and leaves the app running.
  ///
  /// `exit(0)` is used rather than `windowManager.destroy()` because destroy()
  /// can hang for ~30s on Windows and end in a crash dump (window_manager issue
  /// #478); exit(0) terminates cleanly. `setPreventClose(true)` in `main` routes
  /// the X through here (via [onWindowClose]).
  Future<void> _confirmAndExit() async {
    final bool confirmed = await _confirm(LearnAnywhereMessage.confirmExit);
    if (!confirmed) return;
    // Auto-save (with overwrite prompt) before leaving; Cancel aborts exit.
    if (!await _confirmAndAutoSaveStats()) {
      return;
    }
    // Closing the window ends a running session too. Waiting on the chain
    // also lets any flag write still queued from the session land first.
    if (_learnSessionActive) {
      await _flagDetectedUnits();
    } else {
      await _difficultWriteChain;
    }
    await _guardedFileOperation(() async {
      await _saveSettings();
      exit(0);
    });
  }

  Future<void> _guardedFileOperation(Future<void> Function() operation) async {
    try {
      await operation();
    } on FileOperationException catch (error) {
      // Known file-operation failures carry a catalog id, resolved here so the
      // message is shown in the active UI language.
      if (!mounted) {
        return;
      }
      final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
        context,
      );
      final String text = error.localized(messages.message);
      setState(() {
        _lastFileStatus = text;
        _route = _DesktopRoute.fileOperations;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(text)));
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
        context,
      );
      setState(() {
        _lastFileStatus =
            '${messages.message(LearnAnywhereMessage.fileOperationFailed)}: $error';
        _route = _DesktopRoute.fileOperations;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_lastFileStatus!)));
    }
  }

  Future<bool> _confirm(LearnAnywhereMessage message) async {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(messages.message(LearnAnywhereMessage.confirmTitle)),
          content: Text(messages.message(message)),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(messages.message(LearnAnywhereMessage.actionCancel)),
            ),
            FilledButton(
              autofocus: true,
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(
                messages.message(LearnAnywhereMessage.actionContinue),
              ),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  // --- File dialog helpers (C1) ---------------------------------------------

  /// The configured start folder, or null when none is set or it is unusable.
  ///
  /// A folder that has since been deleted, been renamed, or sits on a
  /// disconnected drive is treated as if none were set: a stale setting must
  /// never keep a dialog from opening.
  String? get _usableStartFolder {
    final String? folder = _startFolder;
    if (folder == null || folder.isEmpty) {
      return null;
    }
    return _filePicker.directoryExists(folder) ? folder : null;
  }

  /// The loaded deck's statistics folder, or null with no deck or while the
  /// folder does not exist yet (it is created by the first auto-save).
  String? get _deckStatisticsFolder {
    final String? deckPath = _document.deckPath;
    if (deckPath == null) {
      return null;
    }
    final String folder = DeckPaths.statisticsFolder(deckPath);
    return _filePicker.directoryExists(folder) ? folder : null;
  }

  /// Returns the initial directory for a dialog of the given [extension] type.
  ///
  /// A `.sta` dialog opens in the loaded deck's statistics folder when that
  /// exists, so a file saved by hand lands where auto-load finds it. Otherwise
  /// the start folder wins outright when one is set — that predictability is
  /// the point of the setting. Without one, the last directory saved for that
  /// type is used, falling back to the user's Documents folder (or home on
  /// Linux) on first run.
  String? _initialDirectoryFor(String extension) {
    if (extension == 'sta') {
      final String? statisticsFolder = _deckStatisticsFolder;
      if (statisticsFolder != null) {
        return statisticsFolder;
      }
    }
    final String? startFolder = _usableStartFolder;
    if (startFolder != null) {
      return startFolder;
    }
    final String? saved = switch (extension) {
      'vok' => _lastVokDir,
      'sta' => _lastStaDir,
      'inf' => _lastInfDir,
      _ => null,
    };
    if (saved != null && saved.isNotEmpty) {
      return saved;
    }
    return _filePicker.initialDirectory(null);
  }

  /// Extracts the directory from [path] and persists it for [extension].
  void _setLastDir(String extension, String path) {
    final String dir = _filePicker.directoryOf(path);
    if (dir.isEmpty) {
      return;
    }
    switch (extension) {
      case 'vok':
        _lastVokDir = dir;
        widget.prefs.setLastDirVok(dir);
      case 'sta':
        _lastStaDir = dir;
        widget.prefs.setLastDirSta(dir);
      case 'inf':
        _lastInfDir = dir;
        widget.prefs.setLastDirInf(dir);
    }
  }

  /// Shows the native "Open file" dialog filtered to [extension].
  ///
  /// Opens in the last-used directory for that type, or Documents on first run.
  /// Returns the chosen absolute path, or null when the user cancels.
  Future<String?> _pickOpenPath({
    required String extension,
    required LearnAnywhereMessage typeLabel,
  }) async {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    return _filePicker.openPath(
      extension: extension,
      typeLabel: messages.message(typeLabel),
      initialDirectory: _initialDirectoryFor(extension),
    );
  }

  /// Shows the native "Save file" dialog filtered to [extension], pre-filling
  /// [suggestedName] as the file name.
  ///
  /// Opens in the last-used directory for that type, or Documents on first run.
  /// Returns the chosen absolute path, or null when the user cancels.
  Future<String?> _pickSavePath({
    required String extension,
    required LearnAnywhereMessage typeLabel,
    required String suggestedName,
  }) async {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    return _filePicker.savePath(
      extension: extension,
      typeLabel: messages.message(typeLabel),
      suggestedName: suggestedName,
      initialDirectory: _initialDirectoryFor(extension),
    );
  }

  /// Returns the file name to pre-fill in a save dialog: the name of [path]
  /// when set, otherwise [fallback].
  String _suggestedName(String? path, String fallback) {
    return path == null ? fallback : _filePicker.fileNameOf(path);
  }

  /// Resolves the path suggested in the "Save stats as" dialog: the currently
  /// associated `.sta`, else a fresh timestamped session name in the deck's
  /// folder, else null.
  String? _statisticsDefaultPath() {
    return _document.statisticsPath ??
        (_document.deckPath == null
            ? null
            : _fileService.timestampedStatisticsPath(
                _document.deckPath!,
                DateTime.now(),
              ));
  }

  void _setFileStatus(
    LearnAnywhereMessage message, {
    int count = 0,
    Map<String, String> placeholders = const <String, String>{},
  }) {
    if (!mounted) {
      return;
    }
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    setState(() {
      var text = messages.message(message).replaceAll('{count}', count.toString());
      for (final MapEntry<String, String> entry in placeholders.entries) {
        text = text.replaceAll('{${entry.key}}', entry.value);
      }
      _lastFileStatus = text;
      _route = _DesktopRoute.fileOperations;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(_lastFileStatus!)));
  }

  void _showStatus(LearnAnywhereMessage message, {int count = 0}) {
    if (!mounted) {
      return;
    }
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    final String status = messages
        .message(message)
        .replaceAll('{count}', count.toString());
    setState(() => _lastFileStatus = status);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(status)));
  }
}

String _ensureExtension(String path, String extension) {
  final String normalizedExtension = '.$extension';
  return path.toLowerCase().endsWith(normalizedExtension)
      ? path
      : '$path$normalizedExtension';
}

LearningMask _defaultMask(String localeCode) {
  // A mask created in this app mints a fresh app maskId (see [mintNewMaskId]).
  // Category id 0 and field ids 0..2 follow the 0-based, array-order scheme.
  // The seed names are user data, localized once from the active UI language.
  String seed(LearnAnywhereMessage message) =>
      LearnAnywhereCatalog.message(message, localeCode);
  return LearningMask(
    maskId: mintNewMaskId(),
    name: seed(LearnAnywhereMessage.defaultMaskName),
    direction1Label: seed(LearnAnywhereMessage.defaultDirection1Label),
    direction2Label: seed(LearnAnywhereMessage.defaultDirection2Label),
    categories: <CategoryDefinition>[
      CategoryDefinition(
        id: 0,
        name: seed(LearnAnywhereMessage.defaultCategoryName).replaceAll(
          '{n}',
          '1',
        ),
        fields: <FieldDefinition>[
          FieldDefinition(
            id: 0,
            name: seed(LearnAnywhereMessage.defaultFieldQuestion),
            length: defaultFieldLength,
            equalGroup: 0,
            role1: FieldRole.question,
            role2: FieldRole.answer,
          ),
          FieldDefinition(
            id: 1,
            name: seed(LearnAnywhereMessage.defaultFieldAnswer),
            length: defaultFieldLength,
            equalGroup: 0,
            role1: FieldRole.answer,
            role2: FieldRole.question,
          ),
          FieldDefinition(
            id: 2,
            name: seed(LearnAnywhereMessage.defaultFieldRemark),
            length: defaultFieldLength,
            equalGroup: 0,
            role1: FieldRole.remark,
            role2: FieldRole.remark,
          ),
        ],
      ),
    ],
  );
}

final class _HomeScreen extends StatelessWidget {
  const _HomeScreen({
    required this.document,
    this.recentDecks,
    this.lastMaskPath,
  });

  final DesktopDocument document;

  /// The shell's [RecentDecksList], already stripped of the deck currently
  /// open, or null when there is no other deck to offer.
  final Widget? recentDecks;
  final String? lastMaskPath;

  @override
  Widget build(BuildContext context) {
    final LearnAnywhereLocalizations messages =
        LearnAnywhereLocalizations.of(context);
    final bool hasContent =
        document.deckPath != null || document.deck.units.isNotEmpty;
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: SingleChildScrollView(
        // The workspace grows in two directions at once: with the deck (status
        // lines, the statistics summary, up to three recent decks) and with the
        // zoom level. A bare Column would overflow at the far corner of both
        // rather than let the learner reach the end of it.
        padding: const EdgeInsets.all(LearnAnywhereTokens.gapLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              messages.message(LearnAnywhereMessage.desktopHomeTitle),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: LearnAnywhereTokens.gapMedium),
            if (!hasContent) ...<Widget>[
              Text(messages.message(LearnAnywhereMessage.homeNoFileLoaded)),
              if (recentDecks != null) ...<Widget>[
                const SizedBox(height: LearnAnywhereTokens.gapSmall),
                recentDecks!,
              ],
              if (lastMaskPath != null)
                _StatusLine(
                  label: messages.message(LearnAnywhereMessage.homeLastMask),
                  value: lastMaskPath!,
                ),
            ] else ...<Widget>[
              _StatusLine(
                label: messages.message(LearnAnywhereMessage.fileStatusDeck),
                value: document.deckPath ??
                    messages.message(LearnAnywhereMessage.fileStatusUnsaved),
              ),
              _StatusLine(
                label: messages.message(LearnAnywhereMessage.homeMaskName),
                value: document.mask.name,
              ),
              _StatusLine(
                label: messages.message(LearnAnywhereMessage.fileStatusUnits),
                value: document.deck.units.length.toString(),
              ),
              _HomeStatsSummary(
                unitCount: document.deck.units.length,
                statistics: document.statistics,
              ),
              // Deliberately shown while a deck is loaded: switching decks is
              // the situation the list exists for, and the open deck is
              // already filtered out, so it only offers somewhere else to go.
              if (recentDecks != null) ...<Widget>[
                const SizedBox(height: LearnAnywhereTokens.gapMedium),
                recentDecks!,
              ],
            ],
          ],
        ),
      ),
    );
  }
}

final class _HomeStatsSummary extends StatelessWidget {
  const _HomeStatsSummary({
    required this.unitCount,
    required this.statistics,
  });

  final int unitCount;
  final List<UnitStats> statistics;

  @override
  Widget build(BuildContext context) {
    final LearnAnywhereLocalizations messages =
        LearnAnywhereLocalizations.of(context);
    if (unitCount == 0) return const SizedBox.shrink();
    final StatisticsSummary summary = aggregateStatistics(
      unitCount: unitCount,
      statistics: statistics,
    );
    final int mastered = summary.buckets
        .where(
          (BucketSummary b) =>
              b.bucket == HitRateBucket.perfect ||
              b.bucket == HitRateBucket.good,
        )
        .fold(0, (int sum, BucketSummary b) => sum + b.count);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _StatusLine(
          label:
              messages.message(LearnAnywhereMessage.statisticsQueriedUnits),
          value: summary.queriedUnits.toString(),
        ),
        _StatusLine(
          label: messages.message(LearnAnywhereMessage.learnLiveMastered),
          value: mastered.toString(),
        ),
      ],
    );
  }
}

final class _MenuSeparator extends StatelessWidget {
  const _MenuSeparator();

  @override
  Widget build(BuildContext context) {
    // `outlineVariant` all but disappears against the dark blue theme's menu
    // surface (that theme sets outline == outlineVariant), so it opts into a
    // brighter color via LearnAnywhereChromeTheme; every other theme falls
    // back to the shared outlineVariant role unchanged.
    final Color color =
        Theme.of(context)
            .extension<LearnAnywhereChromeTheme>()
            ?.separatorColor ??
        Theme.of(context).colorScheme.outlineVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Divider(height: 1, thickness: 1, color: color),
    );
  }
}

final class _FileOperationsStatus extends StatelessWidget {
  const _FileOperationsStatus({
    required this.document,
    required this.status,
    this.recentDecks,
  });

  final DesktopDocument document;
  final String? status;

  /// The same [RecentDecksList] the Workspace shows, or null when there is no
  /// other deck to offer.
  final Widget? recentDecks;

  @override
  Widget build(BuildContext context) {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    final String unsaved = messages.message(
      LearnAnywhereMessage.fileStatusUnsaved,
    );
    // Scrolls for the same reason the Workspace does: up to three recent decks
    // with their dates, at a high zoom, outgrow a small window.
    return SingleChildScrollView(
      padding: const EdgeInsets.all(LearnAnywhereTokens.gapLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            messages.message(LearnAnywhereMessage.routeFileOperationsTitle),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: LearnAnywhereTokens.gapMedium),
          _StatusLine(
            label: messages.message(LearnAnywhereMessage.fileStatusDeck),
            value: document.deckPath ?? unsaved,
          ),
          _StatusLine(
            label: messages.message(LearnAnywhereMessage.fileStatusStats),
            value: document.statisticsPath ?? unsaved,
          ),
          _StatusLine(
            label: messages.message(LearnAnywhereMessage.fileStatusUnits),
            value: document.deck.units.length.toString(),
          ),
          if (status != null) ...<Widget>[
            const SizedBox(height: LearnAnywhereTokens.gapMedium),
            Text(status!),
          ],
          if (recentDecks != null) ...<Widget>[
            const SizedBox(height: LearnAnywhereTokens.gapMedium),
            recentDecks!,
          ],
        ],
      ),
    );
  }
}

final class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: LearnAnywhereTokens.gapSmall),
      child: Text('$label: $value'),
    );
  }
}

/// Intent fired by the global ESC shortcut to return to the home screen.
/// Screens with their own inner Shortcuts (UnitEditor, LearnSession) take
/// priority, so this only fires for screens that have no ESC handler.
final class _GoHomeIntent extends Intent {
  const _GoHomeIntent();
}

/// User choice from the File→New mask dialog (B1).
enum _NewMaskChoice { loadExisting, createNew, cancel }
