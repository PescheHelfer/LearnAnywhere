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

/// Edits made to the deck in the unit editor while a session is suspended are
/// caught up with on Continue: the card follows its unit, an edited card is
/// asked again from its question, a deleted one gives way to the next.
void main() {
  late DesktopPrefs prefs;
  late Directory temp;
  late String settingsPath;
  late String deckPath;

  void useDeck(int units, SessionMode mode) {
    File(deckPath).writeAsStringSync(encodeDeckJson(_deck(units)));
    File(settingsPath).writeAsStringSync(
      encodeSettingsJson(LearnAnywhereSettings(mode: mode, shuffle: false)),
    );
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = DesktopPrefs(await SharedPreferences.getInstance());
    prefs.setAutoLoadStats(false);
    prefs.setAutoSaveStats(false);
    temp = Directory.systemTemp.createTempSync('la_detour_edits_');
    settingsPath = p.join(temp.path, 'settings.json');
    deckPath = p.join(temp.path, 'deck.vok');
    // Once through in the deck's own order, so every question is predictable.
    useDeck(4, SessionMode.onceThrough);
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

  Future<void> openDeck(WidgetTester tester) async {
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
    await pickMenuItem(tester, 'File', 'Load deck...');
  }

  Future<void> startSession(WidgetTester tester) async {
    await pickMenuItem(tester, 'Learn', 'Practice setup');
    await tester.tap(find.text('Start session'));
    await settleAfterIo(tester);
    expect(find.text('Check'), findsOneWidget);
  }

  /// The question on screen (`q1`, `q2`, ... or an edited `q2 fixed`), or
  /// null when no card is shown.
  String? question() {
    for (final Element element in find
        .descendant(
          of: find.byType(LearnSessionPage),
          matching: find.byType(RichText),
        )
        .evaluate()) {
      final String text = (element.widget as RichText).text.toPlainText();
      if (RegExp(r'^q\d+( fixed)?$').hasMatch(text)) {
        return text;
      }
    }
    return null;
  }

  /// Answers the card on screen with [typed] (by default right) and moves on.
  Future<void> answer(WidgetTester tester, {String? typed}) async {
    final String asked = question()!;
    await tester.enterText(
      find.byType(TextField).first,
      typed ?? asked.replaceFirst('q', 'a'),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.f10);
    await settle(tester);
    await tester.tap(find.text('Continue'));
    await settleAfterIo(tester);
  }

  String typedAnswer(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField).first).controller!.text;

  /// Opens the unit editor (it lands on the last unit) and steps back to the
  /// one-based [unit].
  Future<void> editUnit(WidgetTester tester, int unit, int count) async {
    await pickMenuItem(tester, 'Edit', 'Unit editor');
    expect(question(), isNull);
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

  testWidgets('an edited current card comes back from its question with the '
      'new content, and nothing is recorded for the dropped presentation', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await openDeck(tester);
      await startSession(tester);
      await answer(tester);
      expect(question(), 'q2');
      expect(find.text('Attempts: 1'), findsOneWidget);
      // Revealed and not yet rated: the presentation that will be dropped.
      await tester.enterText(find.byType(TextField).first, 'a2');
      await tester.sendKeyEvent(LogicalKeyboardKey.f10);
      await settle(tester);
      expect(find.text('Check'), findsNothing);

      await editUnit(tester, 2, 4);
      await tester.enterText(_editorInput('Question'), 'q2 fixed');
      await tester.enterText(_editorInput('Answer'), 'a2 fixed');
      await settle(tester);
      await leaveEditorAndContinue(tester);

      expect(question(), 'q2 fixed');
      expect(find.text('Check'), findsOneWidget);
      expect(typedAnswer(tester), isEmpty);
      expect(find.text('Attempts: 1'), findsOneWidget);

      // Judged against the new text, and the order goes on.
      await answer(tester, typed: 'a2 fixed');
      expect(find.text('Attempts: 2'), findsOneWidget);
      expect(question(), 'q3');
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a deleted current card gives way to the next question', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await openDeck(tester);
      await startSession(tester);
      await answer(tester);
      expect(question(), 'q2');
      // Revealed and not yet rated when it is deleted.
      await tester.enterText(find.byType(TextField).first, 'a2');
      await tester.sendKeyEvent(LogicalKeyboardKey.f10);
      await settle(tester);

      await editUnit(tester, 2, 4);
      await deleteUnitInEditor(tester);
      await leaveEditorAndContinue(tester);

      expect(question(), 'q3');
      expect(find.text('Check'), findsOneWidget);
      expect(typedAnswer(tester), isEmpty);
      expect(find.text('Attempts: 1'), findsOneWidget);
      await answer(tester);
      expect(question(), 'q4');
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Once through skips a deleted later question and leaves an '
      'added unit for the next session', (WidgetTester tester) async {
    await tester.runAsync(() async {
      await openDeck(tester);
      await startSession(tester);
      await answer(tester);
      expect(question(), 'q2');

      await editUnit(tester, 3, 4);
      await deleteUnitInEditor(tester);
      // Next on the last unit appends one, inside the session's range.
      await tester.tap(find.text('Next'));
      await settle(tester);
      await tester.enterText(_editorInput('Question'), 'q5');
      await tester.enterText(_editorInput('Answer'), 'a5');
      await settle(tester);
      await leaveEditorAndContinue(tester);

      expect(question(), 'q2');
      await answer(tester);
      expect(question(), 'q4');
      await answer(tester);
      expect(question(), isNull);
      expect(find.text('Extend session'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('inserting a unit before the current one is no edit of it: the '
      'card resumes as it was and the order goes on', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await openDeck(tester);
      await startSession(tester);
      await answer(tester);
      expect(question(), 'q2');
      await tester.enterText(find.byType(TextField).first, 'half');
      await settle(tester);

      await editUnit(tester, 2, 4);
      await tester.tap(find.text('Insert before'));
      await settle(tester);
      await tester.enterText(_editorInput('Question'), 'q9');
      await tester.enterText(_editorInput('Answer'), 'a9');
      await settle(tester);
      await leaveEditorAndContinue(tester);

      expect(question(), 'q2');
      expect(typedAnswer(tester), 'half');
      expect(find.text('Check'), findsOneWidget);
      await answer(tester);
      expect(question(), 'q3');
      await answer(tester);
      expect(question(), 'q4');
      await answer(tester);
      expect(question(), isNull);
      expect(find.text('Extend session'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('in Drill, a unit added during a detour can be drawn after '
      'resuming', (WidgetTester tester) async {
    useDeck(1, SessionMode.superQuery);
    await tester.runAsync(() async {
      await openDeck(tester);
      await startSession(tester);
      expect(question(), 'q1');

      await pickMenuItem(tester, 'Edit', 'Unit editor');
      // Next on the last unit appends one.
      await tester.tap(find.text('Next'));
      await settle(tester);
      await tester.enterText(_editorInput('Question'), 'q2');
      await tester.enterText(_editorInput('Answer'), 'a2');
      await settle(tester);
      await leaveEditorAndContinue(tester);

      // The card in front is untouched; the next draw avoids repeating it,
      // so the added unit comes next.
      expect(question(), 'q1');
      await answer(tester);
      expect(question(), 'q2');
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

/// A deck of [count] units, unit `n` asking `qn` and answered `an`.
LearningDeck _deck(int count) {
  return LearningDeck(
    mask: const LearningMask(
      maskId: 'm_new_detour-edits-shell',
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
