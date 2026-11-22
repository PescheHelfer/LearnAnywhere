import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learn_anywhere_core/core.dart';
import 'package:learn_anywhere_desktop/main.dart';
import 'package:learn_anywhere_desktop/src/examples/example_copier.dart';
import 'package:learn_anywhere_desktop/src/file_operations/desktop_file_picker.dart';
import 'package:learn_anywhere_desktop/src/preferences/desktop_prefs.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

/// Opens no native dialog: the folder picker answers [directoryToReturn],
/// and Documents is a temp folder of the test's own.
final class _FakeFilePicker extends DesktopFilePicker {
  _FakeFilePicker({required super.documentsFolder, this.directoryToReturn});

  final String? directoryToReturn;

  @override
  Future<String?> pickDirectory({String? initialDirectory}) async =>
      directoryToReturn;
}

/// The real example bytes, read from the package's asset folder rather than
/// the root bundle (whose cache would leak between tests).
Future<Uint8List> _readAssetFromDisk(String key) async =>
    File(key).readAsBytes();

void main() {
  late Directory temp;
  late String documents;
  late String settingsPath;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    temp = Directory.systemTemp.createTempSync('la_examples_shell_');
    documents = p.join(temp.path, 'Documents');
    Directory(documents).createSync();
    settingsPath = p.join(temp.path, 'learn_anywhere.settings.json');
    addTearDown(() {
      if (temp.existsSync()) {
        temp.deleteSync(recursive: true);
      }
    });
  });

  // Real dart:io work (copying, reading the deck back) only completes when
  // the tap that starts it runs inside tester.runAsync, settled with bounded
  // pumps rather than pumpAndSettle; see mask_sync_shell_test.dart.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await Future<void>.delayed(const Duration(milliseconds: 800));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
  }

  /// Pumps until [done] holds, for up to 20 seconds of real time: a fixed
  /// wait is too short for real file I/O when the suite runs files in
  /// parallel.
  Future<void> pumpUntil(WidgetTester tester, bool Function() done) async {
    final DateTime deadline = DateTime.now().add(const Duration(seconds: 20));
    while (!done() && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump();
  }

  /// Waits for the welcome, which opens only after the settings file has
  /// been read for real, and fails here rather than later if it never does.
  Future<void> waitForWelcome(WidgetTester tester) async {
    final Finder welcome = find.text('Welcome to Learn Anywhere');
    await pumpUntil(tester, () => welcome.evaluate().isNotEmpty);
    await settle(tester);
    expect(welcome, findsOneWidget);
  }

  Future<DesktopPrefs> pumpShell(
    WidgetTester tester, {
    required _FakeFilePicker picker,
    bool showWelcome = false,
  }) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final DesktopPrefs prefs = DesktopPrefs(
      await SharedPreferences.getInstance(),
    );
    await tester.pumpWidget(
      LearnAnywhereDesktopApp(
        prefs: prefs,
        filePicker: picker,
        speechEngine: const UnavailableTtsEngine(),
        settingsPath: settingsPath,
        showWelcome: showWelcome,
        exampleCopier: ExampleCopier(loadAsset: _readAssetFromDisk),
      ),
    );
    return prefs;
  }

  Future<void> openCopyExamples(WidgetTester tester) async {
    await tester.tap(find.text('Help'));
    await settle(tester);
    await tester.tap(find.text('Copy examples...'));
    await settle(tester);
  }

  String destinationText(WidgetTester tester) => tester
      .widget<SelectableText>(
        find.descendant(
          of: find.byKey(const ValueKey<String>('copyExamplesDestination')),
          matching: find.byType(SelectableText),
        ),
      )
      .data!;

  testWidgets('Copy examples offers Examples/English in the Learn Anywhere '
      'folder, copies there and opens the deck', (WidgetTester tester) async {
    await tester.runAsync(() async {
      await pumpShell(tester, picker: _FakeFilePicker(documentsFolder: documents));
      await settle(tester);
      await openCopyExamples(tester);

      final String destination = ExamplePaths.destination(
        ExamplePaths.learnAnywhereFolder(documents),
      );
      expect(destinationText(tester), destination);

      await tester.tap(find.byKey(const ValueKey<String>('copyExamplesCopy')));
      final Finder done = find.textContaining(
        'Examples copied to $destination.',
      );
      await pumpUntil(tester, () => done.evaluate().isNotEmpty);

      for (final String name in exampleFileNames) {
        expect(
          File(ExamplePaths.file(destination, name)).existsSync(),
          isTrue,
          reason: name,
        );
      }
      expect(done, findsWidgets);
    });
  });

  testWidgets('Copy examples starts in the Start folder and can be changed', (
    WidgetTester tester,
  ) async {
    final String startFolder = p.join(temp.path, 'Decks');
    Directory(startFolder).createSync();
    final String elsewhere = p.join(temp.path, 'Elsewhere');
    SharedPreferences.setMockInitialValues(<String, Object>{
      'start_folder': startFolder,
    });
    await tester.runAsync(() async {
      await pumpShell(
        tester,
        picker: _FakeFilePicker(
          documentsFolder: documents,
          directoryToReturn: elsewhere,
        ),
      );
      await settle(tester);
      await openCopyExamples(tester);

      expect(destinationText(tester), ExamplePaths.destination(startFolder));

      await tester.tap(find.text('Change...'));
      await settle(tester);
      expect(destinationText(tester), elsewhere);

      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(Directory(elsewhere).existsSync(), isFalse);
    });
  });

  testWidgets('examples already there are kept when the learner opens them', (
    WidgetTester tester,
  ) async {
    final String destination = ExamplePaths.destination(
      ExamplePaths.learnAnywhereFolder(documents),
    );
    Directory(destination).createSync(recursive: true);
    final File mask = File(ExamplePaths.file(destination, exampleMaskFileName))
      ..writeAsStringSync('mine');
    await tester.runAsync(() async {
      await pumpShell(tester, picker: _FakeFilePicker(documentsFolder: documents));
      await settle(tester);
      await openCopyExamples(tester);
      await tester.tap(find.byKey(const ValueKey<String>('copyExamplesCopy')));
      await settle(tester);

      expect(find.text('Examples already there'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('copyExamplesOpenExisting')),
      );
      final Finder loaded = find.textContaining('Deck loaded.');
      await pumpUntil(tester, () => loaded.evaluate().isNotEmpty);

      expect(loaded, findsWidgets);
      expect(mask.readAsStringSync(), 'mine');
      expect(File(ExamplePaths.deck(destination)).existsSync(), isTrue);
    });
  });

  testWidgets('the welcome is not shown unless the start asks for it', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await pumpShell(tester, picker: _FakeFilePicker(documentsFolder: documents));
      await settle(tester);
      expect(find.text('Welcome to Learn Anywhere'), findsNothing);
    });
  });

  testWidgets('OK on the welcome creates the folder and makes it the Start '
      'folder', (WidgetTester tester) async {
    await tester.runAsync(() async {
      final DesktopPrefs prefs = await pumpShell(
        tester,
        picker: _FakeFilePicker(documentsFolder: documents),
        showWelcome: true,
      );
      expect(prefs.takeWelcomeDue(settingsFileExists: false), isTrue);
      await waitForWelcome(tester);

      final String folder = ExamplePaths.learnAnywhereFolder(documents);
      expect(find.text('Welcome to Learn Anywhere'), findsOneWidget);
      expect(find.text(folder), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('welcomeCopyExamples')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey<String>('welcomeOk')));
      await pumpUntil(tester, () => prefs.startFolder != null);

      expect(Directory(folder).existsSync(), isTrue);
      expect(
        Directory(ExamplePaths.destination(folder)).existsSync(),
        isFalse,
        reason: 'the checkbox was cleared',
      );
      expect(prefs.startFolder, folder);
      expect(prefs.takeWelcomeDue(settingsFileExists: true), isFalse);
    });
  });

  testWidgets('closing the welcome leaves it due for the next start', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      final DesktopPrefs prefs = await pumpShell(
        tester,
        picker: _FakeFilePicker(documentsFolder: documents),
        showWelcome: true,
      );
      expect(prefs.takeWelcomeDue(settingsFileExists: false), isTrue);
      await waitForWelcome(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);

      expect(find.text('Welcome to Learn Anywhere'), findsNothing);
      expect(prefs.takeWelcomeDue(settingsFileExists: true), isTrue);
      expect(
        Directory(ExamplePaths.learnAnywhereFolder(documents)).existsSync(),
        isFalse,
      );
    });
  });

  testWidgets('Don\'t ask again ends the welcome without creating anything', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      final DesktopPrefs prefs = await pumpShell(
        tester,
        picker: _FakeFilePicker(documentsFolder: documents),
        showWelcome: true,
      );
      expect(prefs.takeWelcomeDue(settingsFileExists: false), isTrue);
      await waitForWelcome(tester);
      await tester.tap(find.byKey(const ValueKey<String>('welcomeDontAskAgain')));
      await settle(tester);

      expect(prefs.takeWelcomeDue(settingsFileExists: false), isFalse);
      expect(prefs.startFolder, isNull);
      expect(
        Directory(ExamplePaths.learnAnywhereFolder(documents)).existsSync(),
        isFalse,
      );
    });
  });
}
