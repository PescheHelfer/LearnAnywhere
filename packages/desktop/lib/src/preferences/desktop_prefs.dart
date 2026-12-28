import 'dart:async';

import 'package:learn_anywhere_ui_kit/learn_anywhere_ui_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../lexicon/lexicon_category_selection.dart';

/// Typed wrapper around [SharedPreferences] for desktop-specific settings.
///
/// Covers UI theme, UI language, the zoom level, the content frame, how games
/// are shown, the start folder, whether the welcome dialog is still due, the
/// label of the last What's new notice shown, last-used file-dialog
/// directories, and the lexicon's source, search folder, ticked masks and
/// ticked categories.
/// Window geometry is handled separately by `WindowGeometryService`.
/// Pure learning-engine settings are stored in the JSON settings file
/// managed by the core package.
final class DesktopPrefs {
  /// Creates a prefs wrapper backed by [prefs].
  DesktopPrefs(SharedPreferences prefs) : _prefs = prefs;

  final SharedPreferences _prefs;

  static const String _keyTheme = 'theme';
  static const String _keyLocale = 'locale';
  static const String _keyLastDirVok = 'last_dir_vok';
  static const String _keyLastDirSta = 'last_dir_sta';
  static const String _keyLastDirInf = 'last_dir_inf';
  // The key predates the search folder: it held the folder the lexicon's file
  // search last picked, and is kept so that folder becomes the search folder.
  static const String _keyLexiconSearchFolder = 'last_dir_file_search';
  static const String _keyLexiconSearchesFolder = 'lexicon_searches_folder';
  static const String _keyLexiconMaskIds = 'lexicon_mask_ids';
  static const String _keyLexiconCategoryMaskId = 'lexicon_category_mask_id';
  static const String _keyLexiconCategoryIds = 'lexicon_category_ids';
  static const String _keyStartFolder = 'start_folder';
  static const String _keyZoomPercent = 'zoom_percent';
  static const String _keyContentFrame = 'content_frame';
  static const String _keyAnimateGames = 'animate_games';
  static const String _keyCompactGameStrip = 'compact_game_strip';
  static const String _keyGamePictureSize = 'game_picture_size';
  static const String _keyAutoLoadStats = 'auto_load_stats';
  static const String _keyAutoSaveStats = 'auto_save_stats';
  static const String _keyWelcome = 'welcome';
  static const String _keyWhatsNewSeen = 'whats_new_seen';

  static const String _welcomePending = 'pending';
  static const String _welcomeDone = 'done';
  static const String _welcomeDeclined = 'declined';

  // --- Theme & locale -------------------------------------------------------

  /// Stored theme name, or null on first run.
  String? get theme => _prefs.getString(_keyTheme);

  /// Persists [value] as the active theme name.
  void setTheme(String value) =>
      unawaited(_prefs.setString(_keyTheme, value));

  /// Stored locale language code, or null on first run.
  String? get locale => _prefs.getString(_keyLocale);

  /// Persists [value] as the active locale language code.
  void setLocale(String value) =>
      unawaited(_prefs.setString(_keyLocale, value));

  // --- Zoom level -----------------------------------------------------------

  /// The stored zoom level in per cent, always one of the offered levels.
  ///
  /// Anything else — nothing stored, or a value hand-edited into the store —
  /// reads back as the nearest offered level, so the rest of the program never
  /// has to cope with a size that was never laid out.
  int get zoomPercent {
    final int? stored = _prefs.getInt(_keyZoomPercent);
    return stored == null
        ? LearnAnywhereZoom.normal
        : LearnAnywhereZoom.nearest(stored);
  }

  /// Persists [value] as the zoom level, snapped to an offered level.
  void setZoomPercent(int value) => unawaited(
    _prefs.setInt(_keyZoomPercent, LearnAnywhereZoom.nearest(value)),
  );

  // --- Content frame --------------------------------------------------------

  /// Whether each screen's content is centred in a width-limited frame.
  ///
  /// Off unless the learner has turned it on: the full-width layout is the
  /// default.
  bool get contentFrameEnabled => _prefs.getBool(_keyContentFrame) ?? false;

  /// Persists whether the content frame is in force.
  void setContentFrameEnabled(bool value) =>
      unawaited(_prefs.setBool(_keyContentFrame, value));

  // --- Games ----------------------------------------------------------------

