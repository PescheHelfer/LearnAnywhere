import 'dart:convert';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learn_anywhere_core/core.dart';
import 'package:learn_anywhere_desktop/main.dart';
import 'package:learn_anywhere_desktop/src/file_operations/desktop_file_picker.dart';
import 'package:learn_anywhere_desktop/src/learn/learn_session_page.dart';
import 'package:learn_anywhere_desktop/src/preferences/desktop_prefs.dart';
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
const Key _gameBox = Key('learnGameSummary');
const String _gameChangedNote =
    'The game was changed. Start a new session to play it, or set Game back '
    'to continue.';

/// The counts line: territories claimed, advancing, contested and neutral.
String _counts(int claimed, int advancing, int contested, int neutral) =>
    'Claimed $claimed · Advancing $advancing · Contested $contested · '
    'Neutral $neutral';

/// The strip reading out [text].
Finder _readsOut(String text) =>
    find.descendant(of: find.byKey(_strip), matching: find.text(text));

/// A tooltip reading [text], its swatches aside.
Finder _tooltipReading(String text) => find.byWidgetPredicate(
  (Widget widget) =>
      widget is Text &&
      widget.textSpan?.toPlainText(includePlaceholders: false) == text,
);

/// The tally reading out [text] to a screen reader, inside [of].
Finder _tally(Finder of, String text) => find.descendant(
  of: of,
  matching: find.bySemanticsLabel('Questions: $text'),
);

