import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:learn_anywhere_core/core.dart';
import 'package:learn_anywhere_desktop/src/examples/example_copier.dart';
import 'package:learn_anywhere_desktop/src/file_operations/desktop_file_service.dart';
import 'package:learn_anywhere_desktop/src/preferences/desktop_prefs.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

/// Reads the bundled examples from the package's own asset folder, so the
/// copier is exercised against the real bytes without the root bundle.
Future<Uint8List> _readAssetFromDisk(String key) async =>
    File(key).readAsBytes();

void main() {
  group('the bundled examples', () {
    test('every name core lists is declared as a file in the asset folder', () {
      for (final String name in exampleFileNames) {
        expect(
          File(p.join(ExampleCopier.assetFolder, name)).existsSync(),
          isTrue,
          reason: name,
        );
      }
    });
  });

  group('ExampleCopier', () {
    late Directory temp;

    setUp(() {
      temp = Directory.systemTemp.createTempSync('la_examples_');
      addTearDown(() => temp.deleteSync(recursive: true));
    });

    test('copies every file byte for byte, creating the folders', () async {
      final ExampleCopier copier = ExampleCopier(loadAsset: _readAssetFromDisk);
      final String destination = ExamplePaths.destination(temp.path);

      final String deck = await copier.copyTo(destination);

      expect(deck, ExamplePaths.deck(destination));
      for (final String name in exampleFileNames) {
        expect(
          File(ExamplePaths.file(destination, name)).readAsBytesSync(),
          File(p.join(ExampleCopier.assetFolder, name)).readAsBytesSync(),
          reason: name,
        );
      }
    });

    test('reports whether any example is already there', () {
      final ExampleCopier copier = ExampleCopier(loadAsset: _readAssetFromDisk);
      expect(copier.anyExist(temp.path), isFalse);
      File(p.join(temp.path, exampleMaskFileName)).writeAsStringSync('mine');
      expect(copier.anyExist(temp.path), isTrue);
    });

    test('replaces existing files by default', () async {
      final ExampleCopier copier = ExampleCopier(loadAsset: _readAssetFromDisk);
      final File deck = File(p.join(temp.path, exampleDeckFileName))
        ..writeAsStringSync('flags set by the learner');

      await copier.copyTo(temp.path);

      expect(
        deck.readAsBytesSync(),
        File(
          p.join(ExampleCopier.assetFolder, exampleDeckFileName),
        ).readAsBytesSync(),
      );
    });

    test('keeps existing files and fills in only the missing ones', () async {
      final ExampleCopier copier = ExampleCopier(loadAsset: _readAssetFromDisk);
      final File mask = File(p.join(temp.path, exampleMaskFileName))
        ..writeAsStringSync('mine');

      await copier.copyTo(temp.path, keepExisting: true);

      expect(mask.readAsStringSync(), 'mine');
      expect(File(p.join(temp.path, exampleDeckFileName)).existsSync(), isTrue);
    });

    test('a folder that cannot be made is a localized file failure', () async {
      final ExampleCopier copier = ExampleCopier(loadAsset: _readAssetFromDisk);
      // A plain file where the folder should go.
      final String blocked = p.join(temp.path, 'blocked');
      File(blocked).writeAsStringSync('');

      await expectLater(
        copier.copyTo(p.join(blocked, 'English')),
        throwsA(
          isA<FileOperationException>().having(
            (FileOperationException e) => e.messageId,
            'messageId',
            LearnAnywhereMessage.errorCopyExamplesFailed,
          ),
        ),
      );
      await expectLater(
        copier.createFolder(p.join(blocked, 'LearnAnywhere')),
        throwsA(
          isA<FileOperationException>().having(
            (FileOperationException e) => e.messageId,
            'messageId',
            LearnAnywhereMessage.errorCreateFolderFailed,
          ),
        ),
      );
    });
  });

  Future<DesktopPrefs> prefsWith(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    return DesktopPrefs(await SharedPreferences.getInstance());
  }

  group('DesktopPrefs.takeWelcomeDue', () {
    test('a first start is due, and stays due until answered', () async {
      final DesktopPrefs prefs = await prefsWith(<String, Object>{});
      expect(prefs.takeWelcomeDue(settingsFileExists: false), isTrue);
      // By the next start the window geometry alone has filled the store.
      prefs.setTheme('dark');
      expect(prefs.takeWelcomeDue(settingsFileExists: true), isTrue);
    });

    test('a learner with a settings file is never welcomed', () async {
      final DesktopPrefs prefs = await prefsWith(<String, Object>{});
      expect(prefs.takeWelcomeDue(settingsFileExists: true), isFalse);
      expect(prefs.takeWelcomeDue(settingsFileExists: false), isFalse);
    });

    test('a learner with stored preferences is never welcomed', () async {
      final DesktopPrefs prefs = await prefsWith(<String, Object>{
        'window_width': 900.0,
      });
      expect(prefs.takeWelcomeDue(settingsFileExists: false), isFalse);
    });

    test('OK and Don\'t ask again both end the asking', () async {
      final DesktopPrefs welcomed = await prefsWith(<String, Object>{});
      expect(welcomed.takeWelcomeDue(settingsFileExists: false), isTrue);
      welcomed.markWelcomed();
      expect(welcomed.takeWelcomeDue(settingsFileExists: false), isFalse);

      final DesktopPrefs declined = await prefsWith(<String, Object>{});
      expect(declined.takeWelcomeDue(settingsFileExists: false), isTrue);
      declined.markWelcomeDeclined();
      expect(declined.takeWelcomeDue(settingsFileExists: false), isFalse);
    });
  });

  group('DesktopPrefs.takeWhatsNewDue', () {
    test('a first start with the Welcome due records the notice as seen', () async {
      final DesktopPrefs prefs = await prefsWith(<String, Object>{});
      final bool welcomeDue = prefs.takeWelcomeDue(settingsFileExists: false);
      expect(welcomeDue, isTrue);
      expect(
        prefs.takeWhatsNewDue(welcomeDue: welcomeDue, label: '1.6.0'),
        isFalse,
      );
      // Once welcomed, the next start is not told the notice is new.
      prefs.markWelcomed();
      expect(prefs.takeWhatsNewDue(welcomeDue: false, label: '1.6.0'), isFalse);
    });

    test('a learner from 1.5.0 with nothing recorded is due once', () async {
      // 1.5.0 recorded the Welcome but never which notice was seen.
      final DesktopPrefs prefs = await prefsWith(<String, Object>{
        'welcome': 'done',
        'theme': 'dark',
      });
      final bool welcomeDue = prefs.takeWelcomeDue(settingsFileExists: true);
      expect(welcomeDue, isFalse);
      expect(
        prefs.takeWhatsNewDue(welcomeDue: welcomeDue, label: '1.6.0'),
        isTrue,
      );
      // Seen as soon as it was decided: the next start is quiet.
      expect(prefs.takeWhatsNewDue(welcomeDue: false, label: '1.6.0'), isFalse);
    });

    test('a Welcome still pending from an earlier start records the notice '
        'as seen', () async {
      final DesktopPrefs prefs = await prefsWith(<String, Object>{
        'welcome': 'pending',
        'window_width': 900.0,
      });
      final bool welcomeDue = prefs.takeWelcomeDue(settingsFileExists: true);
      expect(welcomeDue, isTrue);
      expect(
        prefs.takeWhatsNewDue(welcomeDue: welcomeDue, label: '1.6.0'),
        isFalse,
      );
      prefs.markWelcomed();
      expect(prefs.takeWhatsNewDue(welcomeDue: false, label: '1.6.0'), isFalse);
    });

    test('the notice last seen is not due again', () async {
      final DesktopPrefs prefs = await prefsWith(<String, Object>{
        'welcome': 'done',
        'whats_new_seen': '1.6.0',
      });
      expect(prefs.takeWhatsNewDue(welcomeDue: false, label: '1.6.0'), isFalse);
    });

    test('a different notice is due, whatever the order of the versions', () async {
      final DesktopPrefs upgraded = await prefsWith(<String, Object>{
        'welcome': 'done',
        'whats_new_seen': '1.6.0',
      });
      expect(
        upgraded.takeWhatsNewDue(welcomeDue: false, label: '1.10.0'),
        isTrue,
      );
      expect(
        upgraded.takeWhatsNewDue(welcomeDue: false, label: '1.10.0'),
        isFalse,
      );

      // Going back to an older build shows its notice too: labels are only
      // compared for difference.
      final DesktopPrefs downgraded = await prefsWith(<String, Object>{
        'welcome': 'done',
        'whats_new_seen': '1.10.0',
      });
      expect(
        downgraded.takeWhatsNewDue(welcomeDue: false, label: '1.6.0'),
        isTrue,
      );
      expect(
        downgraded.takeWhatsNewDue(welcomeDue: false, label: '1.6.0'),
        isFalse,
      );
    });
  });
}