  /// Whether a game's picture moves to each new state rather than snapping
  /// there. On unless the learner has turned it off; the platform's request
  /// for less motion overrides it either way.
  bool get animateGames => _prefs.getBool(_keyAnimateGames) ?? true;

  /// Persists whether games animate.
  void setAnimateGames(bool value) =>
      unawaited(_prefs.setBool(_keyAnimateGames, value));

  /// Whether the game strip always shows its one line, never the picture.
  /// Off unless the learner has turned it on.
  bool get compactGameStrip => _prefs.getBool(_keyCompactGameStrip) ?? false;

  /// Persists whether the game strip is always compact.
  void setCompactGameStrip(bool value) =>
      unawaited(_prefs.setBool(_keyCompactGameStrip, value));

  /// How tall the game's picture may grow. Small unless the learner has
  /// chosen otherwise, and Small too for anything stored that is not a size.
  GamePictureSize get gamePictureSize {
    final String? stored = _prefs.getString(_keyGamePictureSize);
    for (final GamePictureSize size in GamePictureSize.values) {
      if (size.name == stored) {
        return size;
      }
    }
    return GamePictureSize.small;
  }

  /// Persists the game's picture size.
  void setGamePictureSize(GamePictureSize value) =>
      unawaited(_prefs.setString(_keyGamePictureSize, value.name));

  // --- Start folder ---------------------------------------------------------

  /// The folder every file dialog opens at, or null when none is set.
  ///
  /// An empty stored value reads back as null, so a cleared setting behaves
  /// exactly like one that was never set.
  String? get startFolder {
    final String? value = _prefs.getString(_keyStartFolder);
    return value == null || value.isEmpty ? null : value;
  }

  /// Persists [value] as the start folder; a null or empty [value] clears it.
  void setStartFolder(String? value) {
    if (value == null || value.isEmpty) {
      unawaited(_prefs.remove(_keyStartFolder));
    } else {
      unawaited(_prefs.setString(_keyStartFolder, value));
    }
  }

  // --- Welcome ----------------------------------------------------------------

  /// Settles, once per start, whether the welcome dialog is due, and returns
  /// the answer.
  ///
  /// With nothing recorded yet, a learner who already has a settings file or
  /// any stored preference is not new: they are recorded as welcomed and
  /// never asked. A genuinely first start is recorded as pending, so closing
  /// the dialog without an answer brings it back at the next start — by then
  /// the window geometry alone would make the learner look like an old hand.
  /// Only [markWelcomed] and [markWelcomeDeclined] end the asking.
  bool takeWelcomeDue({required bool settingsFileExists}) {
    switch (_prefs.getString(_keyWelcome)) {
      case _welcomePending:
        return true;
      case _welcomeDone:
      case _welcomeDeclined:
        return false;
    }
    final bool existingLearner =
        settingsFileExists || _prefs.getKeys().isNotEmpty;
    unawaited(
      _prefs.setString(
        _keyWelcome,
        existingLearner ? _welcomeDone : _welcomePending,
      ),
    );
    return !existingLearner;
  }

  /// Records that the learner confirmed the welcome dialog.
  void markWelcomed() => unawaited(_prefs.setString(_keyWelcome, _welcomeDone));

  /// Records that the learner asked never to see the welcome dialog again.
  void markWelcomeDeclined() =>
      unawaited(_prefs.setString(_keyWelcome, _welcomeDeclined));

  // --- What's new -------------------------------------------------------------

  /// Settles, once per start, whether the What's new notice labelled [label]
  /// is due, and returns the answer. Records [label] as seen either way, so a
  /// due notice counts as seen the moment the program decides to show it, and
  /// a start that closes or crashes with it open never shows it again.
  ///
  /// [welcomeDue] is this start's answer from [takeWelcomeDue], so this must
  /// run right after it. A learner the Welcome is due for is new and is never
  /// told what is "now" new. Anyone else is due when the label last seen
  /// differs from [label], including when none was ever recorded: 1.5.0 and
  /// older recorded none. Labels are only compared for difference, never
  /// ordered as versions, so a skipped version shows only the newest notice.
  bool takeWhatsNewDue({required bool welcomeDue, required String label}) {
    final bool due =
        !welcomeDue && _prefs.getString(_keyWhatsNewSeen) != label;
    unawaited(_prefs.setString(_keyWhatsNewSeen, label));
    return due;
  }

  // --- Last-used dialog directories -----------------------------------------

  /// Directory last used for a `.vok` deck file dialog, or null on first run.
  String? get lastDirVok => _prefs.getString(_keyLastDirVok);

