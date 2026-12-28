import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learn_anywhere_core/core.dart';
import 'package:learn_anywhere_desktop/main.dart';
import 'package:learn_anywhere_desktop/src/file_operations/desktop_file_picker.dart';
import 'package:learn_anywhere_desktop/src/preferences/desktop_prefs.dart';
import 'package:learn_anywhere_ui_kit/learn_anywhere_ui_kit.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

/// Help ▸ What's new… shows the program's one built-in notice. Its text is
/// asserted by fragments of the agreed wording, not by the catalogue, so a
/// test cannot agree with a wrong catalogue entry by construction.
void main() {
  late Directory temp;
  late String settingsPath;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    temp = Directory.systemTemp.createTempSync('la_whats_new_shell_');
    settingsPath = p.join(temp.path, 'learn_anywhere.settings.json');
    addTearDown(() {
      if (temp.existsSync()) {
        temp.deleteSync(recursive: true);
      }
    });
  });

  // The start reads the settings file for real, which only completes inside
  // tester.runAsync with bounded pumps; see examples_shell_test.dart.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
  }

  Future<void> pumpShell(
    WidgetTester tester, {
    Size size = const Size(1280, 800),
    bool showWhatsNew = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final DesktopPrefs prefs = DesktopPrefs(
      await SharedPreferences.getInstance(),
    );
    await tester.pumpWidget(
      LearnAnywhereDesktopApp(
        prefs: prefs,
        filePicker: DesktopFilePicker(documentsFolder: temp.path),
        speechEngine: const UnavailableTtsEngine(),
        settingsPath: settingsPath,
        showWhatsNew: showWhatsNew,
      ),
    );
    await settle(tester);
  }

  Future<void> openWhatsNew(
    WidgetTester tester, {
    String help = 'Help',
    String item = "What's new...",
  }) async {
    await tester.tap(find.text(help));
    await settle(tester);
    await tester.tap(find.text(item));
    await settle(tester);
  }

  Future<Map<String, Object?>> storedPreferences() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return <String, Object?>{
      for (final String key in prefs.getKeys()) key: prefs.get(key),
    };
  }

  const String title = 'New in Learn Anywhere 1.6';

  testWidgets('a start with the notice due shows it over the start screen', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await pumpShell(tester, showWhatsNew: true);

      expect(find.text(title), findsOneWidget);
      expect(
        find.textContaining('Learn Anywhere now has games.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Close'));
      await settle(tester);
      expect(find.text(title), findsNothing);
    });
  });

  testWidgets('a start with the notice due shows it in German too', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{'locale': 'de'});
    await tester.runAsync(() async {
      await pumpShell(tester, showWhatsNew: true);

      expect(find.text('Neu in Learn Anywhere 1.6'), findsOneWidget);
      expect(
        find.textContaining('Learn Anywhere hat jetzt Spiele.'),
        findsOneWidget,
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      expect(find.text('Neu in Learn Anywhere 1.6'), findsNothing);
    });
  });

  testWidgets('a start without the notice due shows none', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await pumpShell(tester);
      expect(find.text(title), findsNothing);
      expect(find.text('Open the guide'), findsNothing);
    });
  });

  testWidgets("Help ▸ What's new… shows the games notice", (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await pumpShell(tester);
      expect(find.text(title), findsNothing);

      await openWhatsNew(tester);

      expect(find.text(title), findsOneWidget);
      expect(
        find.textContaining('Learn Anywhere now has games.'),
        findsOneWidget,
      );
      expect(find.textContaining('Tug of War'), findsOneWidget);
      expect(find.textContaining('Territory'), findsOneWidget);
      expect(find.text('Open the guide'), findsOneWidget);
      expect(find.text('Close'), findsOneWidget);
    });
  });

  testWidgets("Hilfe ▸ Was ist neu… shows the notice in German", (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{'locale': 'de'});
    await tester.runAsync(() async {
      await pumpShell(tester);
      await openWhatsNew(tester, help: 'Hilfe', item: 'Was ist neu...');

      expect(find.text('Neu in Learn Anywhere 1.6'), findsOneWidget);
      expect(
        find.textContaining('Learn Anywhere hat jetzt Spiele.'),
        findsOneWidget,
      );
      expect(find.textContaining('Eroberung'), findsOneWidget);
      expect(find.text('Schließen'), findsOneWidget);
    });
  });

  testWidgets('Close dismisses the notice, and opening it records nothing', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await pumpShell(tester);
      final Map<String, Object?> before = await storedPreferences();

      await openWhatsNew(tester);
      await tester.tap(find.text('Close'));
      await settle(tester);

      expect(find.text(title), findsNothing);
      expect(await storedPreferences(), before);
    });
  });

  testWidgets('Esc dismisses the notice', (WidgetTester tester) async {
    await tester.runAsync(() async {
      await pumpShell(tester);
      await openWhatsNew(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);

      expect(find.text(title), findsNothing);
    });
  });

  testWidgets('Open the guide closes the notice and opens the user guide at '
      'the Games chapter', (WidgetTester tester) async {
    await tester.runAsync(() async {
      await pumpShell(tester);
      await openWhatsNew(tester);

      await tester.tap(find.text('Open the guide'));
      await settle(tester);

      expect(find.text(title), findsNothing);
      // Which chapter the viewer then shows is the ui_kit viewer's own test:
      // loaded guide content is unreliable in a shell test (the asset cache
      // only serves the first asset-reading widget test).
      final HelpViewer viewer = tester.widget<HelpViewer>(
        find.byType(HelpViewer),
      );
      expect(viewer.initialChapterFileName, '16-games.md');
      expect(viewer.singleChapterFileName, isNull);
    });
  });

  testWidgets('the notice keeps to a small window at the largest zoom', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'zoom_percent': LearnAnywhereZoom.maximum,
    });
    await tester.runAsync(() async {
      // The zoomed menu bar needs the full width to show Help, so the notice
      // is opened there and the window is then shrunk under it: narrower
      // than the zoomed text would like, and too short for it to fit.
      await pumpShell(tester);
      await openWhatsNew(tester);
      tester.view.physicalSize = const Size(700, 420);
      await settle(tester);

      expect(tester.takeException(), isNull);
      expect(find.text(title), findsOneWidget);
      // Both buttons stay reachable: the text scrolls, the buttons do not.
      await tester.tap(find.text('Open the guide'));
      await settle(tester);
      expect(find.text(title), findsNothing);
      expect(find.byType(HelpViewer), findsOneWidget);
    });
  });
}
