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

  /// The extension of every open dialog shown, in order.
  final List<String> opened = <String>[];

  @override
  Future<String?> openPath({
    required String extension,
    required String typeLabel,
    String? initialDirectory,
  }) async {
    opened.add(extension);
    return nextOpenPath;
  }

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

/// Clearing or loading the current statistics ends a learning session,
/// running or suspended, after saying so; clearing the all-time record does
/// not.
void main() {
  late _ScriptedFilePicker picker;
  late DesktopPrefs prefs;
  late Directory temp;
  late String settingsPath;
  late String deckPath;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = DesktopPrefs(await SharedPreferences.getInstance());
    prefs.setAutoLoadStats(false);
    prefs.setAutoSaveStats(false);
    temp = Directory.systemTemp.createTempSync('la_stats_end_');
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
  Future<List<String>> learnMenuLabels(WidgetTester tester) async {
    await tester.tap(find.text('Learn').first);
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

  Future<void> openDeck(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    picker = _ScriptedFilePicker();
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

  Future<void> suspend(WidgetTester tester) async {
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settleAfterIo(tester);
    expect(question(), isNull);
  }

  Future<void> resume(WidgetTester tester) =>
      pickMenuItem(tester, 'Learn', 'Continue');


  const String clearWording =
      'Clear the current statistics for this deck? '
      'The all-time statistics are not affected.';
  const String clearEndsSession =
      'This also ends the current learning session.';
  const String loadEndsSession =
      'Loading statistics ends the current learning session.';

  Future<void> showStatistics(WidgetTester tester) =>
      pickMenuItem(tester, 'Statistics', 'Show statistics');

  /// Opens a session, answers one card and steps away from it.
  Future<void> suspendedSessionWithOneAnswer(WidgetTester tester) async {
    await openDeck(tester);
    await startSession(tester);
    await answer(tester);
    expect(question(), 'q2');
    await suspend(tester);
  }

  testWidgets('Clear current stats warns that a suspended session ends; '
      'Cancel keeps it, Clear ends it and zeroes the statistics', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await suspendedSessionWithOneAnswer(tester);

      await pickMenuItem(tester, 'File', 'Clear current stats...');
      expect(find.text('$clearWording $clearEndsSession'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await settleAfterIo(tester);
      await showStatistics(tester);
      expect(find.text('Total Attempts: 1'), findsOneWidget);
      await resume(tester);
      expect(question(), 'q2');
      await suspend(tester);

      await pickMenuItem(tester, 'File', 'Clear current stats...');
      await tester.tap(find.widgetWithText(FilledButton, 'Clear'));
      await settleAfterIo(tester);
      final List<String> labels = await learnMenuLabels(tester);
      expect(labels, contains('Learn with last settings'));
      expect(labels, isNot(contains('Continue')));
      await showStatistics(tester);
      expect(find.text('Total Attempts: 0'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('with a session, Load stats asks first: Cancel keeps both, '
      'Continue ends the session and then loads', (
    WidgetTester tester,
  ) async {
    final String staPath = p.join(temp.path, 'zero.sta');
    File(staPath).writeAsStringSync(
      encodeStatisticsJson(
        StatisticsFile(deckRef: 'deck.vok', perUnit: clearStatistics(_deck(4))),
      ),
    );
    await tester.runAsync(() async {
      await suspendedSessionWithOneAnswer(tester);
      picker.opened.clear();
      picker.nextOpenPath = staPath;

      await pickMenuItem(tester, 'File', 'Load stats...');
      expect(find.text(loadEndsSession), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await settleAfterIo(tester);
      expect(picker.opened, isEmpty);
      await showStatistics(tester);
      expect(find.text('Total Attempts: 1'), findsOneWidget);
      await resume(tester);
      expect(question(), 'q2');
      await suspend(tester);

      await pickMenuItem(tester, 'File', 'Load stats...');
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await settleAfterIo(tester);
      expect(picker.opened, <String>['sta']);
      // Adopting the file for auto-saving is asked as ever.
      await tester.tap(find.text('No'));
      await settleAfterIo(tester);
      expect(
        await learnMenuLabels(tester),
        contains('Learn with last settings'),
      );
      await showStatistics(tester);
      expect(find.text('Total Attempts: 0'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('with no session, Clear says what it always said and Load asks '
      'nothing', (WidgetTester tester) async {
    await tester.runAsync(() async {
      await openDeck(tester);
      await pickMenuItem(tester, 'File', 'Clear current stats...');
      expect(find.text(clearWording), findsOneWidget);
      expect(find.textContaining(clearEndsSession), findsNothing);
      await tester.tap(find.text('Cancel'));
      await settleAfterIo(tester);

      picker.opened.clear();
      picker.nextOpenPath = null;
      await pickMenuItem(tester, 'File', 'Load stats...');
      expect(find.text(loadEndsSession), findsNothing);
      expect(picker.opened, <String>['sta']);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Clear all-time stats leaves a suspended session resumable', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await suspendedSessionWithOneAnswer(tester);
      await showStatistics(tester);
      await tester.tap(find.text('All-time'));
      await settle(tester);
      await tester.tap(find.byTooltip('All-time actions'));
      await settle(tester);
      await tester.tap(find.text('Clear all-time stats...'));
      await settle(tester);
      expect(
        find.textContaining(clearEndsSession, findRichText: true),
        findsNothing,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Clear'));
      await settleAfterIo(tester);
      expect(find.text('Total Attempts: 0'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settleAfterIo(tester);
      expect(await learnMenuLabels(tester), contains('Continue'));
      await resume(tester);
      expect(question(), 'q2');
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
      maskId: 'm_new_stats-end-shell',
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
