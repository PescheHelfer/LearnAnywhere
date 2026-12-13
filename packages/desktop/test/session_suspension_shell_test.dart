import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learn_anywhere_core/core.dart';
import 'package:learn_anywhere_desktop/main.dart';
import 'package:learn_anywhere_desktop/src/file_operations/desktop_file_picker.dart';
import 'package:learn_anywhere_desktop/src/learn/learn_session_page.dart';
import 'package:learn_anywhere_desktop/src/preferences/desktop_prefs.dart';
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

/// Esc and every detour off the Learn screen suspend the learning session;
/// Learn ▸ Continue and the setup's Continue resume it where it was.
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
    temp = Directory.systemTemp.createTempSync('la_suspension_');
    settingsPath = p.join(temp.path, 'settings.json');
    deckPath = p.join(temp.path, 'deck.vok');
    File(deckPath).writeAsStringSync(encodeDeckJson(_deck(4)));
    // Once through in the deck's own order, so every question is predictable.
    writeSettings(
      settingsPath,
      const LearnAnywhereSettings(
        mode: SessionMode.onceThrough,
        shuffle: false,
      ),
    );
    addTearDown(() {
      if (temp.existsSync()) temp.deleteSync(recursive: true);
    });
  });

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

  /// The labels the Learn menu offers right now; the menu is closed again.
  Future<List<String>> learnMenuLabels(
    WidgetTester tester, {
    String menu = 'Learn',
  }) async {
    await tester.tap(find.text(menu).first);
    await settle(tester);
    final List<String> labels = <String>[
      for (final MenuItemButton button in tester.widgetList<MenuItemButton>(
        find.byType(MenuItemButton),
      ))
        for (final Element text in find
            .descendant(
              of: find.byWidget(button),
              matching: find.byType(RichText),
            )
            .evaluate())
          (text.widget as RichText).text.toPlainText(),
    ];
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(tester);
    return labels;
  }

  Future<void> openDeck(WidgetTester tester, {String file = 'File'}) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final _ScriptedFilePicker picker = _ScriptedFilePicker();
    await tester.pumpWidget(
      LearnAnywhereDesktopApp(
        prefs: prefs,
        filePicker: picker,
        settingsPath: settingsPath,
        speechEngine: const UnavailableTtsEngine(),
      ),
    );
    await settleAfterIo(tester);
    picker.nextOpenPath = deckPath;
    await pickMenuItem(
      tester,
      file,
      file == 'File' ? 'Load deck...' : 'Lerneinheiten laden...',
    );
  }

  Future<void> startSession(WidgetTester tester) async {
    await pickMenuItem(tester, 'Learn', 'Practice setup');
    await tester.tap(find.text('Start session'));
    await settleAfterIo(tester);
    expect(find.text('Check'), findsOneWidget);
  }

  /// The question on screen (`q1`…`q4`), or null when no card is shown.
  String? question() {
    for (var unit = 1; unit <= 4; unit += 1) {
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

  /// Answers the card on screen right and moves on.
  Future<void> answer(WidgetTester tester) async {
    final String asked = question()!;
    await tester.enterText(
      find.byType(TextField).first,
      asked.replaceFirst('q', 'a'),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.f10);
    await settle(tester);
    await tester.tap(find.text('Continue'));
    await settleAfterIo(tester);
  }

  /// Every text the session page shows: the card and all its readouts.
  List<String> pageTexts(WidgetTester tester) => <String>[
    for (final Element text in find
        .descendant(
          of: find.byType(LearnSessionPage),
          matching: find.byType(RichText),
        )
        .evaluate())
      (text.widget as RichText).text.toPlainText(),
  ];

  String typedAnswer(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField).first).controller!.text;

  Future<void> suspend(WidgetTester tester) async {
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settleAfterIo(tester);
    expect(question(), isNull);
  }

  Future<void> resume(WidgetTester tester) =>
      pickMenuItem(tester, 'Learn', 'Continue');

  testWidgets('Esc suspends the session, and Learn ▸ Continue shows the same '
      'card with the same readouts and the typed answer', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await openDeck(tester);
      expect(
        await learnMenuLabels(tester),
        contains('Learn with last settings'),
      );
      await startSession(tester);
      await answer(tester);
      expect(question(), 'q2');
      await tester.enterText(find.byType(TextField).first, 'half');
      await settle(tester);
      final List<String> before = pageTexts(tester);

      await suspend(tester);
      final List<String> labels = await learnMenuLabels(tester);
      expect(labels, contains('Continue'));
      expect(labels, isNot(contains('Learn with last settings')));

      await resume(tester);
      expect(question(), 'q2');
      expect(find.text('Check'), findsOneWidget);
      expect(typedAnswer(tester), 'half');
      expect(pageTexts(tester), before);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a detour to the unit editor or to Statistics resumes the same '
      'card, and Once through goes on with the next question', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await openDeck(tester);
      await startSession(tester);
      await answer(tester);
      expect(question(), 'q2');
      final List<String> before = pageTexts(tester);

      await pickMenuItem(tester, 'Edit', 'Unit editor');
      expect(question(), isNull);
      // Nothing changed, so leaving the editor asks nothing.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settleAfterIo(tester);
      await resume(tester);
      expect(question(), 'q2');
      expect(pageTexts(tester), before);

      await pickMenuItem(tester, 'Statistics', 'Show statistics');
      expect(question(), isNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settleAfterIo(tester);
      await resume(tester);
      expect(question(), 'q2');
      expect(pageTexts(tester), before);

      // The order goes on from where it was, not from its first question.
      await answer(tester);
      expect(question(), 'q3');
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Practice setup offers Continue and Start new session while a '
      'session exists, and only Start session when none does', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await openDeck(tester);
      await pickMenuItem(tester, 'Learn', 'Practice setup');
      expect(find.text('Start session'), findsOneWidget);
      expect(find.text('Start new session'), findsNothing);

      await tester.tap(find.text('Start session'));
      await settleAfterIo(tester);
      await suspend(tester);
      await pickMenuItem(tester, 'Learn', 'Practice setup');
      expect(find.text('Start session'), findsNothing);
      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('Start new session'), findsOneWidget);
      expect(
        find.byTooltip(
          'Ends the current session and starts a new one with these '
          'settings. The statistics are kept.',
        ),
        findsOneWidget,
      );

      // The setup's own Continue goes back to the card.
      await tester.tap(find.text('Continue'));
      await settleAfterIo(tester);
      expect(question(), 'q1');
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('the German interface says Fortsetzen and Neue Sitzung starten', (
    WidgetTester tester,
  ) async {
    prefs.setLocale('de');
    await tester.runAsync(() async {
      await openDeck(tester, file: 'Datei');
      expect(
        await learnMenuLabels(tester, menu: 'Lern'),
        contains('Mit letzten Einstellungen lernen'),
      );
      await pickMenuItem(tester, 'Lern', 'Übung einrichten');
      await tester.tap(find.text('Sitzung starten'));
      await settleAfterIo(tester);
      await suspend(tester);
      expect(
        await learnMenuLabels(tester, menu: 'Lern'),
        contains('Fortsetzen'),
      );

      await pickMenuItem(tester, 'Lern', 'Übung einrichten');
      expect(find.text('Fortsetzen'), findsOneWidget);
      expect(find.text('Neue Sitzung starten'), findsOneWidget);
      expect(
        find.byTooltip(
          'Beendet die aktuelle Sitzung und startet eine neue mit diesen '
          'Einstellungen. Die Statistik bleibt erhalten.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Continue takes an edited setup form into the session, and '
      'Start new session starts from it', (WidgetTester tester) async {
    await tester.runAsync(() async {
      FilledButton continueButton() => tester.widget<FilledButton>(
        find.ancestor(
          of: find.text('Continue'),
          matching: find.byWidgetPredicate((Widget w) => w is FilledButton),
        ),
      );

      await openDeck(tester);
      await pickMenuItem(tester, 'Learn', 'Practice setup');
      await tester.enterText(find.widgetWithText(TextField, 'End unit'), '2');
      await settle(tester);
      await tester.tap(find.text('Start session'));
      await settleAfterIo(tester);
      expect(question(), 'q1');
      await answer(tester);
      expect(question(), 'q2');

      // No unit is difficult: with this edit there is nothing left to ask,
      // so Continue is refused as Start would be.
      await pickMenuItem(tester, 'Learn', 'Practice setup');
      await tester.tap(find.textContaining('Difficult units only'));
      await settle(tester);
      expect(continueButton().onPressed, isNull);
      await tester.tap(find.textContaining('Difficult units only'));
      await settle(tester);
      expect(continueButton().onPressed, isNotNull);

      // A wider range: the same card, and the session goes on to the units
      // it now takes in, never asking one twice.
      await tester.enterText(find.widgetWithText(TextField, 'End unit'), '4');
      await settle(tester);
      await tester.tap(find.text('Continue'));
      await settleAfterIo(tester);
      expect(question(), 'q2');
      await answer(tester);
      expect(question(), 'q3');
      await answer(tester);
      expect(question(), 'q4');
      await answer(tester);
      expect(question(), isNull);
      expect(find.text('Extend session'), findsOneWidget);

      // Start new session still starts from the form.
      await pickMenuItem(tester, 'Learn', 'Practice setup');
      await tester.enterText(find.widgetWithText(TextField, 'Start unit'), '4');
      await settle(tester);
      await tester.tap(find.text('Start session'));
      await settleAfterIo(tester);
      expect(question(), 'q4');
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('while the session is away, neither the unit time nor the '
      'session time grows', (WidgetTester tester) async {
    writeSettings(
      settingsPath,
      const LearnAnywhereSettings(
        mode: SessionMode.onceThrough,
        shuffle: false,
        showUnitTime: true,
        showSessionTime: true,
      ),
    );

    int seconds(String label) {
      final String text = find
          .textContaining('$label: ')
          .evaluate()
          .map((Element e) => (e.widget as Text).data ?? '')
          .single;
      final Match m = RegExp(r'(\d+):(\d\d)').firstMatch(text)!;
      return int.parse(m[1]!) * 60 + int.parse(m[2]!);
    }

    await tester.runAsync(() async {
      await openDeck(tester);
      await startSession(tester);
      await Future<void>.delayed(const Duration(seconds: 2));
      await tester.pump();
      final int unitBefore = seconds('Unit time');
      final int sessionBefore = seconds('Session time');
      expect(unitBefore, greaterThan(0));

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      // Well past anything a running clock could hide in the margin below.
      await Future<void>.delayed(const Duration(seconds: 4));
      await tester.pump();

      // Back as fast as the menu allows: only these frames count as time on
      // the card.
      await tester.tap(find.text('Learn').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Continue').last);
      await tester.pump();
      await tester.pump();
      expect(seconds('Unit time') - unitBefore, lessThanOrEqualTo(1));
      expect(seconds('Session time') - sessionBefore, lessThanOrEqualTo(1));
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('session shortcuts pressed on another screen do nothing to the '
      'session away', (WidgetTester tester) async {
    final String deckBefore = File(deckPath).readAsStringSync();
    await tester.runAsync(() async {
      await openDeck(tester);
      await startSession(tester);
      await tester.enterText(find.byType(TextField).first, 'a1');
      await settle(tester);
      await suspend(tester);

      await pickMenuItem(tester, 'Statistics', 'Show statistics');
      // Check, the three ratings, and the difficulty toggle.
      for (final LogicalKeyboardKey key in <LogicalKeyboardKey>[
        LogicalKeyboardKey.f10,
        LogicalKeyboardKey.f5,
        LogicalKeyboardKey.f6,
        LogicalKeyboardKey.f7,
        LogicalKeyboardKey.f12,
      ]) {
        await tester.sendKeyEvent(key);
        await settle(tester);
      }
      await settleAfterIo(tester);
      expect(File(deckPath).readAsStringSync(), deckBefore);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settleAfterIo(tester);
      await resume(tester);
      // Still asking, with the answer as typed: nothing was checked.
      expect(question(), 'q1');
      expect(find.text('Check'), findsOneWidget);
      expect(typedAnswer(tester), 'a1');

      // And the keys work again on the card.
      await tester.sendKeyEvent(LogicalKeyboardKey.f10);
      await settle(tester);
      expect(find.text('Check'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}

void writeSettings(String path, LearnAnywhereSettings settings) {
  File(path).writeAsStringSync(encodeSettingsJson(settings));
}

/// A deck of [count] units asking `qN`, answered by `aN`.
LearningDeck _deck(int count) {
  return LearningDeck(
    mask: const LearningMask(
      maskId: 'm_new_suspension-shell',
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
