import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learn_anywhere_core/core.dart';
import 'package:learn_anywhere_desktop/main.dart';
import 'package:learn_anywhere_desktop/src/editor/unit_editor_page.dart';
import 'package:learn_anywhere_desktop/src/file_operations/desktop_file_picker.dart';
import 'package:learn_anywhere_desktop/src/learn/learn_session_page.dart';
import 'package:learn_anywhere_desktop/src/lexicon/lexicon_page.dart';
import 'package:learn_anywhere_desktop/src/mask_editor/mask_editor_page.dart';
import 'package:learn_anywhere_desktop/src/preferences/desktop_prefs.dart';
import 'package:learn_anywhere_desktop/src/statistics/statistics_page.dart';
import 'package:learn_anywhere_ui_kit/learn_anywhere_ui_kit.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

/// A [DesktopFilePicker] whose open dialog answers with whatever
/// [nextOpenPath] holds at the time; every other dialog is cancelled.
final class _ScriptedFilePicker extends DesktopFilePicker {
  String? nextOpenPath;

  @override
  Future<String?> openPath({
    required String extension,
    required String typeLabel,
    String? initialDirectory,
  }) async => nextOpenPath;

  @override
  Future<String?> savePath({
    required String extension,
    required String typeLabel,
    required String suggestedName,
    String? initialDirectory,
  }) async => null;

  @override
  Future<String?> pickDirectory({String? initialDirectory}) async => null;
}

const Key _strip = Key('learnGameStrip');
const Key _pills = Key('learnStatPills');
const Key _gameBox = Key('learnGameSummary');
const String _gameChangedNote =
    'The game was changed. Start a new session to play it, or set Game back '
    'to continue.';

String _readout(int round, int used, int won, int lost, int drawn) =>
    'Round $round · $used/10 · Won $won · Lost $lost · Drawn $drawn';

/// The strip reading out [text]: the compact strip's one line, or the line
/// beneath the picture, split three ways, which a screen reader hears as
/// that same line.
Finder _readsOut(String text) => find.byWidgetPredicate(
  (Widget widget) =>
      (widget is Text && widget.data == text) ||
      (widget is Semantics && widget.properties.label == text),
);