/// Territory on the session screen: the Game field on Practice setup, the
/// row of territories above the card, and counts that move only on Continue.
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
    temp = Directory.systemTemp.createTempSync('la_territory_');
    settingsPath = p.join(temp.path, 'settings.json');
    deckPath = p.join(temp.path, 'deck.vok');
    File(deckPath).writeAsStringSync(encodeDeckJson(_deck(4)));
    addTearDown(() {
      if (temp.existsSync()) temp.deleteSync(recursive: true);
    });
  });

  /// Once through in the deck's own order unless [mode] says otherwise, so
  /// every question is predictable. Level learning starts at free recall.
  void writeSettings(
    GameChoice game, {
    SessionMode mode = SessionMode.onceThrough,
    bool holdBackEveryWrong = false,
    bool difficultOnly = false,
    int? minCorrect,
  }) {
    File(settingsPath).writeAsStringSync(
      encodeSettingsJson(
        LearnAnywhereSettings(
          mode: mode,
          shuffle: false,
          game: game,
          entryLevelCap: kFreeRecallLevel,
          // A ceiling of 0 keeps every wrong out of the statistics.
          wrongAnswerCeilingEnabled: holdBackEveryWrong,
          wrongAnswerCeiling: holdBackEveryWrong ? 0 : 10,
          difficultOnly: difficultOnly,
          // Mastery waits for this many correct answers, when given.
          minimumCorrectGuardEnabled: minCorrect != null,
          minCorrect: minCorrect ?? 2,
        ),
      ),
    );
  }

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

  /// The question on screen (`q1`…`q12`), or null when no card is shown.
  String? question() {
    for (var unit = 1; unit <= 12; unit += 1) {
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
  FilledButton continueButton(WidgetTester tester) =>
      tester.widget<FilledButton>(
        find.ancestor(
          of: find.text('Continue'),
          matching: find.byWidgetPredicate((Widget w) => w is FilledButton),
        ),
      );

  Future<void> pressContinue(WidgetTester tester) async {
    await tester.tap(find.text('Continue'));
    await settleAfterIo(tester);
  }

  /// Answers the card on screen: correct for `true`, wrong for `false`,
  /// *no count* for null, moving on after it.
  Future<void> answer(WidgetTester tester, bool? right) async {
    await reveal(
      tester,
      right: right ?? false,
      keys: right == null
          ? const <LogicalKeyboardKey>[LogicalKeyboardKey.f7]
          : const <LogicalKeyboardKey>[],
    );
    await pressContinue(tester);
  }

  Future<void> answerAll(WidgetTester tester, List<bool?> right) async {
    for (final bool? each in right) {
      await answer(tester, each);
    }
  }

  /// The counters the shell holds, as the session page is handed them.
  List<(int, DirectionStats, DirectionStats)> statistics(WidgetTester tester) =>
      <(int, DirectionStats, DirectionStats)>[
        for (final UnitStats stats
            in tester
                .widget<LearnSessionPage>(find.byType(LearnSessionPage))
                .statistics)
          (stats.index, stats.direction1, stats.direction2),
      ];

  /// The board the strip shows.
  TerritoryState board(WidgetTester tester) =>
      tester.widget<TerritoryStrip>(find.byKey(_strip)).state;

  /// Each territory's places.
  List<int> places(WidgetTester tester) => <int>[
    for (final Territory territory in board(tester).territories)
      territory.places,
  ];

  /// The units of the questions placed in each territory.
  List<List<int>> placedUnits(WidgetTester tester) => <List<int>>[
    for (final Territory territory in board(tester).territories)
      <int>[
        for (final SessionItem item in territory.questions.keys) item.unitIndex,
      ],
  ];

  Future<void> setEndUnit(WidgetTester tester, int end) async {
    await tester.enterText(find.widgetWithText(TextField, 'End unit'), '$end');
    await settle(tester);
  }

  /// Opens the unit editor (it lands on the last unit) and steps back to the
  /// one-based [unit] of [count].
  Future<void> editUnit(WidgetTester tester, int unit, int count) async {
    await pickMenuItem(tester, 'Edit', 'Unit editor');
    for (var at = count; at > unit; at -= 1) {
      await tester.tap(find.text('Previous'));
      await settle(tester);
    }
  }

  Future<void> deleteUnitInEditor(WidgetTester tester) async {
    await tester.tap(find.text('Delete').first);
    await settle(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Delete'),
      ),
    );
    await settle(tester);
  }

  Future<void> leaveEditorAndContinue(WidgetTester tester) async {
    await tester.tap(find.text('Done'));
    await settleAfterIo(tester);
    await pickMenuItem(tester, 'Learn', 'Continue');
  }

  testWidgets('Territory is offered on Practice setup, remembered, and '
      'started again by Learn with last settings', (WidgetTester tester) async {
    await tester.runAsync(() async {
      writeSettings(GameChoice.none);
      await openDeck(tester);
      await pickMenuItem(tester, 'Learn', 'Practice setup');
      await tester.tap(find.byType(DropdownButtonFormField<GameChoice>));
      await settle(tester);
      // None, Tug of War, Territory, in that order.
      final List<double> tops = <double>[
        for (final String label in <String>['None', 'Tug of War', 'Territory'])
          tester.getRect(find.text(label).last).top,
      ];
      expect(tops, orderedEquals(tops.toList()..sort()));
      await tester.tap(find.text('Territory').last);
      await settleAfterIo(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settleAfterIo(tester);
      final Object? saved =
          (jsonDecode(File(settingsPath).readAsStringSync())
              as Map<String, Object?>)['game'];
      expect(saved, 'territory');

      // The next program start.
      await openDeck(tester);
      await pickMenuItem(tester, 'Learn', 'Learn with last settings');
      expect(question(), 'q1');
      expect(find.byType(TerritoryStrip), findsOneWidget);
      expect(_readsOut(_counts(0, 0, 0, 4)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Once through: the row shows one territory per question and '
      'the counts follow correct, wrong and no count on Continue', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      writeSettings(GameChoice.territory);
      await openDeck(tester);
      await pickMenuItem(tester, 'Learn', 'Practice setup');
      // Not on Practice setup.
      expect(find.byKey(_strip), findsNothing);
      await tester.tap(find.text('Start session'));
      await settleAfterIo(tester);
      expect(find.byKey(_strip), findsOneWidget);
      final Finder row = find.descendant(
        of: find.byKey(_strip),
        matching: find.byType(TerritoryRow),
      );
      expect(row, findsOneWidget);
      expect(
        tester.widget<TerritoryRow>(row).summary.territories,
        hasLength(4),
      );
      // Small, the default, above the card.
      expect(tester.getSize(row).height, 28);
      expect(
        tester.getRect(find.byKey(_strip)).bottom,
        lessThan(tester.getRect(find.byType(TextField).first).top),
      );
      expect(_readsOut(_counts(0, 0, 0, 4)), findsOneWidget);

      await answer(tester, true);
      expect(_readsOut(_counts(1, 0, 0, 3)), findsOneWidget);
      await answer(tester, false);
      expect(_readsOut(_counts(1, 0, 1, 2)), findsOneWidget);
      // A no count places its question, open: the counts stay.
      await answer(tester, null);
      expect(_readsOut(_counts(1, 0, 1, 2)), findsOneWidget);
      // Once through keeps asking mastered questions: no mastery on the board.
      expect(board(tester).showsMastery, isFalse);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('an F5–F7 override counts only as it is continued with', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      writeSettings(GameChoice.territory);
      await openDeck(tester);
      await startSession(tester);
      // Right, rated actually wrong, then no count, then back: correct.
      await reveal(
        tester,
        right: true,
        keys: <LogicalKeyboardKey>[
          LogicalKeyboardKey.f6,
          LogicalKeyboardKey.f7,
          LogicalKeyboardKey.f5,
        ],
      );
      expect(_readsOut(_counts(0, 0, 0, 4)), findsOneWidget);
      await pressContinue(tester);
      expect(_readsOut(_counts(1, 0, 0, 3)), findsOneWidget);

      // Right, but continued with as actually wrong.
      await reveal(
        tester,
        right: true,
        keys: <LogicalKeyboardKey>[LogicalKeyboardKey.f6],
      );
      expect(_readsOut(_counts(1, 0, 0, 3)), findsOneWidget);
      await pressContinue(tester);
      expect(_readsOut(_counts(1, 0, 1, 2)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a wrong the wrong-answer ceiling keeps out of the statistics '
      'still counts as wrong', (WidgetTester tester) async {
    await tester.runAsync(() async {
      writeSettings(GameChoice.territory, holdBackEveryWrong: true);
      await openDeck(tester);
      await startSession(tester);
      await answer(tester, false);
      expect(
        <int>[
          for (final (int, DirectionStats, DirectionStats) unit in statistics(
            tester,
          ))
            unit.$2.attempts + unit.$3.attempts,
        ].fold<int>(0, (int sum, int n) => sum + n),
        0,
      );
      expect(_readsOut(_counts(0, 0, 1, 3)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Endless mode plays Territory by the same rules, a repeat '
      'never adding territory', (WidgetTester tester) async {
    await tester.runAsync(() async {
      writeSettings(GameChoice.territory, mode: SessionMode.practice);
      await openDeck(tester);
      await startSession(tester);
      expect(_readsOut(_counts(0, 0, 0, 4)), findsOneWidget);
      await answerAll(tester, <bool?>[true, false, null, true]);
      expect(_readsOut(_counts(2, 0, 1, 1)), findsOneWidget);
      // The second pass: q1 wrong now, q2 won back.
      expect(question(), 'q1');
      await answer(tester, false);
      expect(_readsOut(_counts(1, 0, 2, 1)), findsOneWidget);
      await answer(tester, true);
      expect(_readsOut(_counts(2, 0, 1, 1)), findsOneWidget);
      expect(
        tester.widget<TerritoryStrip>(find.byKey(_strip)).state.territories,
        hasLength(4),
      );
      // Endless mode keeps asking mastered questions: no mastery on the board.
      expect(board(tester).showsMastery, isFalse);
      expect(tester.takeException(), isNull);
    });
  });

  for (final (SessionMode mode, String name) in <(SessionMode, String)>[
    (SessionMode.superQuery, 'Drill mode'),
    (SessionMode.levelLearning, 'Level learning'),
  ]) {
    testWidgets('$name plays Territory, and a new session lays the board out '
        'only for the questions not yet mastered', (WidgetTester tester) async {
      await tester.runAsync(() async {
        writeSettings(GameChoice.territory, mode: mode);
        await openDeck(tester);
        await startSession(tester);
        expect(_readsOut(_counts(0, 0, 0, 4)), findsOneWidget);
        // One correct masters its question, at the default threshold.
        await answer(tester, true);
        expect(_readsOut(_counts(1, 0, 0, 3)), findsOneWidget);
        await answer(tester, false);
        expect(_readsOut(_counts(1, 0, 1, 2)), findsOneWidget);
        await answer(tester, null);
        expect(_readsOut(_counts(1, 0, 1, 2)), findsOneWidget);

        // Start new session: three questions are left to master.
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await settleAfterIo(tester);
        await pickMenuItem(tester, 'Learn', 'Practice setup');
        await tester.tap(find.text('Start new session'));
        await settleAfterIo(tester);
        expect(question(), isNotNull);
        expect(_readsOut(_counts(0, 0, 0, 3)), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });
  }

  for (final (SessionMode mode, String name) in <(SessionMode, String)>[
    (SessionMode.superQuery, 'Drill mode'),
    (SessionMode.levelLearning, 'Level learning'),
  ]) {
    testWidgets('$name: a correct question stays correct until the '
        'statistics count it mastered, and the board is claimed only when the '
        'session ends', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await tester.runAsync(() async {
        // One question, mastered at its second correct answer (at the
        // default 40 % threshold).
        File(deckPath).writeAsStringSync(encodeDeckJson(_deck(1)));
        writeSettings(GameChoice.territory, mode: mode, minCorrect: 2);
        await openDeck(tester);
        await startSession(tester);
        expect(board(tester).showsMastery, isTrue);

        await answer(tester, true);
        // Correct, not mastered: advancing, the session goes on.
        expect(question(), 'q1');
        expect(_readsOut(_counts(0, 1, 0, 0)), findsOneWidget);
        expect(
          board(tester).territories.single.questions.values.single,
          TerritoryQuestionState.correct,
        );
        expect(
          find.bySemanticsLabel(
            'Territory 1\n1 question\n0 mastered\n1 correct\n0 open\n'
            '0 wrong',
          ),
          findsOneWidget,
        );

        // A wrong between: 1 of 2 is above the threshold, but a wrong never
        // masters. The question is asked again, wrong on a contested board.
        await answer(tester, false);
        expect(question(), 'q1');
        expect(_readsOut(_counts(0, 0, 1, 0)), findsOneWidget);
        expect(
          board(tester).territories.single.questions.values.single,
          TerritoryQuestionState.wrong,
        );

        // The second correct, 2 of 3: mastered, the session ends on a claimed
        // board.
        await answer(tester, true);
        expect(question(), isNull);
        final Finder box = find.byKey(_gameBox);
        expect(
          find.descendant(of: box, matching: find.text(_counts(1, 0, 0, 0))),
          findsOneWidget,
        );
        final TerritoryRow row = tester.widget<TerritoryRow>(
          find.descendant(of: box, matching: find.byType(TerritoryRow)),
        );
        expect(row.summary.showsMastery, isTrue);
        expect(row.summary.territories.single.mastered, 1);
        expect(tester.takeException(), isNull);
      });
      semantics.dispose();
    });
  }

  for (final (SessionMode mode, String name) in <(SessionMode, String)>[
    (SessionMode.superQuery, 'Drill mode'),
    (SessionMode.levelLearning, 'Level learning'),
  ]) {
    testWidgets('$name: a question turns mastered at its threshold while the '
        'session goes on, beside one still only correct', (
      WidgetTester tester,
    ) async {
      await tester.runAsync(() async {
        // Two questions, each mastered at its second correct; the draw never
        // repeats the one just asked while the other is left.
        File(deckPath).writeAsStringSync(encodeDeckJson(_deck(2)));
        writeSettings(GameChoice.territory, mode: mode, minCorrect: 2);
        await openDeck(tester);
        await startSession(tester);
        final String first = question()!;
        await answer(tester, true);
        final String second = question()!;
        expect(second, isNot(first));
        await answer(tester, true);
        // Both correct, neither mastered: two territories advancing.
        expect(_readsOut(_counts(0, 2, 0, 0)), findsOneWidget);

        // The first again: mastered, the second still correct.
        expect(question(), first);
        await answer(tester, true);
        expect(question(), second);
        expect(_readsOut(_counts(1, 1, 0, 0)), findsOneWidget);
        final Map<String, TerritoryQuestionState> states =
            <String, TerritoryQuestionState>{
              for (final Territory territory in board(tester).territories)
                for (final MapEntry<SessionItem, TerritoryQuestionState> entry
                    in territory.questions.entries)
                  'q${entry.key.unitIndex}': entry.value,
            };
        expect(states, <String, TerritoryQuestionState>{
          first: TerritoryQuestionState.mastered,
          second: TerritoryQuestionState.correct,
        });
        // The row draws them so: the strip's board shows mastery.
        expect(
          tester
              .widget<TerritoryRow>(
                find.descendant(
                  of: find.byKey(_strip),
                  matching: find.byType(TerritoryRow),
                ),
              )
              .summary
              .showsMastery,
          isTrue,
        );

        await answer(tester, true);
        expect(question(), isNull);
        expect(
          find.descendant(
            of: find.byKey(_gameBox),
            matching: find.text(_counts(2, 0, 0, 0)),
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    });
  }

  testWidgets('Drill mode: the tally beside the row counts the board\'s '
      'questions per zone, follows each rating, and stays in the completion '
      'box', (WidgetTester tester) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await tester.runAsync(() async {
      // Two questions, each mastered at its second correct answer (at the
      // default 40 % threshold); the draw alternates between them.
      File(deckPath).writeAsStringSync(encodeDeckJson(_deck(2)));
      writeSettings(
        GameChoice.territory,
        mode: SessionMode.superQuery,
        minCorrect: 2,
      );
      await openDeck(tester);
      await startSession(tester);
      final Finder strip = find.byKey(_strip);
      final Finder tally = find.descendant(
        of: strip,
        matching: find.byType(TerritoryTally),
      );
      expect(tally, findsOneWidget);
      expect(
        tester.getRect(tally).left,
        greaterThan(
          tester
              .getRect(
                find.descendant(of: strip, matching: find.byType(TerritoryRow)),
              )
              .right,
        ),
      );
      expect(
        _tally(strip, '0 mastered, 0 correct, 2 open, 0 wrong'),
        findsOneWidget,
      );
      // The visible words, in the zones' order.
      expect(
        <String>[
          for (final Element text
              in find
                  .descendant(of: tally, matching: find.byType(Text))
                  .evaluate())
            (text.widget as Text).data!,
        ],
        <String>['0', 'mastered', '0', 'correct', '2', 'open', '0', 'wrong'],
      );

      await answer(tester, true);
      expect(
        _tally(strip, '0 mastered, 1 correct, 1 open, 0 wrong'),
        findsOneWidget,
      );
      await answer(tester, false);
      expect(
        _tally(strip, '0 mastered, 1 correct, 0 open, 1 wrong'),
        findsOneWidget,
      );
      // The first again: its second correct masters it.
      await answer(tester, true);
      expect(
        _tally(strip, '1 mastered, 0 correct, 0 open, 1 wrong'),
        findsOneWidget,
      );
      // The second's first correct, after its wrong: not mastered yet.
      await answer(tester, true);
      expect(
        _tally(strip, '1 mastered, 1 correct, 0 open, 0 wrong'),
        findsOneWidget,
      );
      await answer(tester, true);
      expect(question(), isNull);
      expect(
        _tally(find.byKey(_gameBox), '2 mastered, 0 correct, 0 open, 0 wrong'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
    semantics.dispose();
  });

  testWidgets('Extend session keeps the board; another game starts afresh', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      writeSettings(GameChoice.territory);
      await openDeck(tester);
      await startSession(tester);
      await answerAll(tester, <bool?>[true, false, true, true]);
      expect(question(), isNull);

      await tester.tap(find.text('Extend session'));
      await settleAfterIo(tester);
      await tester.tap(find.text('Start session'));
      await settleAfterIo(tester);
      expect(question(), 'q1');
      // The same board, its ratings still counted.
      expect(_readsOut(_counts(3, 0, 1, 0)), findsOneWidget);
      // A claimed question answered wrong, a wrong one won back.
      await answer(tester, false);
      expect(_readsOut(_counts(2, 0, 2, 0)), findsOneWidget);
      await answer(tester, true);
      expect(_readsOut(_counts(3, 0, 1, 0)), findsOneWidget);
      await answerAll(tester, <bool?>[true, true]);
      expect(question(), isNull);

      // Extend with Tug of War: a new game.
      await tester.tap(find.text('Extend session'));
      await settleAfterIo(tester);
      await chooseGame(tester, 'Tug of War');
      await tester.tap(find.text('Start session'));
      await settleAfterIo(tester);
      expect(find.byType(TugOfWarStrip), findsOneWidget);
      expect(find.byType(TerritoryStrip), findsNothing);
      await answerAll(tester, <bool?>[true, true, true, true]);
      // Tug of War's box, with its rounds and no row.
      expect(
        find.descendant(
          of: find.byKey(_gameBox),
          matching: find.text('Game: Tug of War'),
        ),
        findsOneWidget,
      );
      expect(find.text('Rounds won: 1'), findsOneWidget);
      expect(find.byType(TerritoryRow), findsNothing);

      // Extend with Territory again: a fresh board, not the old one.
      await tester.tap(find.text('Extend session'));
      await settleAfterIo(tester);
      await chooseGame(tester, 'Territory');
      await tester.tap(find.text('Start session'));
      await settleAfterIo(tester);
      expect(_readsOut(_counts(0, 0, 0, 4)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Continue stays blocked while the game is changed on Practice '
      'setup, and the board survives the detour', (WidgetTester tester) async {
    await tester.runAsync(() async {
      writeSettings(GameChoice.territory);
      await openDeck(tester);
      await startSession(tester);
      await answerAll(tester, <bool?>[true, false]);
      expect(_readsOut(_counts(1, 0, 1, 2)), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settleAfterIo(tester);
      await pickMenuItem(tester, 'Learn', 'Practice setup');
      for (final String other in <String>['None', 'Tug of War']) {
        await chooseGame(tester, other);
        expect(continueButton(tester).onPressed, isNull);
        expect(find.text(_gameChangedNote), findsOneWidget);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.f3);
      await settleAfterIo(tester);
      expect(question(), isNull);

      await chooseGame(tester, 'Territory');
      expect(find.text(_gameChangedNote), findsNothing);
      expect(continueButton(tester).onPressed, isNotNull);
      await tester.tap(find.text('Continue'));
      await settleAfterIo(tester);
      expect(question(), 'q3');
      expect(_readsOut(_counts(1, 0, 1, 2)), findsOneWidget);
      await answer(tester, true);
      expect(_readsOut(_counts(2, 0, 1, 1)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('the next card arrives at once, while the row still moves', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      writeSettings(GameChoice.territory);
      await openDeck(tester);
      await startSession(tester);
      expect(question(), 'q1');
      await reveal(tester, right: true);
      await tester.tap(find.text('Continue'));
      // One frame: the next card and the new counts are there.
      await tester.pump();
      expect(question(), 'q2');
      expect(_readsOut(_counts(1, 0, 0, 3)), findsOneWidget);
      // The row is only setting off: q1's territory lights up green.
      await tester.pump(const Duration(milliseconds: 16));
      final TerritoryRow row = tester.widget<TerritoryRow>(
        find.byType(TerritoryRow),
      );
      expect(row.glow?.territory, 0);
      expect(row.glow?.rating, AttemptRating.correct);
      expect(row.progress, lessThan(1));
      // The card can be answered before the row has caught up.
      await tester.enterText(find.byType(TextField).first, 'a2');
      await tester.pump(const Duration(milliseconds: 16));
      expect(
        tester.widget<TerritoryRow>(find.byType(TerritoryRow)).glow,
        isNotNull,
      );
      // A segment later it rests, the typed answer untouched.
      await tester.pump(const Duration(milliseconds: 350));
      expect(
        tester.widget<TerritoryRow>(find.byType(TerritoryRow)).glow,
        isNull,
      );
      expect(find.text('a2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a compact strip reads the counts line alone', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      writeSettings(GameChoice.territory);
      await openDeck(tester);
      await startSession(tester);
      tester.view.physicalSize = const Size(1280, 480);
      await settle(tester);
      expect(find.byType(TerritoryRow), findsNothing);
      expect(_readsOut(_counts(0, 0, 0, 4)), findsOneWidget);
      tester.view.physicalSize = const Size(1280, 800);
      await settle(tester);
      expect(find.byType(TerritoryRow), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('the strip keeps to the card\'s edges, and a scrolling '
      'multi-field card does not move it', (WidgetTester tester) async {
    await tester.runAsync(() async {
      File(deckPath).writeAsStringSync(encodeDeckJson(_tallDeck()));
      writeSettings(GameChoice.territory);
      await openDeck(tester);
      await startSession(tester);
      tester.view.physicalSize = const Size(1280, 680);
      await settle(tester);

      final Finder row = find.descendant(
        of: find.byKey(_strip),
        matching: find.byType(TerritoryRow),
      );
      expect(row, findsOneWidget);
      expect(tester.getSize(row).height, 28);
      final Rect strip = tester.getRect(find.byKey(_strip));
      final Rect pills = tester.getRect(
        find.byKey(const Key('learnStatPills')),
      );
      // The row starts where the card's content starts.
      expect(strip.left, pills.left);
      expect(tester.getRect(row).left, strip.left);
      expect(
        find.descendant(
          of: find.byKey(_strip),
          matching: find.byType(ColoredBox),
        ),
        findsNothing,
      );

      final Finder field = find.byType(TextField).first;
      final double fieldTop = tester.getRect(field).top;
      expect(find.byType(TextField), findsNWidgets(12));
      await tester.drag(
        find
            .ancestor(of: field, matching: find.byType(SingleChildScrollView))
            .first,
        const Offset(0, -300),
      );
      await settle(tester);
      // The card moved under the strip; the strip did not.
      expect(tester.getRect(field).top, lessThan(fieldTop));
      expect(tester.getRect(find.byKey(_strip)), strip);
      expect(tester.getSize(row).height, 28);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('with the pointer over a territory its tooltip shows and the '
      'rating keys still work; Tab from the answer field never lands on a '
      'territory', (WidgetTester tester) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await tester.runAsync(() async {
      writeSettings(GameChoice.territory);
      await openDeck(tester);
      await startSession(tester);
      // Four questions: four territories of one.
      final Finder first = find.descendant(
        of: find.byKey(_strip),
        matching: find.bySemanticsLabel(RegExp('^Territory 1\n')),
      );
      expect(first, findsOneWidget);
      final TestGesture mouse = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
      );
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(first));
      await settle(tester);
      expect(
        _tooltipReading('Territory 1\n1 question\n0 correct\n1 open\n0 wrong'),
        findsOneWidget,
      );

      // Check, actually wrong, Continue: all from the keyboard, the pointer
      // resting on the row.
      await reveal(
        tester,
        right: true,
        keys: <LogicalKeyboardKey>[LogicalKeyboardKey.f6],
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settleAfterIo(tester);
      expect(question(), 'q2');
      expect(_readsOut(_counts(0, 0, 1, 3)), findsOneWidget);
      expect(
        _tooltipReading('Territory 1\n1 question\n0 correct\n0 open\n1 wrong'),
        findsOneWidget,
      );

      // Tab on from the answer field, round the whole screen.
      await tester.showKeyboard(find.byType(TextField).first);
      await settle(tester);
      for (var press = 0; press < 12; press += 1) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await settle(tester);
        final BuildContext? focused =
            FocusManager.instance.primaryFocus?.context;
        expect(focused, isNotNull);
        expect(
          focused!.findAncestorWidgetOfExactType<TerritoryStrip>(),
          isNull,
          reason: 'Tab $press',
        );
      }
      expect(tester.takeException(), isNull);
    });
    semantics.dispose();
  });

  testWidgets('the completion view shows the final row and its counts in a '
      'box titled with the game, its tooltips working', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await tester.runAsync(() async {
      writeSettings(GameChoice.territory);
      await openDeck(tester);
      await startSession(tester);
      await answerAll(tester, <bool?>[true, false, true, true]);
      expect(question(), isNull);
      expect(find.byKey(_strip), findsNothing);

      final Finder box = find.byKey(_gameBox);
      expect(box, findsOneWidget);
      Finder inBox(Finder finder) => find.descendant(of: box, matching: finder);
      expect(inBox(find.text('Game: Territory')), findsOneWidget);
      final Finder row = inBox(find.byType(TerritoryRow));
      expect(row, findsOneWidget);
      expect(
        tester.widget<TerritoryRow>(row).summary.territories,
        hasLength(4),
      );
      // Medium, standing still.
      expect(tester.getSize(row).height, 40);
      expect(tester.widget<TerritoryRow>(row).glow, isNull);
      expect(inBox(find.text(_counts(3, 0, 1, 0))), findsOneWidget);
      expect(
        tester.getRect(row).bottom,
        lessThanOrEqualTo(
          tester.getRect(inBox(find.text(_counts(3, 0, 1, 0)))).top,
        ),
      );
      // Under the message and Extend session.
      expect(
        tester.getRect(find.text('Extend session')).bottom,
        lessThan(tester.getRect(box).top),
      );

      // The second territory, the one answered wrong.
      final Finder second = inBox(
        find.bySemanticsLabel(RegExp('^Territory 2\n')),
      );
      expect(second, findsOneWidget);
      final TestGesture mouse = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
      );
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(second));
      await settle(tester);
      expect(
        _tooltipReading('Territory 2\n1 question\n0 correct\n0 open\n1 wrong'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
    semantics.dispose();
  });

  testWidgets('a completion box too narrow for the Medium row shows the '
      'compact line', (WidgetTester tester) async {
    await tester.runAsync(() async {
      File(deckPath).writeAsStringSync(encodeDeckJson(_deck(12)));
      writeSettings(GameChoice.territory);
      await openDeck(tester);
      await startSession(tester);
      await answerAll(tester, List<bool?>.filled(12, true));
      expect(question(), isNull);
      final Finder box = find.byKey(_gameBox);
      expect(
        find.descendant(of: box, matching: find.byType(TerritoryRow)),
        findsOneWidget,
      );
      tester.view.physicalSize = const Size(400, 800);
      await settle(tester);
      expect(
        find.descendant(of: box, matching: find.byType(TerritoryRow)),
        findsNothing,
      );
      expect(
        find.descendant(of: box, matching: find.byType(TerritoryCompactLine)),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('nothing about the game reaches the deck or the statistics', (
    WidgetTester tester,
  ) async {
    final String deckBefore = File(deckPath).readAsStringSync();

    /// Plays the four questions with one fixed set of ratings.
    Future<List<(int, DirectionStats, DirectionStats)>> play(
      GameChoice game,
    ) async {
      writeSettings(game);
      await openDeck(tester);
      await startSession(tester);
      await answerAll(tester, <bool?>[true, false, null, true]);
      expect(question(), isNull);
      return statistics(tester);
    }

    await tester.runAsync(() async {
      final List<(int, DirectionStats, DirectionStats)> withoutGame =
          await play(GameChoice.none);
      final List<(int, DirectionStats, DirectionStats)> withGame = await play(
        GameChoice.territory,
      );
      expect(withoutGame, isNotEmpty);
      expect(withGame, withoutGame);
      expect(File(deckPath).readAsStringSync(), deckBefore);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Extend session with a wider range adds territories while '
      'there are fewer than ten', (WidgetTester tester) async {
    File(deckPath).writeAsStringSync(encodeDeckJson(_deck(6)));
    await tester.runAsync(() async {
      writeSettings(GameChoice.territory);
      await openDeck(tester);
      await pickMenuItem(tester, 'Learn', 'Practice setup');
      await setEndUnit(tester, 3);
      await tester.tap(find.text('Start session'));
      await settleAfterIo(tester);
      expect(places(tester), <int>[1, 1, 1]);
      await answerAll(tester, <bool?>[true, false, true]);
      expect(question(), isNull);

      await tester.tap(find.text('Extend session'));
      await settleAfterIo(tester);
      await setEndUnit(tester, 5);
      await tester.tap(find.text('Start session'));
      await settleAfterIo(tester);
      // Two new territories after the three placed, which stay as they were.
      expect(places(tester), <int>[1, 1, 1, 1, 1]);
      expect(placedUnits(tester).take(3), <List<int>>[
        <int>[1],
        <int>[2],
        <int>[3],
      ]);
      expect(_readsOut(_counts(2, 0, 1, 2)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Extend session with a wider range at ten territories adds '
      'places to the smallest', (WidgetTester tester) async {
    File(deckPath).writeAsStringSync(encodeDeckJson(_deck(12)));
    await tester.runAsync(() async {
      writeSettings(GameChoice.territory);
      await openDeck(tester);
      await pickMenuItem(tester, 'Learn', 'Practice setup');
      await setEndUnit(tester, 10);
      await tester.tap(find.text('Start session'));
      await settleAfterIo(tester);
      await answerAll(tester, List<bool?>.filled(10, true));
      expect(question(), isNull);

      await tester.tap(find.text('Extend session'));
      await settleAfterIo(tester);
      await setEndUnit(tester, 12);
      await tester.tap(find.text('Start session'));
      await settleAfterIo(tester);
      expect(places(tester), <int>[2, 2, 1, 1, 1, 1, 1, 1, 1, 1]);
      // The two that grew are no longer fully claimed.
      expect(_readsOut(_counts(8, 2, 0, 0)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Continue after an edited setup: a wider range adds its '
      'questions at the next draw', (WidgetTester tester) async {
    await tester.runAsync(() async {
      writeSettings(GameChoice.territory);
      await openDeck(tester);
      await pickMenuItem(tester, 'Learn', 'Practice setup');
      await setEndUnit(tester, 2);
      await tester.tap(find.text('Start session'));
      await settleAfterIo(tester);
      await answer(tester, true);
      expect(places(tester), <int>[1, 1]);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settleAfterIo(tester);
      await pickMenuItem(tester, 'Learn', 'Practice setup');
      await setEndUnit(tester, 4);
      await pressContinue(tester);
      expect(question(), 'q2');
      await answer(tester, false);
      expect(places(tester), <int>[1, 1, 1, 1]);
      expect(_readsOut(_counts(1, 0, 1, 2)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Continue after a mode change follows what the new mode can '
      'ask', (WidgetTester tester) async {
    await tester.runAsync(() async {
      writeSettings(GameChoice.territory, mode: SessionMode.superQuery);
      await openDeck(tester);
      await startSession(tester);
      // One correct masters its question.
      await answer(tester, true);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settleAfterIo(tester);
      await pickMenuItem(tester, 'Learn', 'Practice setup');
      await tester.tap(find.text('Start new session'));
      await settleAfterIo(tester);
      // Drill mode lays the board out for the three not yet mastered.
      expect(places(tester), <int>[1, 1, 1]);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settleAfterIo(tester);
      await pickMenuItem(tester, 'Learn', 'Practice setup');
      await tester.tap(find.text('Drill mode'));
      await settle(tester);
      await tester.tap(find.text('Endless mode').last);
      await settle(tester);
      await pressContinue(tester);
      // Endless mode asks the mastered question too.
      expect(question(), isNotNull);
      expect(places(tester), <int>[1, 1, 1, 1]);
      expect(_readsOut(_counts(0, 0, 0, 4)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Difficult units only: flagging adds places, unflagging gives '
      'back the place of a question never rated', (WidgetTester tester) async {
    File(
      deckPath,
    ).writeAsStringSync(encodeDeckJson(_deck(4, difficult: <int>{1, 2})));
    await tester.runAsync(() async {
      writeSettings(
        GameChoice.territory,
        mode: SessionMode.practice,
        difficultOnly: true,
      );
      await openDeck(tester);
      await startSession(tester);
      expect(places(tester), <int>[1, 1]);
      expect(question(), 'q1');

      // Flag units 3 and 4 during a break.
      await pickMenuItem(tester, 'Edit', 'Unit editor');
      await tester.sendKeyEvent(LogicalKeyboardKey.f12);
      await settle(tester);
      await tester.tap(find.text('Previous'));
      await settle(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.f12);
      await settle(tester);
      await leaveEditorAndContinue(tester);
      expect(question(), 'q1');
      await answer(tester, true);
      expect(places(tester), <int>[1, 1, 1, 1]);
      expect(_readsOut(_counts(1, 0, 0, 3)), findsOneWidget);

      // Unflag unit 4, never rated, and unit 1, rated: only unit 4 gives its
      // place back.
      expect(question(), 'q2');
      await editUnit(tester, 4, 4);
      await tester.sendKeyEvent(LogicalKeyboardKey.f12);
      await settle(tester);
      for (var i = 0; i < 3; i += 1) {
        await tester.tap(find.text('Previous'));
        await settle(tester);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.f12);
      await settle(tester);
      await leaveEditorAndContinue(tester);
      await answer(tester, false);
      expect(places(tester), <int>[1, 1, 1]);
      expect(placedUnits(tester), <List<int>>[
        <int>[1],
        <int>[2],
        <int>[],
      ]);
      expect(_readsOut(_counts(1, 0, 1, 1)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('deck edits during a break: a unit inserted ahead moves '
      'nothing, an edited unit keeps its place and state', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      writeSettings(GameChoice.territory);
      await openDeck(tester);
      await startSession(tester);
      await answerAll(tester, <bool?>[true, false]);
      expect(question(), 'q3');

      await editUnit(tester, 1, 4);
      await tester.tap(find.text('Insert before'));
      await settle(tester);
      await tester.enterText(_editorInput('Question'), 'q9');
      await tester.enterText(_editorInput('Answer'), 'a9');
      await settle(tester);
      // On to the wrong one, q2, now unit 3.
      for (var i = 0; i < 2; i += 1) {
        await tester.tap(find.text('Next'));
        await settle(tester);
      }
      await tester.enterText(_editorInput('Question'), 'q2 fixed');
      await tester.enterText(_editorInput('Answer'), 'a2 fixed');
      await settle(tester);
      await leaveEditorAndContinue(tester);

      expect(question(), 'q3');
      expect(places(tester), <int>[1, 1, 1, 1]);
      expect(placedUnits(tester), <List<int>>[
        <int>[2],
        <int>[3],
        <int>[],
        <int>[],
      ]);
      expect(_readsOut(_counts(1, 0, 1, 2)), findsOneWidget);
      await answerAll(tester, <bool?>[true, true]);
      expect(question(), isNull);
      expect(find.text('Extend session'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('deck edits during a break: a deleted unit\'s questions leave, '
      'a placed one with its place, a pending one giving its place back', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      writeSettings(GameChoice.territory);
      await openDeck(tester);
      await startSession(tester);
      await answerAll(tester, <bool?>[true, false]);
      expect(question(), 'q3');

      // Unit 4, never rated, and unit 1, claimed.
      await editUnit(tester, 4, 4);
      await deleteUnitInEditor(tester);
      await tester.tap(find.text('Done'));
      await settleAfterIo(tester);
      await editUnit(tester, 1, 3);
      await deleteUnitInEditor(tester);
      await leaveEditorAndContinue(tester);

      expect(question(), 'q3');
      expect(places(tester), <int>[1, 1]);
      expect(placedUnits(tester), <List<int>>[
        <int>[1],
        <int>[],
      ]);
      expect(_readsOut(_counts(0, 0, 1, 1)), findsOneWidget);
      await answer(tester, true);
      expect(question(), isNull);
      expect(tester.takeException(), isNull);
    });
  });
}

/// The unit editor's text field for the field named [fieldName].
Finder _editorInput(String fieldName) {
  return find.descendant(
    of: find.byWidgetPredicate(
      (Widget widget) =>
          widget.key is ValueKey<String> &&
          (widget.key! as ValueKey<String>).value.startsWith('editor-field-') &&
          (widget.key! as ValueKey<String>).value.endsWith('-$fieldName'),
    ),
    matching: find.byType(TextField),
  );
}

/// A deck of [count] units asking `qN`, answered by `aN`; the units in
/// [difficult] are flagged in Direction 1.
LearningDeck _deck(int count, {Set<int> difficult = const <int>{}}) {
  return LearningDeck(
    mask: const LearningMask(
      maskId: 'm_new_territory-shell',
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
          direction1Flags: difficult.contains(unit)
              ? const DifficultFlags(manual: true)
              : DifficultFlags.none,
        ),
    ],
  );
}

/// A deck of four units with twelve answer fields each, a card taller than
/// the session view.
LearningDeck _tallDeck() {
  final LearningDeck deck = _deck(4);
  const int answers = 12;
  return LearningDeck(
    mask: LearningMask(
      maskId: deck.mask.maskId,
      name: deck.mask.name,
      direction1Label: deck.mask.direction1Label,
      direction2Label: deck.mask.direction2Label,
      categories: <CategoryDefinition>[
        CategoryDefinition(
          id: 1,
          name: 'Default',
          fields: <FieldDefinition>[
            const FieldDefinition(
              id: 0,
              name: 'Question',
              length: 40,
              equalGroup: 0,
              role1: FieldRole.question,
              role2: FieldRole.answer,
            ),
            for (var field = 1; field <= answers; field += 1)
              FieldDefinition(
                id: field,
                name: 'Answer $field',
                length: 40,
                equalGroup: field,
                role1: FieldRole.answer,
                role2: FieldRole.question,
              ),
          ],
        ),
      ],
    ),
    units: <LearningUnit>[
      for (var unit = 1; unit <= 4; unit += 1)
        LearningUnit(
          categoryId: 1,
          fields: <int, FieldValue>{
            0: FieldValue.plain('q$unit'),
            for (var field = 1; field <= answers; field += 1)
              field: FieldValue.plain('a$unit'),
          },
        ),
    ],
  );
}
