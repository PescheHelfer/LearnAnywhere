import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learn_anywhere_core/core.dart';
import 'package:learn_anywhere_desktop/main.dart';
import 'package:learn_anywhere_desktop/src/file_operations/desktop_file_picker.dart';
import 'package:learn_anywhere_desktop/src/lexicon/lexicon_page.dart';
import 'package:learn_anywhere_desktop/src/preferences/desktop_prefs.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

/// A [DesktopFilePicker] whose folder dialog answers with [folder] and counts
/// how often it was opened; its open dialog answers with [openAnswer].
final class _FolderPicker extends DesktopFilePicker {
  _FolderPicker(this.folder, {this.openAnswer});

  final String folder;
  final String? openAnswer;
  int folderDialogs = 0;

  @override
  Future<String?> openPath({
    required String extension,
    required String typeLabel,
    String? initialDirectory,
  }) async => openAnswer;

  @override
  Future<String?> pickDirectory({String? initialDirectory}) async {
    folderDialogs += 1;
    return folder;
  }
}

void main() {
  late DesktopPrefs prefs;
  late Directory temp;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = DesktopPrefs(await SharedPreferences.getInstance());
    temp = Directory.systemTemp.createTempSync('la_lexicon_folder_');
    addTearDown(() {
      if (temp.existsSync()) temp.deleteSync(recursive: true);
    });
  });

  // The bounded settle the other shell tests use: the body runs inside one
  // `tester.runAsync`, so real dart:io completes, and `pumpAndSettle` must not
  // be nested in it.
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

  Future<void> startApp(WidgetTester tester, DesktopFilePicker picker) async {
    await tester.pumpWidget(
      LearnAnywhereDesktopApp(
        prefs: prefs,
        filePicker: picker,
        settingsPath: p.join(temp.path, 'settings.json'),
        speechEngine: const UnavailableTtsEngine(),
      ),
    );
    await settleAfterIo(tester);
  }

  LexiconSource selectedSource(WidgetTester tester) {
    return tester
        .widget<SegmentedButton<LexiconSource>>(
          find.byType(SegmentedButton<LexiconSource>),
        )
        .selected
        .single;
  }

  testWidgets('the source and the search folder survive a restart, and the '
      'restarted lexicon searches the folder without asking', (
    WidgetTester tester,
  ) async {
    final Directory folder = Directory(p.join(temp.path, 'decks'))
      ..createSync();
    File(p.join(folder.path, 'words.vok')).writeAsStringSync(
      encodeDeckJson(
        LearningDeck(
          mask: _mask,
          units: <LearningUnit>[_unit('house', 'Haus'), _unit('cat', 'Katze')],
        ),
      ),
    );
    final String searchFolderLine = 'Search folder: ${folder.path}';

    await tester.runAsync(() async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final _FolderPicker firstPicker = _FolderPicker(folder.path);
      await startApp(tester, firstPicker);
      await tester.tap(find.text('Lexicon'));
      await settle(tester);
      expect(selectedSource(tester), LexiconSource.currentDeck);

      await tester.tap(find.text('Folder'));
      await settle(tester);
      expect(firstPicker.folderDialogs, 1);
      expect(find.text(searchFolderLine), findsOneWidget);
      // Choosing the folder searched nothing.
      expect(find.text('Results: 0'), findsOneWidget);

      // The restart: the old instance goes, and a new one reads the same
      // preferences.
      await tester.pumpWidget(const SizedBox());
      await settle(tester);
      final _FolderPicker secondPicker = _FolderPicker(folder.path);
      await startApp(tester, secondPicker);
      await tester.tap(find.text('Lexicon'));
      await settle(tester);

      expect(selectedSource(tester), LexiconSource.folder);
      expect(find.text(searchFolderLine), findsOneWidget);

      await tester.tap(find.text('Search'));
      await settleAfterIo(tester);
      expect(find.text('Results: 2'), findsOneWidget);
      expect(find.text('house'), findsOneWidget);
      expect(secondPicker.folderDialogs, 0);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('the ticked mask survives a restart and narrows the restarted '
      'folder search', (WidgetTester tester) async {
    final Directory folder = Directory(p.join(temp.path, 'decks'))
      ..createSync();
    void writeDeck(String subfolder, LearningDeck deck) {
      final Directory directory = Directory(p.join(folder.path, subfolder))
        ..createSync();
      File(
        p.join(directory.path, 'words.vok'),
      ).writeAsStringSync(encodeDeckJson(deck));
    }

    writeDeck(
      'english',
      LearningDeck(
        mask: _mask.copyWith(maskId: 'm_new_shell-english', name: 'English'),
        units: <LearningUnit>[_unit('house', 'Haus'), _unit('cat', 'Katze')],
      ),
    );
    writeDeck(
      'french',
      LearningDeck(
        mask: _mask.copyWith(maskId: 'm_new_shell-french', name: 'French'),
        units: <LearningUnit>[_unit('maison', 'Haus')],
      ),
    );
    const ValueKey<String> selector = ValueKey<String>('lexiconMaskSelector');
    Finder summary(String text) => find.descendant(
      of: find.descendant(
        of: find.byKey(selector),
        matching: find.byType(InputDecorator),
      ),
      matching: find.text(text),
    );

    await tester.runAsync(() async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await startApp(tester, _FolderPicker(folder.path));
      await tester.tap(find.text('Lexicon'));
      await settle(tester);
      await tester.tap(find.text('Folder'));
      await settleAfterIo(tester);
      expect(summary('Any mask'), findsOneWidget);

      await tester.tap(find.byKey(selector));
      await settle(tester);
      await tester.tap(find.widgetWithText(CheckboxMenuButton, 'English'));
      await settle(tester);
      expect(summary('English'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await settle(tester);
      await startApp(tester, _FolderPicker(folder.path));
      await tester.tap(find.text('Lexicon'));
      await settleAfterIo(tester);
      expect(summary('English'), findsOneWidget);

      await tester.tap(find.text('Search'));
      await settleAfterIo(tester);
      expect(find.text('Results: 2'), findsOneWidget);
      expect(find.text('house'), findsOneWidget);
      expect(find.text('maison'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('the ticked category survives a restart and narrows the '
      'restarted search of the same deck', (WidgetTester tester) async {
    final String deckPath = p.join(temp.path, 'words.vok');
    final CategoryDefinition word = _mask.categories.single;
    // Field ids are unique across the whole mask, so the Phrase category
    // numbers its fields on from the Word category's.
    final CategoryDefinition phrase = CategoryDefinition(
      id: 2,
      name: 'Phrase',
      fields: <FieldDefinition>[
        for (final FieldDefinition field in word.fields)
          field.copyWith(id: field.id + 2),
      ],
    );
    File(deckPath).writeAsStringSync(
      encodeDeckJson(
        LearningDeck(
          mask: _mask.copyWith(
            categories: <CategoryDefinition>[word, phrase],
          ),
          units: <LearningUnit>[
            _unit('house', 'Haus'),
            LearningUnit(
              categoryId: 2,
              fields: <int, FieldValue>{
                2: FieldValue.plain('good morning'),
                3: FieldValue.plain('guten Morgen'),
              },
            ),
          ],
        ),
      ),
    );
    const ValueKey<String> selector = ValueKey<String>(
      'lexiconCategorySelector',
    );
    Finder summary(String text) => find.descendant(
      of: find.descendant(
        of: find.byKey(selector),
        matching: find.byType(InputDecorator),
      ),
      matching: find.text(text),
    );
    Future<void> openLexiconOnDeck() async {
      await startApp(tester, _FolderPicker(temp.path, openAnswer: deckPath));
      await tester.tap(find.text('File').first);
      await settle(tester);
      await tester.tap(find.text('Load deck...').last);
      await settleAfterIo(tester);
      await tester.tap(find.text('Lexicon'));
      await settle(tester);
    }

    await tester.runAsync(() async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await openLexiconOnDeck();
      expect(summary('Any category'), findsOneWidget);
      await tester.tap(find.byKey(selector));
      await settle(tester);
      await tester.tap(find.widgetWithText(CheckboxMenuButton, 'Phrase'));
      await settle(tester);
      expect(summary('Phrase'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await settle(tester);
      await openLexiconOnDeck();
      expect(summary('Phrase'), findsOneWidget);

      // The load's snack bar sits over the buttons for a while.
      tester
          .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first)
          .clearSnackBars();
      await settle(tester);
      await tester.tap(find.text('Search'));
      await settle(tester);
      expect(find.text('Results: 1'), findsOneWidget);
      expect(find.text('good morning'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

const LearningMask _mask = LearningMask(
  maskId: 'm_new_lexicon-search-folder-shell',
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
);

LearningUnit _unit(String question, String answer) {
  return LearningUnit(
    categoryId: 1,
    fields: <int, FieldValue>{
      0: FieldValue.plain(question),
      1: FieldValue.plain(answer),
    },
  );
}