/// Tug of War on the session screen: the Game field on Practice setup, the
/// compact strip above the card, and a game that moves only on Continue.
void main() {
  late DesktopPrefs prefs;
  late Directory temp;
  late String settingsPath;
  late String deckPath;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = DesktopPrefs(await SharedPreferences.getInstance());
    prefs.setAutoLoadStats(false);
    prefs.setAutoSaveStats(false);
    temp = Directory.systemTemp.createTempSync('la_tug_of_war_');
    settingsPath = p.join(temp.path, 'settings.json');
    deckPath = p.join(temp.path, 'deck.vok');
    File(deckPath).writeAsStringSync(encodeDeckJson(_deck(4)));
    addTearDown(() {
      if (temp.existsSync()) temp.deleteSync(recursive: true);
    });
  });

  /// Once through in the deck's own order, so every question is predictable.
  void writeSettings(
    GameChoice game, {
    bool holdBackEveryWrong = false,
    bool showSessionTime = false,
  }) {
    File(settingsPath).writeAsStringSync(
      encodeSettingsJson(
        LearnAnywhereSettings(
          mode: SessionMode.onceThrough,
          shuffle: false,
          game: game,
          // A ceiling of 0 keeps every wrong out of the statistics.
          wrongAnswerCeilingEnabled: holdBackEveryWrong,
          wrongAnswerCeiling: holdBackEveryWrong ? 0 : 10,
          showSessionTime: showSessionTime,
        ),
      ),
    );
  }

  /// Where the strip shows the rope: + toward the learner.
  int rope(WidgetTester tester) =>
      tester.widget<TugOfWarStrip>(find.byKey(_strip)).state.rope;

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 250));
    await Future<void>.delayed(const Duration(milliseconds: 250));
    await tester.pump();
  }

  Future<void> settleAfterIo(WidgetTester tester) async {
    await settle(tester);
    await Future<void>.delayed(const Duration(milliseconds: 800));
    await settle(tester);
  }

  Future<void> pickMenuItem(
    WidgetTester tester,
    String menu,
    String item,
  ) async {
    await tester.tap(find.text(menu).first);
    await settle(tester);
    await tester.tap(find.text(item).last);
    await settleAfterIo(tester);
  }

  /// Starts a fresh app instance on the shared settings file and loads the
  /// deck.
  Future<void> openDeck(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final _ScriptedFilePicker picker = _ScriptedFilePicker();
    await tester.pumpWidget(
      LearnAnywhereDesktopApp(
        key: UniqueKey(),
        prefs: prefs,
        filePicker: picker,
        settingsPath: settingsPath,
        speechEngine: const UnavailableTtsEngine(),
      ),
    );
    await settleAfterIo(tester);
    picker.nextOpenPath = deckPath;
    await pickMenuItem(tester, 'File', 'Load deck...');
  }

  Future<void> startSession(WidgetTester tester) async {
    await pickMenuItem(tester, 'Learn', 'Practice setup');
    await tester.tap(find.text('Start session'));
    await settleAfterIo(tester);
    expect(find.text('Check'), findsOneWidget);
  }

  /// The deck-derived frame width, as the shell hands it to the frame.
  double frameWidth(WidgetTester tester) =>
      tester.widget<ContentFrame>(find.byType(ContentFrame).last).maxWidth;

  /// The question on screen (`q1`…`q9`), or null when no card is shown.
  String? question() {
    for (var unit = 1; unit <= 9; unit += 1) {
      final Finder onCard = find.descendant(
        of: find.byType(LearnSessionPage),
        matching: find.text('q$unit', findRichText: true),
      );
      if (onCard.evaluate().isNotEmpty) {
        return 'q$unit';
      }
    }
    return null;
  }

  /// Answers the card on screen ([right] or not) and reveals it, then
  /// presses each of [keys] (F5–F7), without moving on.
  Future<void> reveal(
    WidgetTester tester, {
    required bool right,
    List<LogicalKeyboardKey> keys = const <LogicalKeyboardKey>[],
  }) async {
    final String asked = question()!;
    await tester.enterText(
      find.byType(TextField).first,
      right ? asked.replaceFirst('q', 'a') : 'nonsense',
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.f10);
    await settle(tester);
    for (final LogicalKeyboardKey key in keys) {
      await tester.sendKeyEvent(key);
      await settle(tester);
    }
  }

  /// Picks [label] in the Game field of Practice setup.
  Future<void> chooseGame(WidgetTester tester, String label) async {
    await tester.tap(find.byType(DropdownButtonFormField<GameChoice>));
    await settle(tester);
    await tester.tap(find.text(label).last);
    await settleAfterIo(tester);
  }

  /// The Continue button on Practice setup over a session.
  FilledButton continueButton(WidgetTester tester) => tester.widget<FilledButton>(
    find.ancestor(
      of: find.text('Continue'),
      matching: find.byWidgetPredicate((Widget w) => w is FilledButton),
    ),
  );

  Future<void> pressContinue(WidgetTester tester) async {
    await tester.tap(find.text('Continue'));
    await settleAfterIo(tester);
  }

  /// Answers every card of a once-through session, in order: correct for
  /// each `true` in [right], wrong for each `false`, moving on after each.
  Future<void> answerAll(WidgetTester tester, List<bool> right) async {
    for (final bool answer in right) {
      await reveal(tester, right: answer);
      await pressContinue(tester);
    }
  }

  /// The counters the shell holds, as the session page is handed them.
  List<(int, DirectionStats, DirectionStats)> statistics(WidgetTester tester) =>
      <(int, DirectionStats, DirectionStats)>[
        for (final UnitStats stats in tester
            .widget<LearnSessionPage>(find.byType(LearnSessionPage))
            .statistics)
          (stats.index, stats.direction1, stats.direction2),
      ];

  /// Plays the whole four-question session with one fixed set of ratings:
  /// correct, wrong, no count, then a correct answer rated actually wrong.
  Future<List<(int, DirectionStats, DirectionStats)>> playSession(
    WidgetTester tester,
    GameChoice game,
  ) async {
    writeSettings(game);
    await openDeck(tester);
    await startSession(tester);
    await reveal(tester, right: true);
    await pressContinue(tester);
    await reveal(tester, right: false);
    await pressContinue(tester);
    await reveal(
      tester,
      right: false,
      keys: <LogicalKeyboardKey>[LogicalKeyboardKey.f7],
    );
    await pressContinue(tester);
    await reveal(
      tester,
      right: true,
      keys: <LogicalKeyboardKey>[LogicalKeyboardKey.f6],
    );
    await pressContinue(tester);
    expect(question(), isNull);
    return statistics(tester);
  }

  testWidgets('Game: None shows no strip and records exactly what a Tug of '
      'War session records', (WidgetTester tester) async {
    await tester.runAsync(() async {
      writeSettings(GameChoice.none);
      await openDeck(tester);
      await pickMenuItem(tester, 'Learn', 'Practice setup');
      // The field reads None by default.
      expect(
        tester
            .widget<DropdownButtonFormField<GameChoice>>(
              find.byType(DropdownButtonFormField<GameChoice>),
            )
            .initialValue,
        GameChoice.none,
      );
      await tester.tap(find.text('Start session'));
      await settleAfterIo(tester);
      expect(find.byKey(_strip), findsNothing);
      expect(find.textContaining('Round'), findsNothing);

      final List<(int, DirectionStats, DirectionStats)> withoutGame =
          await playSession(
        tester,
        GameChoice.none,
      );
      final List<(int, DirectionStats, DirectionStats)> withGame =
          await playSession(
        tester,
        GameChoice.tugOfWar,
      );
      expect(withoutGame, isNotEmpty);
      expect(withGame, withoutGame);
      // Neither on the completion view.
      expect(find.byKey(_strip), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('with Tug of War the readout moves on Continue only, never on '
      'F5–F7 before it', (WidgetTester tester) async {
    await tester.runAsync(() async {
      writeSettings(GameChoice.tugOfWar);
      await openDeck(tester);
      await pickMenuItem(tester, 'Learn', 'Practice setup');
      // Not on Practice setup.
      expect(find.byKey(_strip), findsNothing);
      await tester.tap(find.text('Start session'));
      await settleAfterIo(tester);
      expect(find.byKey(_strip), findsOneWidget);
      expect(_readsOut(_readout(1, 0, 0, 0, 0)), findsOneWidget);

      await reveal(
        tester,
        right: true,
        keys: <LogicalKeyboardKey>[
          LogicalKeyboardKey.f6,
          LogicalKeyboardKey.f7,
          LogicalKeyboardKey.f5,
        ],
      );
      expect(_readsOut(_readout(1, 0, 0, 0, 0)), findsOneWidget);
      await pressContinue(tester);
      expect(_readsOut(_readout(1, 1, 0, 0, 0)), findsOneWidget);
      expect(rope(tester), 1);

      // A no count moves nothing, even on Continue.
      await reveal(
        tester,
        right: false,
        keys: <LogicalKeyboardKey>[LogicalKeyboardKey.f7],
      );
      await pressContinue(tester);
      expect(_readsOut(_readout(1, 1, 0, 0, 0)), findsOneWidget);
      expect(rope(tester), 1);

      // A wrong answer rated actually correct counts as correct.
      await reveal(
        tester,
        right: false,
        keys: <LogicalKeyboardKey>[LogicalKeyboardKey.f6],
      );
      expect(_readsOut(_readout(1, 1, 0, 0, 0)), findsOneWidget);
      await pressContinue(tester);
      expect(_readsOut(_readout(1, 2, 0, 0, 0)), findsOneWidget);
      expect(rope(tester), 2);

      await reveal(tester, right: false);
      await pressContinue(tester);
      // Not on the completion view.
      expect(question(), isNull);
      expect(find.byKey(_strip), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('the picture shows above the card in a normal window, and the '
      'compact strip in a short one', (WidgetTester tester) async {
    await tester.runAsync(() async {
      writeSettings(GameChoice.tugOfWar);
      await openDeck(tester);
      await startSession(tester);
      final Finder picture = find.descendant(
        of: find.byKey(_strip),
        matching: find.byType(TugOfWarPicture),
      );
      expect(picture, findsOneWidget);
      // Small, the default: 28 px in a session view (the window less the
      // menu and the status bar) of 560 px or more.
      expect(tester.getSize(picture).height, 28);
      // Above the card: the strip ends where the answer field has not begun.
      expect(
        tester.getRect(find.byKey(_strip)).bottom,
        lessThan(tester.getRect(find.byType(TextField).first).top),
      );
      expect(_readsOut(_readout(1, 0, 0, 0, 0)), findsOneWidget);

      // Too short for even the Small picture: the strip reads the game out
      // in one line instead, after the rope's gauge.
      tester.view.physicalSize = const Size(1280, 480);
      await settle(tester);
      expect(picture, findsNothing);
      expect(find.byKey(_strip), findsOneWidget);
      expect(find.byKey(const Key('tugOfWarGauge')), findsOneWidget);
      expect(_readsOut(_readout(1, 0, 0, 0, 0)), findsOneWidget);

      tester.view.physicalSize = const Size(1280, 800);
      await settle(tester);
      expect(picture, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('the game survives an Esc detour and Learn ▸ Continue', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      writeSettings(GameChoice.tugOfWar);
      await openDeck(tester);
      await startSession(tester);
      await reveal(tester, right: true);
      await pressContinue(tester);
      await reveal(tester, right: true);
      await pressContinue(tester);
      expect(_readsOut(_readout(1, 2, 0, 0, 0)), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settleAfterIo(tester);
      expect(question(), isNull);
      await pickMenuItem(tester, 'Learn', 'Continue');
      expect(question(), 'q3');
      expect(_readsOut(_readout(1, 2, 0, 0, 0)), findsOneWidget);

      // The game is fixed once the session starts: with Game changed on
      // Practice setup, Continue is unavailable, by button, by F3 and by
      // Learn > Continue, and the setup says why.
      await pickMenuItem(tester, 'Learn', 'Practice setup');
      await chooseGame(tester, 'None');
      expect(continueButton(tester).onPressed, isNull);
      expect(find.text(_gameChangedNote), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.f3);
      await settleAfterIo(tester);
      expect(question(), isNull);
      await pickMenuItem(tester, 'Learn', 'Continue');
      expect(question(), isNull);
      expect(find.text(_gameChangedNote), findsOneWidget);

      // Set back to the session's own game, Continue returns.
      await chooseGame(tester, 'Tug of War');
      expect(find.text(_gameChangedNote), findsNothing);
      expect(continueButton(tester).onPressed, isNotNull);
      await tester.tap(find.text('Continue'));
      await settleAfterIo(tester);
      expect(question(), 'q3');
      expect(_readsOut(_readout(1, 2, 0, 0, 0)), findsOneWidget);

      await reveal(tester, right: false);
      await pressContinue(tester);
      expect(_readsOut(_readout(1, 3, 0, 0, 0)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a game picked while a session exists starts with Start new '
      'session', (WidgetTester tester) async {
    await tester.runAsync(() async {
      writeSettings(GameChoice.none);
      await openDeck(tester);
      await startSession(tester);
      await reveal(tester, right: true);
      await pressContinue(tester);
      expect(find.byKey(_strip), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settleAfterIo(tester);
      await pickMenuItem(tester, 'Learn', 'Practice setup');
      expect(continueButton(tester).onPressed, isNotNull);
      await chooseGame(tester, 'Tug of War');
      expect(continueButton(tester).onPressed, isNull);
      expect(find.text(_gameChangedNote), findsOneWidget);

      await tester.tap(find.text('Start new session'));
      await settleAfterIo(tester);
      expect(question(), 'q1');
      expect(find.byKey(_strip), findsOneWidget);
      expect(_readsOut(_readout(1, 0, 0, 0, 0)), findsOneWidget);

      // The new session's own game: Practice setup shows it, with Continue.
      await pickMenuItem(tester, 'Learn', 'Practice setup');
      expect(
        tester
            .widget<DropdownButtonFormField<GameChoice>>(
              find.byType(DropdownButtonFormField<GameChoice>),
            )
            .initialValue,
        GameChoice.tugOfWar,
      );
      expect(continueButton(tester).onPressed, isNotNull);
      expect(find.text(_gameChangedNote), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a Mode changed on Practice setup carries the session on in '
      'the new mode, with its game', (WidgetTester tester) async {
    await tester.runAsync(() async {
      writeSettings(GameChoice.tugOfWar);
      await openDeck(tester);
      await startSession(tester);
      await answerAll(tester, <bool>[true]);
      expect(_readsOut(_readout(1, 1, 0, 0, 0)), findsOneWidget);

      await pickMenuItem(tester, 'Learn', 'Practice setup');
      await tester.tap(find.text('Once through'));
      await settle(tester);
      await tester.tap(find.text('Level learning').last);
      await settleAfterIo(tester);
      expect(continueButton(tester).onPressed, isNotNull);
      await tester.tap(find.text('Continue'));
      await settleAfterIo(tester);
      // The start's own question about statistics from another mode comes
      // with a new mode on Continue too.
      expect(find.text('Statistics from a different mode'), findsOneWidget);
      await tester.tap(find.text('Use for levels'));
      await settleAfterIo(tester);
      expect(
        tester.widget<LearnSessionPage>(find.byType(LearnSessionPage))
            .parameters
            .mode,
        SessionMode.levelLearning,
      );
      expect(question(), isNotNull);
      // The same game, the same round.
      expect(_readsOut(_readout(1, 1, 0, 0, 0)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Extend session with another game starts a new session', (
    WidgetTester tester,
  ) async {
    /// The Session time pill, in seconds.
    int sessionSeconds() {
      final String text = find
          .textContaining('Session time: ')
          .evaluate()
          .map((Element e) => (e.widget as Text).data ?? '')
          .single;
      final Match m = RegExp(r'(\d+):(\d\d)').firstMatch(text)!;
      return int.parse(m[1]!) * 60 + int.parse(m[2]!);
    }

    await tester.runAsync(() async {
      writeSettings(GameChoice.tugOfWar, showSessionTime: true);
      await openDeck(tester);
      await startSession(tester);
      await answerAll(tester, <bool>[true, false, true, true]);
      expect(find.text('Unfinished round: you are ahead'), findsOneWidget);
      expect(sessionSeconds(), greaterThanOrEqualTo(6));

      // Extend without the game: none on the card, and the session time
      // starts again.
      await tester.tap(find.text('Extend session'));
      await settleAfterIo(tester);
      await chooseGame(tester, 'None');
      await tester.tap(find.text('Start session'));
      await settleAfterIo(tester);
      expect(question(), 'q1');
      expect(find.byKey(_strip), findsNothing);
      // Started again: only the settling since the start has counted.
      expect(sessionSeconds(), lessThanOrEqualTo(3));
      await answerAll(tester, <bool>[true, true, true, true]);
      expect(find.byKey(_gameBox), findsNothing);

      // Extend with Tug of War again: a new game, not the old round.
      await tester.tap(find.text('Extend session'));
      await settleAfterIo(tester);
      await chooseGame(tester, 'Tug of War');
      await tester.tap(find.text('Start session'));
      await settleAfterIo(tester);
      expect(_readsOut(_readout(1, 0, 0, 0, 0)), findsOneWidget);
      // Started again: only the settling since the start has counted.
      expect(sessionSeconds(), lessThanOrEqualTo(3));
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a wrong the wrong-answer ceiling keeps out of the statistics '
      'still pulls the rope', (WidgetTester tester) async {
    await tester.runAsync(() async {
      writeSettings(GameChoice.tugOfWar, holdBackEveryWrong: true);
      await openDeck(tester);
      await startSession(tester);
      await reveal(tester, right: false);
      await pressContinue(tester);
      expect(<int>[
        for (final (int, DirectionStats, DirectionStats) unit
            in statistics(tester))
          unit.$2.attempts + unit.$3.attempts,
      ].fold<int>(0, (int sum, int n) => sum + n), 0);
      expect(_readsOut(_readout(1, 1, 0, 0, 0)), findsOneWidget);
      expect(rope(tester), -1);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('the game choice is remembered for Learn with last settings', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      writeSettings(GameChoice.none);
      await openDeck(tester);
      await pickMenuItem(tester, 'Learn', 'Practice setup');
      await tester.tap(find.byType(DropdownButtonFormField<GameChoice>));
      await settle(tester);
      await tester.tap(find.text('Tug of War').last);
      await settleAfterIo(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settleAfterIo(tester);
      final Object? saved =
          (jsonDecode(File(settingsPath).readAsStringSync())
              as Map<String, Object?>)['game'];
      expect(saved, 'tugOfWar');

      // The next program start.
      await openDeck(tester);
      await pickMenuItem(tester, 'Learn', 'Learn with last settings');
      expect(question(), 'q1');
      expect(find.byKey(_strip), findsOneWidget);
      expect(_readsOut(_readout(1, 0, 0, 0, 0)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('the completion view keeps the pill row, then the message with '
      'Extend session, then the game box', (WidgetTester tester) async {
    await tester.runAsync(() async {
      File(deckPath).writeAsStringSync(encodeDeckJson(_deck(6)));
      writeSettings(GameChoice.tugOfWar);
      await openDeck(tester);
      await startSession(tester);
      // The pill row as the session shows it, just before the last answer.
      await answerAll(tester, <bool>[true, true, true, true, false]);
      final List<String> sessionPills = _pillTexts(tester);
      expect(sessionPills, isNotEmpty);
      await answerAll(tester, <bool>[false]);
      expect(question(), isNull);

      // Four correct won round 1; two wrong left round 2 unfinished, behind.
      expect(find.byKey(_strip), findsNothing);
      expect(find.byKey(_pills), findsOneWidget);
      expect(
        _pillTexts(tester).where((String t) => t.startsWith('Attempts')),
        <String>['Attempts: 6'],
      );
      expect(_pillTexts(tester).length, sessionPills.length);
      expect(find.byKey(_gameBox), findsOneWidget);
      String? inBox(String text) => find
              .descendant(of: find.byKey(_gameBox), matching: find.text(text))
              .evaluate()
              .isEmpty
          ? null
          : text;
      expect(inBox('Game: Tug of War'), isNotNull);
      expect(inBox('Rounds won: 1'), isNotNull);
      expect(inBox('Rounds lost: 0'), isNotNull);
      expect(inBox('Rounds drawn: 0'), isNotNull);
      expect(inBox('Unfinished round: you are behind'), isNotNull);

      // In order: pills, the message and Extend session, then the box.
      final double pillsBottom = tester.getRect(find.byKey(_pills)).bottom;
      final Rect extend = tester.getRect(find.text('Extend session'));
      expect(pillsBottom, lessThan(extend.top));
      expect(extend.bottom, lessThan(tester.getRect(find.byKey(_gameBox)).top));
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Extend session after a mid-round end carries on the same round',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      writeSettings(GameChoice.tugOfWar);
      await openDeck(tester);
      await startSession(tester);
      await answerAll(tester, <bool>[true, false, true, true]);
      expect(question(), isNull);
      expect(find.text('Unfinished round: you are ahead'), findsOneWidget);
      expect(find.text('Rounds won: 0'), findsOneWidget);

      await tester.tap(find.text('Extend session'));
      await settleAfterIo(tester);
      await tester.tap(find.text('Start session'));
      await settleAfterIo(tester);
      expect(question(), 'q1');
      // The same round, its four ratings still counted.
      expect(_readsOut(_readout(1, 4, 0, 0, 0)), findsOneWidget);
      expect(rope(tester), 2);
      await answerAll(tester, <bool>[true]);
      expect(_readsOut(_readout(1, 5, 0, 0, 0)), findsOneWidget);
      // The rope stands at +3: one more correct reaches the win line.
      await answerAll(tester, <bool>[true]);
      expect(_readsOut(_readout(2, 0, 1, 0, 0)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('with Game: None the completion view shows the pill row and no '
      'game box', (WidgetTester tester) async {
    await tester.runAsync(() async {
      writeSettings(GameChoice.none);
      await openDeck(tester);
      await startSession(tester);
      await answerAll(tester, <bool>[true, false, true, true]);
      expect(question(), isNull);
      expect(find.text('Extend session'), findsOneWidget);
      expect(find.byKey(_pills), findsOneWidget);
      expect(
        _pillTexts(tester).where((String t) => t.startsWith('Attempts')),
        <String>['Attempts: 4'],
      );
      expect(find.byKey(_gameBox), findsNothing);
      expect(find.textContaining('Rounds'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Options ▸ Games switches animation and the compact strip, and '
      'the next start keeps both', (WidgetTester tester) async {
    await tester.runAsync(() async {
      TugOfWarStrip strip() => tester.widget<TugOfWarStrip>(find.byKey(_strip));
      final Finder picture = find.descendant(
        of: find.byKey(_strip),
        matching: find.byType(TugOfWarPicture),
      );

      /// Flips both switches of Options ▸ Games and confirms.
      Future<void> flipBoth() async {
        await pickMenuItem(tester, 'Options', 'Games...');
        expect(find.text('Games'), findsOneWidget);
        await tester.tap(find.text('Animate games'));
        await settle(tester);
        await tester.tap(find.text('Compact game strip'));
        await settle(tester);
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('OK'),
          ),
        );
        await settleAfterIo(tester);
      }

      writeSettings(GameChoice.tugOfWar);
      await openDeck(tester);
      await startSession(tester);
      expect(strip().animate, isTrue);
      expect(strip().compact, isFalse);
      expect(picture, findsOneWidget);

      await flipBoth();
      // The session goes on, its strip now one line in a window that has
      // room for the picture.
      expect(question(), 'q1');
      expect(strip().animate, isFalse);
      expect(strip().compact, isTrue);
      expect(picture, findsNothing);
      expect(_readsOut(_readout(1, 0, 0, 0, 0)), findsOneWidget);
      expect(prefs.animateGames, isFalse);
      expect(prefs.compactGameStrip, isTrue);

      // The next program start, on the same preferences.
      await openDeck(tester);
      await startSession(tester);
      expect(strip().animate, isFalse);
      expect(strip().compact, isTrue);
      expect(picture, findsNothing);

      // Cancel changes nothing.
      await pickMenuItem(tester, 'Options', 'Games...');
      await tester.tap(find.text('Animate games'));
      await settle(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Cancel'),
        ),
      );
      await settleAfterIo(tester);
      expect(strip().animate, isFalse);
      expect(prefs.animateGames, isFalse);

      await flipBoth();
      expect(strip().animate, isTrue);
      expect(strip().compact, isFalse);
      expect(picture, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Options ▸ Games sets the picture size, which waits while the '
      'strip is compact, and the next start keeps it', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      TugOfWarStrip strip() => tester.widget<TugOfWarStrip>(find.byKey(_strip));
      DropdownButtonFormField<GamePictureSize> sizeField() =>
          tester.widget<DropdownButtonFormField<GamePictureSize>>(
            find.byKey(const Key('gamesPictureSize')),
          );
      Future<void> pressOk() async {
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('OK'),
          ),
        );
        await settleAfterIo(tester);
      }

      writeSettings(GameChoice.tugOfWar);
      await openDeck(tester);
      await startSession(tester);
      expect(strip().sizing, same(GameStripSizing.small));

      await pickMenuItem(tester, 'Options', 'Games...');
      expect(find.text('Picture size'), findsOneWidget);
      expect(sizeField().onChanged, isNotNull);
      await tester.tap(find.byKey(const Key('gamesPictureSize')));
      await settle(tester);
      await tester.tap(find.text('Large').last);
      await settle(tester);
      await pressOk();
      // The running session's strip takes it at once.
      expect(question(), 'q1');
      expect(strip().sizing, same(GameStripSizing.large));
      expect(prefs.gamePictureSize, GamePictureSize.large);
      // Large needs an 840 px session view: this one steps down to Medium.
      expect(
        tester
            .getSize(
              find.descendant(
                of: find.byKey(_strip),
                matching: find.byType(TugOfWarPicture),
              ),
            )
            .height,
        40,
      );

      // Compact draws no picture: the size has nothing to say meanwhile.
      await pickMenuItem(tester, 'Options', 'Games...');
      await tester.tap(find.text('Compact game strip'));
      await settle(tester);
      expect(sizeField().onChanged, isNull);
      await pressOk();
      expect(strip().compact, isTrue);
      expect(prefs.gamePictureSize, GamePictureSize.large);

      // The next program start, on the same preferences.
      await openDeck(tester);
      await startSession(tester);
      expect(strip().sizing, same(GameStripSizing.large));
      expect(tester.takeException(), isNull);
    });
  });

  // With centring off the session is framed too, held at the window's start.
  for (final bool centred in <bool>[true, false]) {
    testWidgets('a session ${centred ? 'in the centred' : 'at the start-held'} '
        'content frame survives the window narrowing below the frame and '
        'widening past it again', (
      WidgetTester tester,
    ) async {
      await tester.runAsync(() async {
        prefs.setContentFrameEnabled(centred);
        writeSettings(GameChoice.tugOfWar);
        await openDeck(tester);
        tester.view.physicalSize = const Size(1800, 800);
        await settle(tester);
        await startSession(tester);
        await reveal(tester, right: true);
        await pressContinue(tester);
        final String? asked = question();
        expect(asked, 'q2');

        final double frame = frameWidth(tester);
        // One window either side of the frame, or the test proves nothing.
        // The deck is narrower than the wide window, or the test proves nothing.
        expect(frame, lessThan(1800 - 200));
        for (final double width in <double>[frame - 150, 1800]) {
          tester.view.physicalSize = Size(width, 800);
          await settle(tester);
          expect(question(), asked, reason: 'at a $width-wide window');
          expect(find.text('Check'), findsOneWidget, reason: 'at $width');
          expect(find.byKey(_strip), findsOneWidget, reason: 'at $width');
          expect(find.text('Start session'), findsNothing, reason: 'at $width');
          expect(
            find.byKey(_pills),
            findsOneWidget,
            reason: 'the session, not its setup, at $width',
          );
        }
        expect(tester.takeException(), isNull);
      });
    });
  }

  // The other stateful screens under the frame hold their edits in State too:
  // an unsaved unit, a mask being changed, a Lexicon search being typed.
  for (final (String screen, Type page, String? menu, String item)
      in const <(String, Type, String?, String)>[
        ('Unit Editor', UnitEditorPage, 'Edit', 'Unit editor'),
        ('Mask Editor', MaskEditorPage, 'Edit', 'Mask Editor'),
        ('Lexicon', LexiconPage, null, 'Lexicon'),
      ]) {
    testWidgets('typing in the $screen survives the window crossing the '
        'centred content frame, both ways', (WidgetTester tester) async {
      await tester.runAsync(() async {
        prefs.setContentFrameEnabled(true);
        writeSettings(GameChoice.none);
        await openDeck(tester);
        tester.view.physicalSize = const Size(2400, 900);
        await settle(tester);
        if (menu == null) {
          await tester.tap(find.text(item).first);
          await settleAfterIo(tester);
        } else {
          await pickMenuItem(tester, menu, item);
        }
        if (page == MaskEditorPage) {
          // The fixture deck has no mask file yet; the Mask Editor offers to
          // create one from the deck first.
          expect(find.text('Please confirm'), findsOneWidget);
          await tester.tap(find.text('Continue'));
          await settleAfterIo(tester);
        }
        const String typed = 'unsaved edit';
        await tester.enterText(find.byType(TextField).first, typed);
        await settle(tester);
        expect(find.text(typed), findsOneWidget);
        // The editors write each keystroke through to the shell, so their
        // text alone would survive a remount; their State would not.
        final State original = tester.state(find.byType(page));

        final double frame = tester
            .widget<ContentFrame>(find.byType(ContentFrame))
            .maxWidth;
        expect(frame, lessThan(2400 - 200));
        for (final double width in <double>[frame - 100, 2400]) {
          tester.view.physicalSize = Size(width, 900);
          await settle(tester);
          expect(
            find.text(typed),
            findsOneWidget,
            reason: 'the $screen at a $width-wide window',
          );
          expect(
            tester.state(find.byType(page)),
            same(original),
            reason: 'the $screen kept, not rebuilt, at $width',
          );
        }
        expect(tester.takeException(), isNull);
      });
    });
  }

  for (final bool framed in <bool>[false, true]) {
    testWidgets('the strip keeps to the card\'s edges in a wide window, '
        '${framed ? 'in' : 'without'} the centred content frame', (
      WidgetTester tester,
    ) async {
      await tester.runAsync(() async {
        prefs.setContentFrameEnabled(framed);
        writeSettings(GameChoice.tugOfWar);
        await openDeck(tester);
        await startSession(tester);
        tester.view.physicalSize = const Size(1800, 800);
        await settle(tester);

        final double frame = frameWidth(tester);
        // The deck is narrower than the window, or the test proves nothing.
        expect(frame, lessThan(1800 - 200));
        final Rect strip = tester.getRect(find.byKey(_strip));
        final Rect pills = tester.getRect(find.byKey(_pills));
        final Rect field = tester.getRect(find.byType(TextField).first);
        // It starts where the pills and the card start, and is as wide as
        // the frame leaves the card: never centred on the window, so the
        // picture stands over the card.
        expect(strip.left, pills.left);
        expect(
          strip.width,
          closeTo(frame - LearnAnywhereTokens.contentFrameMargin, 0.001),
        );
        expect(strip.right, greaterThan(field.left));
        expect(strip.center.dx, lessThan(framed ? 900 : 1800 / 2 - 200));
        expect(
          find.descendant(
            of: find.byKey(_strip),
            matching: find.byType(TugOfWarPicture),
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    });
  }

  /// Fails unless every text, button and field on [page] ends by [right].
  void expectNothingPast(WidgetTester tester, Type page, double right) {
    final Rect screen = tester.getRect(find.byType(page));
    expect(screen.left, 0, reason: '$page starts at the window\'s start');
    expect(screen.right, lessThanOrEqualTo(right), reason: '$page itself');
    for (final Finder parts in <Finder>[
      find.descendant(of: find.byType(page), matching: find.byType(Text)),
      find.descendant(
        of: find.byType(page),
        matching: find.byWidgetPredicate(
          (Widget widget) =>
              widget is ButtonStyleButton || widget is TextField,
        ),
      ),
    ]) {
      for (final Element part in parts.evaluate()) {
        final RenderBox box = part.renderObject! as RenderBox;
        final double end = box.localToGlobal(Offset(box.size.width, 0)).dx;
        expect(
          end,
          lessThanOrEqualTo(right + 0.001),
          reason: '${part.widget} on $page',
        );
      }
    }
  }

  testWidgets('without the centred frame, the session keeps to the deck '
      'width at the window\'s start, game strip and all', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      prefs.setContentFrameEnabled(false);
      writeSettings(GameChoice.tugOfWar, showSessionTime: true);
      await openDeck(tester);
      tester.view.physicalSize = const Size(2400, 900);
      await settle(tester);

      await pickMenuItem(tester, 'Learn', 'Practice setup');
      final double frame = frameWidth(tester);
      // Far narrower than the window, or the test proves nothing.
      expect(frame, lessThan(2400 / 2));
      expectNothingPast(tester, LearnSessionPage, frame);

      await tester.tap(find.text('Start session'));
      await settleAfterIo(tester);
      expect(find.text('Check'), findsOneWidget);
      expectNothingPast(tester, LearnSessionPage, frame);
      expect(
        tester.getRect(find.byKey(_strip)).right,
        lessThanOrEqualTo(frame),
      );
      expect(tester.getRect(find.byKey(_pills)).right, lessThanOrEqualTo(frame));

      // The editor on the same deck keeps the same width and start edge, so
      // the mask does not move between learning and editing.
      final Rect learning = tester.getRect(find.byType(LearnSessionPage));
      await pickMenuItem(tester, 'Edit', 'Unit editor');
      expect(frameWidth(tester), frame);
      expectNothingPast(tester, UnitEditorPage, frame);
      expect(tester.getRect(find.byType(UnitEditorPage)), learning);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('without the centred frame, the Lexicon, Statistics and the '
      'Mask Editor still span the window', (WidgetTester tester) async {
    await tester.runAsync(() async {
      prefs.setContentFrameEnabled(false);
      writeSettings(GameChoice.none);
      await openDeck(tester);
      tester.view.physicalSize = const Size(2400, 900);
      await settle(tester);

      await tester.tap(find.text('Lexicon').first);
      await settleAfterIo(tester);
      expect(tester.getRect(find.byType(LexiconPage)).width, 2400);

      await pickMenuItem(tester, 'Statistics', 'Show statistics');
      expect(tester.getRect(find.byType(StatisticsPage)).width, 2400);

      await pickMenuItem(tester, 'Edit', 'Mask Editor');
      await tester.tap(find.text('Continue'));
      await settleAfterIo(tester);
      expect(tester.getRect(find.byType(MaskEditorPage)).width, 2400);
      expect(tester.takeException(), isNull);
    });
  });
}

/// The texts of the pills in the session's pill row.
List<String> _pillTexts(WidgetTester tester) => <String>[
  for (final Element pill in find
      .descendant(of: find.byKey(_pills), matching: find.byType(Text))
      .evaluate())
    (pill.widget as Text).data ?? '',
];

/// A deck of [count] units asking `qN`, answered by `aN`.
LearningDeck _deck(int count) {
  return LearningDeck(
    mask: const LearningMask(
      maskId: 'm_new_tug-of-war-shell',
      name: 'Sample',
      direction1Label: 'Direction 1',
      direction2Label: 'Direction 2',
      categories: <CategoryDefinition>[
        CategoryDefinition(
          id: 1,
          name: 'Default',
          fields: <FieldDefinition>[
            FieldDefinition(
              id: 0,
              name: 'Question',
              length: 40,
              equalGroup: 0,
              role1: FieldRole.question,
              role2: FieldRole.answer,
            ),
            FieldDefinition(
              id: 1,
              name: 'Answer',
              length: 40,
              equalGroup: 0,
              role1: FieldRole.answer,
              role2: FieldRole.question,
            ),
          ],
        ),
      ],
    ),
    units: <LearningUnit>[
      for (var unit = 1; unit <= count; unit += 1)
        LearningUnit(
          categoryId: 1,
          fields: <int, FieldValue>{
            0: FieldValue.plain('q$unit'),
            1: FieldValue.plain('a$unit'),
          },
        ),
    ],
  );
}