  /// Persists [value] as the last-used `.vok` dialog directory.
  void setLastDirVok(String value) =>
      unawaited(_prefs.setString(_keyLastDirVok, value));

  /// Directory last used for a `.sta` statistics file dialog, or null on first run.
  String? get lastDirSta => _prefs.getString(_keyLastDirSta);

  /// Persists [value] as the last-used `.sta` dialog directory.
  void setLastDirSta(String value) =>
      unawaited(_prefs.setString(_keyLastDirSta, value));

  /// Directory last used for a `.inf` mask file dialog, or null on first run.
  String? get lastDirInf => _prefs.getString(_keyLastDirInf);

  /// Persists [value] as the last-used `.inf` dialog directory.
  void setLastDirInf(String value) =>
      unawaited(_prefs.setString(_keyLastDirInf, value));

  // --- Lexicon ----------------------------------------------------------------

  /// The lexicon's search folder, or null when none was ever chosen.
  String? get lexiconSearchFolder => _prefs.getString(_keyLexiconSearchFolder);

  /// Persists [value] as the lexicon's search folder.
  void setLexiconSearchFolder(String value) =>
      unawaited(_prefs.setString(_keyLexiconSearchFolder, value));

  /// The mask IDs the lexicon's folder search is narrowed to; empty for any
  /// mask. A setting of this program, never carried with a deck. The lexicon
  /// clears it when the learner chooses a different search folder.
  Set<String> get lexiconMaskIds =>
      (_prefs.getStringList(_keyLexiconMaskIds) ?? const <String>[]).toSet();

  /// Persists [value] as the ticked masks; an empty [value] clears them.
  void setLexiconMaskIds(Set<String> value) {
    if (value.isEmpty) {
      unawaited(_prefs.remove(_keyLexiconMaskIds));
    } else {
      unawaited(
        _prefs.setStringList(_keyLexiconMaskIds, value.toList()..sort()),
      );
    }
  }

  /// The categories the lexicon's search is narrowed to, with the mask they
  /// belong to; [LexiconCategorySelection.none] for any category. A setting of
  /// this program, never carried with a deck.
  LexiconCategorySelection get lexiconCategories {
    final String? maskId = _prefs.getString(_keyLexiconCategoryMaskId);
    final Set<int> ids = <int>{
      for (final String id
          in _prefs.getStringList(_keyLexiconCategoryIds) ?? const <String>[])
        ?int.tryParse(id),
    };
    if (maskId == null || ids.isEmpty) {
      return LexiconCategorySelection.none;
    }
    return LexiconCategorySelection(maskId: maskId, categoryIds: ids);
  }

  /// Persists [value] as the ticked categories; none ticked clears them.
  void setLexiconCategories(LexiconCategorySelection value) {
    if (value.categoryIds.isEmpty) {
      unawaited(_prefs.remove(_keyLexiconCategoryMaskId));
      unawaited(_prefs.remove(_keyLexiconCategoryIds));
    } else {
      unawaited(_prefs.setString(_keyLexiconCategoryMaskId, value.maskId));
      unawaited(
        _prefs.setStringList(_keyLexiconCategoryIds, <String>[
          for (final int id in value.categoryIds.toList()..sort()) '$id',
        ]),
      );
    }
  }

  /// Whether the lexicon searches its search folder rather than the current
  /// deck. Defaults to the current deck.
  bool get lexiconSearchesFolder =>
      _prefs.getBool(_keyLexiconSearchesFolder) ?? false;

  /// Persists which source the lexicon searches.
  void setLexiconSearchesFolder(bool value) =>
      unawaited(_prefs.setBool(_keyLexiconSearchesFolder, value));

  // --- Auto-load / auto-save statistics toggles (C11) ------------------------

  /// Whether opening a `.vok` offers its newest session `.sta`. Defaults to on.
  bool get autoLoadStats => _prefs.getBool(_keyAutoLoadStats) ?? true;

  /// Persists the auto-load statistics toggle state.
  void setAutoLoadStats(bool value) =>
      unawaited(_prefs.setBool(_keyAutoLoadStats, value));

  /// Whether statistics are auto-saved to a session file. Defaults to on.
  bool get autoSaveStats => _prefs.getBool(_keyAutoSaveStats) ?? true;

  /// Persists the auto-save statistics toggle state.
  void setAutoSaveStats(bool value) =>
      unawaited(_prefs.setBool(_keyAutoSaveStats, value));
}
