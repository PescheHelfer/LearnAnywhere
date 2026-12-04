import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learn_anywhere_core/core.dart';
import 'package:learn_anywhere_desktop/src/file_operations/desktop_file_service.dart';
import 'package:learn_anywhere_desktop/src/lexicon/lexicon_page.dart';
import 'package:learn_anywhere_desktop/src/widgets/difficult_pill_and_indicator.dart';
import 'package:learn_anywhere_ui_kit/learn_anywhere_ui_kit.dart';

void main() {
  testWidgets('switching to Folder asks for the search folder once, and '
      'every search reads it afresh without asking again', (
    WidgetTester tester,
  ) async {
    desktopSurface(tester);
    final _FakeFolders folders = _FakeFolders(pickAnswers: <String?>['/decks'])
      ..decks['/decks'] = <String, LearningDeck>{'a.vok': sampleDeck()};
    await tester.pumpWidget(lexiconApp(deck: sampleDeck(), folders: folders));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Folder'));
    await tester.pumpAndSettle();
    expect(folders.pickCount, 1);
    expect(find.textContaining('/decks'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'bonjour');
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.text('Results: 1'), findsOneWidget);
    // Folder hits name the deck they came from.
    expect(find.text('a.vok'), findsOneWidget);

    // A deck saved since the last search is found: the folder is read again.
    folders.decks['/decks'] = <String, LearningDeck>{
      'a.vok': sampleDeck(),
      'b.vok': sampleDeck(),
    };
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.text('Results: 2'), findsOneWidget);
    expect(find.text('b.vok'), findsOneWidget);

    expect(folders.readFolders, <String>['/decks', '/decks']);
    expect(folders.pickCount, 1);
  });

  testWidgets('choosing or changing the search folder runs no search', (
    WidgetTester tester,
  ) async {
    desktopSurface(tester);
    final List<LexiconSource> sources = <LexiconSource>[];
    final List<String> savedFolders = <String>[];
    final _FakeFolders folders = _FakeFolders(
      pickAnswers: <String?>['/one', '/two'],
    );
    await tester.pumpWidget(
      lexiconApp(
        deck: sampleDeck(),
        folders: folders,
        onSourceChanged: sources.add,
        onSearchFolderChanged: savedFolders.add,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Folder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change folder...'));
    await tester.pumpAndSettle();

    expect(find.textContaining('/two'), findsOneWidget);
    expect(find.textContaining('/one'), findsNothing);
    expect(folders.readFolders, isEmpty);
    expect(find.text('Results: 0'), findsOneWidget);
    expect(sources, <LexiconSource>[LexiconSource.folder]);
    expect(savedFolders, <String>['/one', '/two']);
  });

  testWidgets('cancelling the first pick leaves Current deck selected', (
    WidgetTester tester,
  ) async {
    desktopSurface(tester);
    final List<LexiconSource> sources = <LexiconSource>[];
    final _FakeFolders folders = _FakeFolders(pickAnswers: <String?>[null]);
    await tester.pumpWidget(
      lexiconApp(
        deck: sampleDeck(),
        folders: folders,
        onSourceChanged: sources.add,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Folder'));
    await tester.pumpAndSettle();

    expect(folders.pickCount, 1);
    expect(sources, isEmpty);
    expect(find.text('Change folder...'), findsNothing);
    // Searching still searches the current deck.
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.text('Results: 2'), findsOneWidget);
    expect(folders.readFolders, isEmpty);
  });

  testWidgets('a missing search folder says so and asks again; the folder '
      'picked becomes the search folder without being searched', (
    WidgetTester tester,
  ) async {
    desktopSurface(tester);
    final List<String> savedFolders = <String>[];
    final _FakeFolders folders = _FakeFolders(pickAnswers: <String?>['/new'])
      ..decks['/new'] = <String, LearningDeck>{'n.vok': sampleDeck()};
    await tester.pumpWidget(
      lexiconApp(
        deck: sampleDeck(),
        folders: folders,
        initialSource: LexiconSource.folder,
        initialSearchFolder: '/gone',
        onSearchFolderChanged: savedFolders.add,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('/gone'), findsOneWidget);

    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();

    expect(
      find.text('Search directory does not exist: /gone'),
      findsOneWidget,
    );
    expect(folders.pickCount, 1);
    expect(savedFolders, <String>['/new']);
    expect(find.textContaining('/new'), findsWidgets);
    expect(folders.readFolders, <String>['/gone']);
    expect(find.text('Results: 0'), findsOneWidget);

    // The next search reads the new folder. The error floats over the
    // buttons at the bottom, so it is dismissed first, as a learner waits for
    // it to go.
    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
        .clearSnackBars();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(folders.readFolders, <String>['/gone', '/new']);
    expect(find.text('Results: 2'), findsOneWidget);
    expect(folders.pickCount, 1);
  });

  testWidgets('a cancelled re-pick keeps the old search folder and searches '
      'nothing', (WidgetTester tester) async {
    desktopSurface(tester);
    final List<String> savedFolders = <String>[];
    final _FakeFolders folders = _FakeFolders(pickAnswers: <String?>[null]);
    await tester.pumpWidget(
      lexiconApp(
        deck: sampleDeck(),
        folders: folders,
        initialSource: LexiconSource.folder,
        initialSearchFolder: '/gone',
        onSearchFolderChanged: savedFolders.add,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();

    expect(folders.pickCount, 1);
    expect(savedFolders, isEmpty);
    expect(find.textContaining('/gone'), findsWidgets);
    expect(folders.readFolders, <String>['/gone']);
    expect(find.text('Results: 0'), findsOneWidget);
  });

  testWidgets('Enter searches whichever source is selected', (
    WidgetTester tester,
  ) async {
    desktopSurface(tester);
    final _FakeFolders folders = _FakeFolders(pickAnswers: <String?>['/decks'])
      ..decks['/decks'] = <String, LearningDeck>{'a.vok': sampleDeck()};
    await tester.pumpWidget(lexiconApp(deck: sampleDeck(), folders: folders));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'bonjour');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Results: 1'), findsOneWidget);
    expect(find.text('a.vok'), findsNothing);
    expect(folders.readFolders, isEmpty);

    await tester.tap(find.text('Folder'));
    await tester.pumpAndSettle();
    await tester.showKeyboard(find.byType(TextField).first);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(folders.readFolders, <String>['/decks']);
    expect(find.text('a.vok'), findsOneWidget);
  });

  testWidgets('Load results loads folder results', (
    WidgetTester tester,
  ) async {
    desktopSurface(tester);
    LearningDeck? loadedDeck;
    final LearningDeck deck = sampleDeck();
    final _FakeFolders folders = _FakeFolders(pickAnswers: <String?>['/decks'])
      ..decks['/decks'] = <String, LearningDeck>{'sample.vok': deck};
    await tester.pumpWidget(
      lexiconApp(
        deck: deck,
        folders: folders,
        onLoadFoundDeck: (LearningDeck deck) => loadedDeck = deck,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Load found units'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Folder'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'bonjour');
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.text('sample.vok'), findsOneWidget);

    await tester.tap(find.text('Load results'));
    await tester.pumpAndSettle();
    expect(
      find.text('Load found units? Current in-memory units will be discarded.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(loadedDeck, isNotNull);
    expect(loadedDeck!.units, hasLength(1));
  });

  testWidgets('an empty search box lists every unit of the deck', (
    WidgetTester tester,
  ) async {
    desktopSurface(tester);
    await tester.pumpWidget(lexiconApp(deck: sampleDeck()));
    await tester.pumpAndSettle();

    // No text entered at all: the whole deck, not the no-matches message.
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();

    expect(find.text('Results: 2'), findsOneWidget);
    expect(find.text('No matches found.'), findsNothing);
    expect(find.text('hello'), findsOneWidget);
    expect(find.text('bye'), findsOneWidget);

    // Whitespace is not a search either.
    await tester.enterText(find.byType(TextField).first, '   ');
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();

    expect(find.text('Results: 2'), findsOneWidget);
  });

  testWidgets('a capped result set says so instead of counting', (
    WidgetTester tester,
  ) async {
    desktopSurface(tester);
    await tester.pumpWidget(lexiconApp(deck: sampleDeck(), maxResults: 1));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();

    expect(
      find.text('Results: showing the first 1 — there are more. '
          'Narrow the search.'),
      findsOneWidget,
    );
    expect(find.text('Results: 1'), findsNothing);
    expect(find.text('No matches found.'), findsNothing);
  });

  testWidgets('Difficult only narrows the next search to flagged units, and '
      'the results show the flags of each hit', (WidgetTester tester) async {
    desktopSurface(tester);
    final LearningDeck base = sampleDeck();
    final LearningDeck deck = base.copyWith(
      units: <LearningUnit>[
        base.units[0].copyWith(
          direction2Flags: const DifficultFlags(manual: true),
        ),
        base.units[1],
      ],
    );
    await tester.pumpWidget(lexiconApp(deck: deck));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.text('Results: 2'), findsOneWidget);
    expect(find.byTooltip('Manual flag: Direction 2'), findsOneWidget);

    await tester.tap(find.text('Difficult only'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.text('Results: 1'), findsOneWidget);
    expect(find.text('hello'), findsOneWidget);
    expect(find.text('bye'), findsNothing);
    expect(find.byTooltip('Manual flag: Direction 2'), findsOneWidget);

    // ANDed with the search text: the flagged unit does not match "bye".
    await tester.enterText(find.byType(TextField).first, 'bye');
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.text('No matches found.'), findsOneWidget);
  });

  testWidgets('loading file hits of several revisions of one mask brings '
      'them onto the newest, even when an older deck comes first', (
    WidgetTester tester,
  ) async {
    desktopSurface(tester);
    final LearningDeck older = sampleDeck();
    final CategoryDefinition category = older.mask.categories.single;
    // The newer revision added a Note field, and its unit fills it in: an
    // older reference would have to drop the note, so the load was refused.
    final LearningMask newerMask = older.mask.copyWith(
      revision: older.mask.revision + 1,
      categories: <CategoryDefinition>[
        CategoryDefinition(
          id: category.id,
          name: category.name,
          fields: <FieldDefinition>[
            ...category.fields,
            const FieldDefinition(
              id: 2,
              name: 'Note',
              length: 40,
              equalGroup: 1,
              role1: FieldRole.remark,
              role2: FieldRole.remark,
            ),
          ],
        ),
      ],
    );
    final LearningDeck newer = LearningDeck(
      mask: newerMask,
      units: <LearningUnit>[
        LearningUnit(
          categoryId: category.id,
          fields: const <int, FieldValue>{
            0: FieldValue.plain('thanks'),
            1: FieldValue.plain('merci'),
            2: FieldValue.plain('informal'),
          },
        ),
      ],
    );
    LearningDeck? loadedDeck;
    // The older deck is walked first, so its hits come first.
    final _FakeFolders folders = _FakeFolders()
      ..decks['/decks'] = <String, LearningDeck>{
        'older.vok': older,
        'newer.vok': newer,
      };
    await tester.pumpWidget(
      lexiconApp(
        deck: older,
        folders: folders,
        initialSource: LexiconSource.folder,
        initialSearchFolder: '/decks',
        onLoadFoundDeck: (LearningDeck deck) => loadedDeck = deck,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Load found units'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.text('Results: 3'), findsOneWidget);
    await tester.tap(find.text('Load results'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(loadedDeck, isNotNull);
    expect(loadedDeck!.mask.revision, newerMask.revision);
    expect(loadedDeck!.units, hasLength(3));
    expect(loadedDeck!.units.last.valueForFieldId(2).plainText, 'informal');
  });

  testWidgets('on a short window the search controls, the results header '
      'and the buttons stay on screen while only the result rows scroll', (
    WidgetTester tester,
  ) async {
    desktopSurface(tester);
    await tester.pumpWidget(lexiconApp(deck: longDeck(60)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Load found units'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Results: 60'), findsOneWidget);
    expectLexiconChromeOnScreen();
    expect(find.text('Q1').hitTestable(), findsOneWidget);
    expect(find.text('Q60').hitTestable(), findsNothing);

    final double headerTop = tester.getRect(find.text('Matched fields')).top;
    await tester.drag(find.text('Q2'), const Offset(0, -5000));
    await tester.pumpAndSettle();
    expect(find.text('Q60').hitTestable(), findsOneWidget);
    expect(find.text('Q1').hitTestable(), findsNothing);
    expectLexiconChromeOnScreen();
    expect(tester.getRect(find.text('Matched fields')).top, headerTop);
  });

  testWidgets('2000 hits build only the rows in view, and scroll to the last '
      'one', (WidgetTester tester) async {
    desktopSurface(tester);
    await tester.pumpWidget(lexiconApp(deck: longDeck(maxSearchResults)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();

    expect(find.text('Results: 2000'), findsOneWidget);
    expect(find.text('Q1'), findsOneWidget);
    expect(find.text('Q2000'), findsNothing);
    // One difficult indicator per built row: a screenful and a little more.
    expect(
      find.byType(DifficultFlagIndicator).evaluate().length,
      lessThan(40),
    );

    await tester.fling(find.text('Q2'), const Offset(0, -100000), 20000);
    await tester.pumpAndSettle();
    expect(find.text('Q2000').hitTestable(), findsOneWidget);
    expect(find.text('Search').hitTestable(), findsOneWidget);
  });

  testWidgets('at 200 per cent in a 1280 x 720 window the lexicon does not '
      'overflow, and every control can still be reached', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final _FakeFolders folders = _FakeFolders()
      ..decks['/decks'] = <String, LearningDeck>{
        '/decks/a much longer folder name/sample.vok': longDeck(60),
      };
    await tester.pumpWidget(
      lexiconApp(
        deck: longDeck(60),
        folders: folders,
        initialSource: LexiconSource.folder,
        initialSearchFolder: '/decks',
        zoomPercent: LearnAnywhereZoom.maximum,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // Too little room is left for the rows, so the page scrolls as one, and
    // the buttons start below the window.
    expect(find.text('Search').hitTestable(), findsNothing);

    for (final Finder control in <Finder>[
      find.byType(TextField),
      find.text('Any category'),
      find.text('Difficult only'),
    ]) {
      await tester.ensureVisible(control);
      await tester.pumpAndSettle();
      expect(control.hitTestable(), findsOneWidget);
    }
    await tester.ensureVisible(find.text('Load found units'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Load found units'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Search'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Results: 60'), findsOneWidget);

    for (final String label in <String>['Change folder...', 'Cancel']) {
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      expect(find.text(label).hitTestable(), findsOneWidget, reason: label);
    }
    await tester.ensureVisible(find.text('Load results'));
    await tester.pumpAndSettle();
    expect(find.text('Load results').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the source file column is wide enough for the whole path', (
    WidgetTester tester,
  ) async {
    desktopSurface(tester);
    const String path = '/home/learner/decks/French/Chapter 12/vocabulary.vok';
    final _FakeFolders folders = _FakeFolders()
      ..decks['/decks'] = <String, LearningDeck>{path: sampleDeck()};
    await tester.pumpWidget(
      lexiconApp(
        deck: sampleDeck(),
        folders: folders,
        initialSource: LexiconSource.folder,
        initialSearchFolder: '/decks',
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();

    final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(
      find.text(path).first,
    );
    expect(paragraph.didExceedMaxLines, isFalse);
  });
}

/// Fake search folder callbacks: answers the picker from the given answers in
/// order, and serves [decks] by folder, a folder it does not hold being one
/// that no longer exists.
final class _FakeFolders {
  _FakeFolders({List<String?> pickAnswers = const <String?>[]})
    : _pickAnswers = List<String?>.of(pickAnswers);

  final List<String?> _pickAnswers;
  final Map<String, Map<String, LearningDeck>> decks =
      <String, Map<String, LearningDeck>>{};
  final List<String> readFolders = <String>[];
  int pickCount = 0;

  Future<String?> pick() async {
    pickCount += 1;
    return _pickAnswers.isEmpty ? null : _pickAnswers.removeAt(0);
  }

  Future<Map<String, LearningDeck>> read(String folder) async {
    readFolders.add(folder);
    final Map<String, LearningDeck>? found = decks[folder];
    if (found == null) {
      throw FileOperationException(
        LearnAnywhereMessage.errorSearchDirectoryMissing,
        detail: folder,
      );
    }
    return found;
  }
}

Widget lexiconApp({
  required LearningDeck deck,
  int zoomPercent = LearnAnywhereZoom.normal,
  int? maxResults,
  _FakeFolders? folders,
  LexiconSource initialSource = LexiconSource.currentDeck,
  String? initialSearchFolder,
  ValueChanged<LexiconSource>? onSourceChanged,
  ValueChanged<String>? onSearchFolderChanged,
  ValueChanged<LearningDeck>? onLoadFoundDeck,
}) {
  final _FakeFolders fake = folders ?? _FakeFolders();
  return MaterialApp(
    theme: LearnAnywhereTheme.light(zoomPercent: zoomPercent),
    localizationsDelegates: LearnAnywhereLocalizations.localizationsDelegates,
    supportedLocales: LearnAnywhereLocalizations.supportedLocales,
    home: Scaffold(
      body: LexiconPage(
        deck: deck,
        textOptions: const TextMatchOptions(),
        onPickSearchFolder: fake.pick,
        onReadSearchFolder: fake.read,
        initialSource: initialSource,
        initialSearchFolder: initialSearchFolder,
        onSourceChanged: onSourceChanged ?? (_) {},
        onSearchFolderChanged: onSearchFolderChanged ?? (_) {},
        onLoadFoundDeck: onLoadFoundDeck ?? (_) {},
        onClose: () {},
        maxResults: maxResults ?? maxSearchResults,
      ),
    ),
  );
}

LearningDeck sampleDeck() {
  return const LearningDeck(
    mask: LearningMask(
      maskId: 'm_new_lexicon-fixture',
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
      LearningUnit(
        categoryId: 1,
        fields: <int, FieldValue>{
          0: FieldValue.plain('hello'), // Question
          1: FieldValue.plain('bonjour'), // Answer
        },
      ),
      LearningUnit(
        categoryId: 1,
        fields: <int, FieldValue>{
          0: FieldValue.plain('bye'), // Question
          1: FieldValue.plain('au revoir'), // Answer
        },
      ),
    ],
  );
}

/// The default window less its title and menu bars: short enough that a
/// long result list cannot fit, so its rows scroll. Wide enough that, in the test
/// font's broad glyphs, the search controls take the rows they take in the
/// program's own font at the default width.
void desktopSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1800, 680);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Expects the search controls, the results header and the buttons on
/// screen, none of them scrolled away.
void expectLexiconChromeOnScreen() {
  expect(find.byType(TextField).hitTestable(), findsOneWidget);
  for (final String label in <String>[
    'Current deck',
    'Folder',
    'Any category',
    'Difficult only',
    'Display only',
    'Load found units',
    'Unit',
    'Difficult',
    'Question',
    'Answer',
    'Matched fields',
    'Search',
    'Load results',
    'Cancel',
  ]) {
    expect(find.text(label).hitTestable(), findsOneWidget, reason: label);
  }
}

/// A deck of [count] units, unit n asking "Qn" with the answer "An".
LearningDeck longDeck(int count) {
  final LearningDeck base = sampleDeck();
  return base.copyWith(
    units: <LearningUnit>[
      for (var index = 1; index <= count; index += 1)
        LearningUnit(
          categoryId: 1,
          fields: <int, FieldValue>{
            0: FieldValue.plain('Q$index'),
            1: FieldValue.plain('A$index'),
          },
        ),
    ],
  );
}
