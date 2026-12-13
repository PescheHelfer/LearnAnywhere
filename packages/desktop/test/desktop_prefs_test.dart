import 'package:flutter_test/flutter_test.dart';
import 'package:learn_anywhere_desktop/src/lexicon/lexicon_category_selection.dart';
import 'package:learn_anywhere_desktop/src/preferences/desktop_prefs.dart';
import 'package:learn_anywhere_ui_kit/learn_anywhere_ui_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('a fresh install auto-loads and auto-saves statistics', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final DesktopPrefs prefs = DesktopPrefs(
      await SharedPreferences.getInstance(),
    );
    expect(prefs.autoLoadStats, isTrue);
    expect(prefs.autoSaveStats, isTrue);
  });

  test('a toggle switched off stays off', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final DesktopPrefs prefs = DesktopPrefs(
      await SharedPreferences.getInstance(),
    );
    prefs.setAutoLoadStats(false);
    prefs.setAutoSaveStats(false);
    final DesktopPrefs reopened = DesktopPrefs(
      await SharedPreferences.getInstance(),
    );
    expect(reopened.autoLoadStats, isFalse);
    expect(reopened.autoSaveStats, isFalse);
  });

  test('games animate in the full strip until the learner says otherwise',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final DesktopPrefs prefs = DesktopPrefs(
      await SharedPreferences.getInstance(),
    );
    expect(prefs.animateGames, isTrue);
    expect(prefs.compactGameStrip, isFalse);

    prefs.setAnimateGames(false);
    prefs.setCompactGameStrip(true);
    final DesktopPrefs reopened = DesktopPrefs(
      await SharedPreferences.getInstance(),
    );
    expect(reopened.animateGames, isFalse);
    expect(reopened.compactGameStrip, isTrue);
  });

  test('the picture size is Small until chosen, and Small for anything '
      'stored that is not a size', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final DesktopPrefs prefs = DesktopPrefs(
      await SharedPreferences.getInstance(),
    );
    expect(prefs.gamePictureSize, GamePictureSize.small);

    prefs.setGamePictureSize(GamePictureSize.large);
    final DesktopPrefs reopened = DesktopPrefs(
      await SharedPreferences.getInstance(),
    );
    expect(reopened.gamePictureSize, GamePictureSize.large);

    SharedPreferences.setMockInitialValues(<String, Object>{
      'game_picture_size': 'huge',
    });
    final DesktopPrefs edited = DesktopPrefs(
      await SharedPreferences.getInstance(),
    );
    expect(edited.gamePictureSize, GamePictureSize.small);
  });

  test("the lexicon's ticked categories are kept with their mask, and any "
      'category clears them', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final DesktopPrefs prefs = DesktopPrefs(
      await SharedPreferences.getInstance(),
    );
    expect(prefs.lexiconCategories, LexiconCategorySelection.none);

    prefs.setLexiconCategories(
      const LexiconCategorySelection(
        maskId: 'm_new_french',
        categoryIds: <int>{12, 3},
      ),
    );
    final DesktopPrefs reopened = DesktopPrefs(
      await SharedPreferences.getInstance(),
    );
    expect(
      reopened.lexiconCategories,
      const LexiconCategorySelection(
        maskId: 'm_new_french',
        categoryIds: <int>{3, 12},
      ),
    );

    reopened.setLexiconCategories(
      const LexiconCategorySelection(
        maskId: 'm_new_french',
        categoryIds: <int>{},
      ),
    );
    final SharedPreferences raw = await SharedPreferences.getInstance();
    expect(raw.getKeys().where((String key) => key.contains('categor')), isEmpty);
    expect(
      DesktopPrefs(raw).lexiconCategories,
      LexiconCategorySelection.none,
    );
  });
}
