import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learn_anywhere_core/core.dart';
import 'package:learn_anywhere_desktop/src/file_operations/desktop_file_service.dart';
import 'package:learn_anywhere_desktop/src/lexicon/lexicon_category_selection.dart';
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

    // Once for the mask list on choosing the folder, then once per search.
    expect(folders.readFolders, <String>['/decks', '/decks', '/decks']);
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
    // Each folder was read for its mask list, but nothing was searched.
    expect(folders.readFolders, <String>['/one', '/two']);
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
    // Opening read the folder for its mask list, and said nothing of the
    // failure: that is for a search to report.
    expect(folders.readFolders, <String>['/gone']);
    expect(find.textContaining('does not exist'), findsNothing);

    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();

    expect(
      find.text('Search directory does not exist: /gone'),
      findsOneWidget,
    );
    expect(folders.pickCount, 1);
    expect(savedFolders, <String>['/new']);
    expect(find.textContaining('/new'), findsWidgets);
    // The new folder was read for its mask list only.
    expect(folders.readFolders, <String>['/gone', '/gone', '/new']);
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
    expect(folders.readFolders, <String>['/gone', '/gone', '/new', '/new']);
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
    // The mask list on opening, then the search.
    expect(folders.readFolders, <String>['/gone', '/gone']);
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
    // The mask list on switching to Folder, then the search.
    expect(folders.readFolders, <String>['/decks', '/decks']);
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
      find.text('Any mask'),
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

  group('the Category selector', () {
    testWidgets('lists Any category first, then the categories in mask '
        'order, follows the ticking rules and narrows the search', (
      WidgetTester tester,
    ) async {
      desktopSurface(tester);
      await tester.pumpWidget(lexiconApp(deck: twoCategoryDeck()));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(categorySelectorKey),
          matching: find.text('Category'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(categorySelectorKey));
      await tester.pumpAndSettle();
      final List<String> order = <String>['Any category', 'Word', 'Phrase'];
      for (var i = 1; i < order.length; i += 1) {
        expect(
          tester.getTopLeft(tickEntry(order[i - 1])).dy,
          lessThan(tester.getTopLeft(tickEntry(order[i])).dy),
        );
      }
      expect(isTicked(tester, 'Any category'), isTrue);

      // Ticking a category unticks Any category; the list stays open.
      await tester.tap(tickEntry('Phrase'));
      await tester.pumpAndSettle();
      expect(isTicked(tester, 'Any category'), isFalse);
      expect(categorySummary('Phrase'), findsOneWidget);
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(find.text('Results: 1'), findsOneWidget);
      expect(find.text('good morning'), findsOneWidget);

      await tester.tap(find.byKey(categorySelectorKey));
      await tester.pumpAndSettle();
      await tester.tap(tickEntry('Word'));
      await tester.pumpAndSettle();
      expect(categorySummary('2 categories'), findsOneWidget);
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(find.text('Results: 3'), findsOneWidget);

      // Unticking the last ticked category goes back to Any category, and so
      // does ticking Any category.
      await tester.tap(find.byKey(categorySelectorKey));
      await tester.pumpAndSettle();
      await tester.tap(tickEntry('Word'));
      await tester.pumpAndSettle();
      await tester.tap(tickEntry('Phrase'));
      await tester.pumpAndSettle();
      expect(categorySummary('Any category'), findsOneWidget);
      expect(isTicked(tester, 'Any category'), isTrue);
      await tester.tap(tickEntry('Word'));
      await tester.pumpAndSettle();
      await tester.tap(tickEntry('Any category'));
      await tester.pumpAndSettle();
      expect(categorySummary('Any category'), findsOneWidget);
      expect(isTicked(tester, 'Word'), isFalse);
    });

    testWidgets('a ticked category the newly loaded deck lacks drops out', (
      WidgetTester tester,
    ) async {
      desktopSurface(tester);
      await tester.pumpWidget(lexiconApp(deck: twoCategoryDeck()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(categorySelectorKey));
      await tester.pumpAndSettle();
      await tester.tap(tickEntry('Phrase'));
      await tester.pumpAndSettle();
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();
      expect(categorySummary('Phrase'), findsOneWidget);

      // The sample deck's mask has only category 1.
      await tester.pumpWidget(lexiconApp(deck: sampleDeck()));
      await tester.pumpAndSettle();
      expect(categorySummary('Any category'), findsOneWidget);
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(find.text('Results: 2'), findsOneWidget);
    });

    testWidgets("restores the remembered categories of the deck's mask and "
        'reports every tick', (WidgetTester tester) async {
      desktopSurface(tester);
      final LearningDeck deck = twoCategoryDeck();
      final List<LexiconCategorySelection> changes =
          <LexiconCategorySelection>[];
      await tester.pumpWidget(
        lexiconApp(
          deck: deck,
          initialCategories: LexiconCategorySelection(
            maskId: deck.mask.maskId,
            categoryIds: const <int>{2},
          ),
          onCategoriesChanged: changes.add,
        ),
      );
      await tester.pumpAndSettle();
      expect(categorySummary('Phrase'), findsOneWidget);
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(find.text('Results: 1'), findsOneWidget);

      await tester.tap(find.byKey(categorySelectorKey));
      await tester.pumpAndSettle();
      await tester.tap(tickEntry('Word'));
      await tester.pumpAndSettle();
      await tester.tap(tickEntry('Any category'));
      await tester.pumpAndSettle();
      expect(changes, <LexiconCategorySelection>[
        LexiconCategorySelection(
          maskId: deck.mask.maskId,
          categoryIds: const <int>{1, 2},
        ),
        LexiconCategorySelection(
          maskId: deck.mask.maskId,
          categoryIds: const <int>{},
        ),
      ]);
    });

    testWidgets('a deck on another mask shows Any category, and the first '
        "mask's categories come back with its deck", (
      WidgetTester tester,
    ) async {
      desktopSurface(tester);
      final List<LexiconCategorySelection> changes =
          <LexiconCategorySelection>[];
      final LearningDeck deck = twoCategoryDeck();
      final LearningDeck other = deck.copyWith(
        mask: deck.mask.copyWith(maskId: 'm_new_other-mask'),
      );
      await tester.pumpWidget(
        lexiconApp(
          deck: other,
          initialCategories: LexiconCategorySelection(
            maskId: deck.mask.maskId,
            categoryIds: const <int>{2},
          ),
          onCategoriesChanged: changes.add,
        ),
      );
      await tester.pumpAndSettle();
      expect(categorySummary('Any category'), findsOneWidget);
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(find.text('Results: 3'), findsOneWidget);

      await tester.pumpWidget(
        lexiconApp(deck: deck, onCategoriesChanged: changes.add),
      );
      await tester.pumpAndSettle();
      expect(categorySummary('Phrase'), findsOneWidget);
      // Only ticking changes what is remembered.
      expect(changes, isEmpty);
    });
  });

  group('the Mask selector', () {
    final LearningDeck english = maskDeck('m_en', 'Englisch', <String>[
      'house',
      'cat',
    ]);
    final LearningDeck french = maskDeck('m_fr', 'Französisch', <String>[
      'maison',
    ]);
    _FakeFolders twoMasks({List<String?> pickAnswers = const <String?>[]}) =>
        _FakeFolders(pickAnswers: pickAnswers)
          ..decks['/decks'] = <String, LearningDeck>{
            '/decks/fr/b.vok': french,
            '/decks/en/a.vok': english,
          };

    testWidgets('appears only for Folder, and Category for both', (
      WidgetTester tester,
    ) async {
      desktopSurface(tester);
      await tester.pumpWidget(
        lexiconApp(
          deck: sampleDeck(),
          folders: twoMasks(),
          initialSearchFolder: '/decks',
        ),
      );
      await tester.pumpAndSettle();
      expect(categorySummary('Any category'), findsOneWidget);
      expect(find.byKey(maskSelectorKey), findsNothing);

      await tester.tap(find.text('Folder'));
      await tester.pumpAndSettle();
      expect(categorySummary('Any category'), findsOneWidget);
      expect(maskSummary('Any mask'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(maskSelectorKey),
          matching: find.text('Mask'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Current deck'));
      await tester.pumpAndSettle();
      expect(categorySummary('Any category'), findsOneWidget);
      expect(find.byKey(maskSelectorKey), findsNothing);
    });

    testWidgets('the Category and Mask fields show their text in the search '
        "field's font", (WidgetTester tester) async {
      desktopSurface(tester);
      await tester.pumpWidget(
        lexiconApp(
          deck: sampleDeck(),
          folders: twoMasks(),
          initialSearchFolder: '/decks',
        ),
      );
      await tester.pumpAndSettle();
      final TextStyle search = tester
          .widget<EditableText>(find.byType(EditableText))
          .style;
      void expectSearchFont(TextStyle style) {
        expect(style.fontFamily, search.fontFamily);
        expect(style.fontSize, search.fontSize);
        expect(style.fontWeight, search.fontWeight);
      }

      expectSearchFont(
        paintedStyle(tester, categorySummary('Any category')),
      );
      await tester.tap(find.text('Folder'));
      await tester.pumpAndSettle();
      expectSearchFont(paintedStyle(tester, maskSummary('Any mask')));
      // Disabled, the Category field keeps the font.
      expect(categoryFieldEnabled(tester), isFalse);
      expectSearchFont(
        paintedStyle(tester, categorySummary('Any category')),
      );
    });

    testWidgets('lists Any mask first, then the masks by name, and follows '
        'the ticking rules', (WidgetTester tester) async {
      desktopSurface(tester);
      final List<Set<String>> changes = <Set<String>>[];
      await tester.pumpWidget(
        lexiconApp(
          deck: sampleDeck(),
          folders: twoMasks(),
          initialSource: LexiconSource.folder,
          initialSearchFolder: '/decks',
          onMaskIdsChanged: changes.add,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(maskSelectorKey));
      await tester.pumpAndSettle();
      final List<String> order = <String>['Any mask', 'Englisch', 'Französisch'];
      for (var i = 1; i < order.length; i += 1) {
        expect(
          tester.getTopLeft(tickEntry(order[i - 1])).dy,
          lessThan(tester.getTopLeft(tickEntry(order[i])).dy),
        );
      }
      expect(isTicked(tester, 'Any mask'), isTrue);

      // Ticking a mask unticks Any mask; the list stays open for more.
      await tester.tap(tickEntry('Englisch'));
      await tester.pumpAndSettle();
      expect(isTicked(tester, 'Any mask'), isFalse);
      expect(isTicked(tester, 'Englisch'), isTrue);
      expect(maskSummary('Englisch'), findsOneWidget);

      await tester.tap(tickEntry('Französisch'));
      await tester.pumpAndSettle();
      expect(maskSummary('2 masks'), findsOneWidget);

      // Unticking the last ticked mask goes back to Any mask.
      await tester.tap(tickEntry('Englisch'));
      await tester.pumpAndSettle();
      expect(maskSummary('Französisch'), findsOneWidget);
      await tester.tap(tickEntry('Französisch'));
      await tester.pumpAndSettle();
      expect(maskSummary('Any mask'), findsOneWidget);
      expect(isTicked(tester, 'Any mask'), isTrue);

      // So does ticking Any mask.
      await tester.tap(tickEntry('Englisch'));
      await tester.pumpAndSettle();
      await tester.tap(tickEntry('Any mask'));
      await tester.pumpAndSettle();
      expect(maskSummary('Any mask'), findsOneWidget);
      expect(isTicked(tester, 'Englisch'), isFalse);

      expect(changes, <Set<String>>[
        <String>{'m_en'},
        <String>{'m_en', 'm_fr'},
        <String>{'m_fr'},
        <String>{},
        <String>{'m_en'},
        <String>{},
      ]);
    });

    testWidgets('a search returns hits only from decks on the ticked masks', (
      WidgetTester tester,
    ) async {
      desktopSurface(tester);
      await tester.pumpWidget(
        lexiconApp(
          deck: sampleDeck(),
          folders: twoMasks(),
          initialSource: LexiconSource.folder,
          initialSearchFolder: '/decks',
          initialMaskIds: <String>{'m_fr'},
        ),
      );
      await tester.pumpAndSettle();
      expect(maskSummary('Französisch'), findsOneWidget);

      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(find.text('Results: 1'), findsOneWidget);
      expect(find.text('maison'), findsOneWidget);
      expect(find.text('house'), findsNothing);

      await tester.tap(find.byKey(maskSelectorKey));
      await tester.pumpAndSettle();
      await tester.tap(tickEntry('Any mask'));
      await tester.pumpAndSettle();
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(find.text('Results: 3'), findsOneWidget);
    });

    testWidgets('a ticked mask no longer in the folder drops out when it is '
        'read again', (WidgetTester tester) async {
      desktopSurface(tester);
      final List<Set<String>> changes = <Set<String>>[];
      final _FakeFolders folders = twoMasks();
      await tester.pumpWidget(
        lexiconApp(
          deck: sampleDeck(),
          folders: folders,
          initialSource: LexiconSource.folder,
          initialSearchFolder: '/decks',
          initialMaskIds: <String>{'m_en', 'm_fr'},
          onMaskIdsChanged: changes.add,
        ),
      );
      await tester.pumpAndSettle();
      expect(maskSummary('2 masks'), findsOneWidget);

      folders.decks['/decks'] = <String, LearningDeck>{
        '/decks/fr/b.vok': french,
      };
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(maskSummary('Französisch'), findsOneWidget);
      expect(find.text('Results: 1'), findsOneWidget);

      // With no ticked mask left, the selector is back at Any mask, and the
      // search covers the whole folder.
      folders.decks['/decks'] = <String, LearningDeck>{
        '/decks/de/c.vok': maskDeck('m_de', 'Deutsch', <String>['Haus', 'Hund']),
      };
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(maskSummary('Any mask'), findsOneWidget);
      expect(find.text('Results: 2'), findsOneWidget);
      expect(changes, <Set<String>>[
        <String>{'m_fr'},
        <String>{},
      ]);
    });

    testWidgets('an older read finishing last does not bring back a mask a '
        'later search found gone', (WidgetTester tester) async {
      desktopSurface(tester);
      final Completer<void> openingRead = Completer<void>();
      final _FakeFolders folders = twoMasks()..gates.add(openingRead);
      await tester.pumpWidget(
        lexiconApp(
          deck: sampleDeck(),
          folders: folders,
          initialSource: LexiconSource.folder,
          initialSearchFolder: '/decks',
          initialMaskIds: <String>{'m_en'},
        ),
      );
      await tester.pump();

      // The English deck is deleted while the opening read is still out;
      // the search reads the folder as it is now.
      folders.decks['/decks'] = <String, LearningDeck>{
        '/decks/fr/b.vok': french,
      };
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(maskSummary('Any mask'), findsOneWidget);

      openingRead.complete();
      await tester.pumpAndSettle();
      expect(maskSummary('Any mask'), findsOneWidget);
      await tester.tap(find.byKey(maskSelectorKey));
      await tester.pumpAndSettle();
      expect(tickEntry('Englisch'), findsNothing);
      expect(tickEntry('Französisch'), findsOneWidget);
    });

    testWidgets('a failed read changes neither the list nor the selection', (
      WidgetTester tester,
    ) async {
      desktopSurface(tester);
      final List<Set<String>> changes = <Set<String>>[];
      final _FakeFolders folders = twoMasks(pickAnswers: <String?>[null]);
      await tester.pumpWidget(
        lexiconApp(
          deck: sampleDeck(),
          folders: folders,
          initialSource: LexiconSource.folder,
          initialSearchFolder: '/decks',
          initialMaskIds: <String>{'m_en'},
          onMaskIdsChanged: changes.add,
        ),
      );
      await tester.pumpAndSettle();

      folders.decks.remove('/decks');
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(
        find.text('Search directory does not exist: /decks'),
        findsOneWidget,
      );
      expect(maskSummary('Englisch'), findsOneWidget);
      tester
          .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
          .clearSnackBars();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(maskSelectorKey));
      await tester.pumpAndSettle();
      expect(tickEntry('Französisch'), findsOneWidget);
      expect(changes, isEmpty);
    });

    testWidgets('changing the search folder resets the selection to Any '
        'mask', (WidgetTester tester) async {
      desktopSurface(tester);
      final List<Set<String>> changes = <Set<String>>[];
      final _FakeFolders folders = twoMasks(pickAnswers: <String?>['/other'])
        ..decks['/other'] = <String, LearningDeck>{'/other/a.vok': english};
      await tester.pumpWidget(
        lexiconApp(
          deck: sampleDeck(),
          folders: folders,
          initialSource: LexiconSource.folder,
          initialSearchFolder: '/decks',
          initialMaskIds: <String>{'m_en'},
          onMaskIdsChanged: changes.add,
        ),
      );
      await tester.pumpAndSettle();
      expect(maskSummary('Englisch'), findsOneWidget);

      await tester.tap(find.text('Change folder...'));
      await tester.pumpAndSettle();
      expect(maskSummary('Any mask'), findsOneWidget);
      expect(changes, <Set<String>>[<String>{}]);
      // The new folder's masks are listed.
      await tester.tap(find.byKey(maskSelectorKey));
      await tester.pumpAndSettle();
      expect(tickEntry('Englisch'), findsOneWidget);
      expect(tickEntry('Französisch'), findsNothing);
    });

    testWidgets('Load results works with one mask ticked', (
      WidgetTester tester,
    ) async {
      desktopSurface(tester);
      LearningDeck? loadedDeck;
      await tester.pumpWidget(
        lexiconApp(
          deck: sampleDeck(),
          folders: twoMasks(),
          initialSource: LexiconSource.folder,
          initialSearchFolder: '/decks',
          onLoadFoundDeck: (LearningDeck deck) => loadedDeck = deck,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Load found units'));
      await tester.pumpAndSettle();

      // Hits from two masks cannot be loaded together.
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Load results'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'The found units belong to different masks and cannot be loaded '
          'together.',
        ),
        findsOneWidget,
      );
      expect(loadedDeck, isNull);
      tester
          .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
          .clearSnackBars();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(maskSelectorKey));
      await tester.pumpAndSettle();
      await tester.tap(tickEntry('Englisch'));
      await tester.pumpAndSettle();
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Load results'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(loadedDeck, isNotNull);
      expect(loadedDeck!.mask.maskId, 'm_en');
      expect(loadedDeck!.units, hasLength(2));
    });
  });

  group('the Category field in Folder mode', () {
    // Two revisions of one French mask, whose category 1 was renamed and
    // category 3 deleted in the newer one, and an English mask.
    final LearningDeck frenchNew = revisionDeck(
      'm_fr',
      'Französisch',
      revision: 3,
      categories: <(int, String)>[(1, 'Verben'), (2, 'Nomen')],
      units: <(int, String)>[(1, 'aller'), (2, 'maison')],
    );
    final LearningDeck frenchOld = revisionDeck(
      'm_fr',
      'Französisch',
      revision: 1,
      categories: <(int, String)>[
        (1, 'Verb'),
        (2, 'Nomen'),
        (3, 'Redewendungen'),
      ],
      units: <(int, String)>[(1, 'être'), (2, 'chat'), (3, 'ça va')],
    );
    final LearningDeck english = revisionDeck(
      'm_en',
      'Englisch',
      categories: <(int, String)>[(1, 'Word'), (2, 'Phrase')],
      units: <(int, String)>[(1, 'go'), (2, 'good morning')],
    );
    _FakeFolders folder() => _FakeFolders()
      ..decks['/decks'] = <String, LearningDeck>{
        '/decks/fr/neu.vok': frenchNew,
        '/decks/en/a.vok': english,
        '/decks/fr/alt.vok': frenchOld,
      };

    Future<void> tickMasks(WidgetTester tester, List<String> labels) async {
      await tester.tap(find.byKey(maskSelectorKey));
      await tester.pumpAndSettle();
      for (final String label in labels) {
        await tester.tap(tickEntry(label));
        await tester.pumpAndSettle();
      }
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();
    }

    testWidgets('is enabled only while exactly one mask is ticked, and shows '
        'Any category otherwise', (WidgetTester tester) async {
      desktopSurface(tester);
      await tester.pumpWidget(
        lexiconApp(
          deck: sampleDeck(),
          folders: folder(),
          initialSource: LexiconSource.folder,
          initialSearchFolder: '/decks',
          initialCategories: const LexiconCategorySelection(
            maskId: 'm_fr',
            categoryIds: <int>{2},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(categoryFieldEnabled(tester), isFalse);
      expect(categorySummary('Any category'), findsOneWidget);
      await tester.tap(find.byKey(categorySelectorKey));
      await tester.pumpAndSettle();
      expect(tickEntry('Any category'), findsNothing);

      await tickMasks(tester, <String>['Französisch']);
      expect(categoryFieldEnabled(tester), isTrue);
      expect(categorySummary('Nomen'), findsOneWidget);

      await tickMasks(tester, <String>['Englisch']);
      expect(categoryFieldEnabled(tester), isFalse);
      expect(categorySummary('Any category'), findsOneWidget);
    });

    testWidgets('lists the categories merged across the revisions, each named '
        'and placed as in the newest revision that has it', (
      WidgetTester tester,
    ) async {
      desktopSurface(tester);
      await tester.pumpWidget(
        lexiconApp(
          deck: sampleDeck(),
          folders: folder(),
          initialSource: LexiconSource.folder,
          initialSearchFolder: '/decks',
          initialMaskIds: <String>{'m_fr'},
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(categorySelectorKey));
      await tester.pumpAndSettle();

      final List<String> order = <String>[
        'Any category',
        'Verben',
        'Nomen',
        'Redewendungen',
      ];
      for (var i = 1; i < order.length; i += 1) {
        expect(
          tester.getTopLeft(tickEntry(order[i - 1])).dy,
          lessThan(tester.getTopLeft(tickEntry(order[i])).dy),
        );
      }
      expect(tickEntry('Verb'), findsNothing);
      expect(tickEntry('Word'), findsNothing);
    });

    testWidgets('a search keeps only the ticked categories, across every deck '
        'of the mask, and Load results makes a deck of just those units', (
      WidgetTester tester,
    ) async {
      desktopSurface(tester);
      final List<LexiconCategorySelection> changes =
          <LexiconCategorySelection>[];
      LearningDeck? loadedDeck;
      await tester.pumpWidget(
        lexiconApp(
          deck: sampleDeck(),
          folders: folder(),
          initialSource: LexiconSource.folder,
          initialSearchFolder: '/decks',
          initialMaskIds: <String>{'m_fr'},
          onCategoriesChanged: changes.add,
          onLoadFoundDeck: (LearningDeck deck) => loadedDeck = deck,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(categorySelectorKey));
      await tester.pumpAndSettle();
      await tester.tap(tickEntry('Verben'));
      await tester.pumpAndSettle();
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();
      expect(categorySummary('Verben'), findsOneWidget);
      expect(changes, <LexiconCategorySelection>[
        const LexiconCategorySelection(maskId: 'm_fr', categoryIds: <int>{1}),
      ]);

      await tester.tap(find.text('Load found units'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(find.text('Results: 2'), findsOneWidget);
      expect(find.text('aller'), findsOneWidget);
      expect(find.text('être'), findsOneWidget);
      expect(find.text('maison'), findsNothing);
      expect(find.text('go'), findsNothing);

      await tester.tap(find.text('Load results'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(loadedDeck, isNotNull);
      // Re-keyed onto the newest revision.
      expect(loadedDeck!.mask.maskId, 'm_fr');
      expect(loadedDeck!.mask.revision, 3);
      expect(
        <String>[
          for (final LearningUnit unit in loadedDeck!.units)
            '${unit.categoryId} ${unit.valueForFieldId(0).plainText}',
        ],
        <String>['1 aller', '1 être'],
      );
    });

    testWidgets('the ticked categories are kept across a switch to Current '
        'deck on the same mask, and a different mask shows Any category', (
      WidgetTester tester,
    ) async {
      desktopSurface(tester);
      final List<LexiconCategorySelection> changes =
          <LexiconCategorySelection>[];
      await tester.pumpWidget(
        lexiconApp(
          deck: frenchNew,
          folders: folder(),
          initialSource: LexiconSource.folder,
          initialSearchFolder: '/decks',
          initialMaskIds: <String>{'m_fr'},
          onCategoriesChanged: changes.add,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(categorySelectorKey));
      await tester.pumpAndSettle();
      await tester.tap(tickEntry('Verben'));
      await tester.pumpAndSettle();
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Current deck'));
      await tester.pumpAndSettle();
      expect(categorySummary('Verben'), findsOneWidget);
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(find.text('Results: 1'), findsOneWidget);
      expect(find.text('aller'), findsOneWidget);

      // Ticked in Current deck, it applies back in Folder.
      await tester.tap(find.byKey(categorySelectorKey));
      await tester.pumpAndSettle();
      await tester.tap(tickEntry('Nomen'));
      await tester.pumpAndSettle();
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Folder'));
      await tester.pumpAndSettle();
      expect(categorySummary('2 categories'), findsOneWidget);

      // Another single mask: enabled, but none of its categories ticked.
      await tickMasks(tester, <String>['Englisch', 'Französisch']);
      expect(maskSummary('Englisch'), findsOneWidget);
      expect(categoryFieldEnabled(tester), isTrue);
      expect(categorySummary('Any category'), findsOneWidget);
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(find.text('Results: 2'), findsOneWidget);

      // Only ticking changed what is remembered.
      expect(changes, <LexiconCategorySelection>[
        const LexiconCategorySelection(maskId: 'm_fr', categoryIds: <int>{1}),
        const LexiconCategorySelection(
          maskId: 'm_fr',
          categoryIds: <int>{1, 2},
        ),
      ]);
    });

    testWidgets('a ticked category gone from every deck stops applying, and '
        'nothing is reset', (WidgetTester tester) async {
      desktopSurface(tester);
      final List<LexiconCategorySelection> changes =
          <LexiconCategorySelection>[];
      final _FakeFolders folders = folder();
      await tester.pumpWidget(
        lexiconApp(
          deck: sampleDeck(),
          folders: folders,
          initialSource: LexiconSource.folder,
          initialSearchFolder: '/decks',
          initialMaskIds: <String>{'m_fr'},
          initialCategories: const LexiconCategorySelection(
            maskId: 'm_fr',
            categoryIds: <int>{3},
          ),
          onCategoriesChanged: changes.add,
        ),
      );
      await tester.pumpAndSettle();
      expect(categorySummary('Redewendungen'), findsOneWidget);

      // Only the older deck had Redewendungen.
      folders.decks['/decks'] = <String, LearningDeck>{
        '/decks/fr/neu.vok': frenchNew,
        '/decks/en/a.vok': english,
      };
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(categorySummary('Any category'), findsOneWidget);
      expect(find.text('Results: 2'), findsOneWidget);
      expect(changes, isEmpty);
    });
  });
}

const ValueKey<String> maskSelectorKey = ValueKey<String>(
  'lexiconMaskSelector',
);

const ValueKey<String> categorySelectorKey = ValueKey<String>(
  'lexiconCategorySelector',
);

/// The field of the selector keyed [key] showing [text] as its summary.
/// Scoped to the field, because the open list is built beneath the selector
/// too.
Finder selectorSummary(Key key, String text) => find.descendant(
  of: find.descendant(of: find.byKey(key), matching: find.byType(InputDecorator)),
  matching: find.text(text),
);

Finder maskSummary(String text) => selectorSummary(maskSelectorKey, text);

Finder categorySummary(String text) =>
    selectorSummary(categorySelectorKey, text);

/// Whether the Category field can be opened.
bool categoryFieldEnabled(WidgetTester tester) => tester
    .widget<InputDecorator>(
      find.descendant(
        of: find.byKey(categorySelectorKey),
        matching: find.byType(InputDecorator),
      ),
    )
    .decoration
    .enabled;

/// The open selector's entry labelled [label].
Finder tickEntry(String label) =>
    find.widgetWithText(CheckboxMenuButton, label);

bool isTicked(WidgetTester tester, String label) =>
    tester.widget<CheckboxMenuButton>(tickEntry(label)).value ?? false;

/// The style [text] is painted in, as its paragraph resolved it.
TextStyle paintedStyle(WidgetTester tester, Finder text) =>
    tester.renderObject<RenderParagraph>(text).text.style!;

/// A deck whose mask has the categories Word (id 1) and Phrase (id 2), in
/// that order: two Words, "dog" and "cat", and one Phrase, "good morning".
LearningDeck twoCategoryDeck() {
  final LearningDeck base = sampleDeck();
  final List<FieldDefinition> fields = base.mask.categories.single.fields;
  LearningUnit unit(int categoryId, String question) => LearningUnit(
    categoryId: categoryId,
    fields: <int, FieldValue>{
      0: FieldValue.plain(question),
      1: FieldValue.plain('$question!'),
    },
  );
  return LearningDeck(
    mask: base.mask.copyWith(
      categories: <CategoryDefinition>[
        CategoryDefinition(id: 1, name: 'Word', fields: fields),
        CategoryDefinition(id: 2, name: 'Phrase', fields: fields),
      ],
    ),
    units: <LearningUnit>[
      unit(1, 'dog'),
      unit(2, 'good morning'),
      unit(1, 'cat'),
    ],
  );
}

/// A deck on its own mask [maskId] named [name], one unit per question.
LearningDeck maskDeck(String maskId, String name, List<String> questions) {
  final LearningDeck base = sampleDeck();
  return LearningDeck(
    mask: base.mask.copyWith(maskId: maskId, name: name),
    units: <LearningUnit>[
      for (final String question in questions)
        LearningUnit(
          categoryId: 1,
          fields: <int, FieldValue>{
            0: FieldValue.plain(question),
            1: FieldValue.plain('$question!'),
          },
        ),
    ],
  );
}

/// A deck on the mask [maskId] named [name] in [revision], with the
/// [categories] given as id and name, and one unit per category id and
/// question in [units].
LearningDeck revisionDeck(
  String maskId,
  String name, {
  int revision = 0,
  required List<(int, String)> categories,
  required List<(int, String)> units,
}) {
  final LearningDeck base = sampleDeck();
  final List<FieldDefinition> fields = base.mask.categories.single.fields;
  return LearningDeck(
    mask: base.mask.copyWith(
      maskId: maskId,
      name: name,
      revision: revision,
      categories: <CategoryDefinition>[
        for (final (int id, String categoryName) in categories)
          CategoryDefinition(id: id, name: categoryName, fields: fields),
      ],
    ),
    units: <LearningUnit>[
      for (final (int categoryId, String question) in units)
        LearningUnit(
          categoryId: categoryId,
          fields: <int, FieldValue>{
            0: FieldValue.plain(question),
            1: FieldValue.plain('$question!'),
          },
        ),
    ],
  );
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

  /// Holds back the reads begun next, one gate each, until a test completes
  /// it. A held read still answers with the folder as it was when it began.
  final List<Completer<void>> gates = <Completer<void>>[];

  Future<Map<String, LearningDeck>> read(String folder) async {
    readFolders.add(folder);
    final Map<String, LearningDeck>? found = decks[folder];
    if (gates.isNotEmpty) {
      await gates.removeAt(0).future;
    }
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
  Set<String> initialMaskIds = const <String>{},
  LexiconCategorySelection initialCategories = LexiconCategorySelection.none,
  ValueChanged<LexiconSource>? onSourceChanged,
  ValueChanged<String>? onSearchFolderChanged,
  ValueChanged<Set<String>>? onMaskIdsChanged,
  ValueChanged<LexiconCategorySelection>? onCategoriesChanged,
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
        initialMaskIds: initialMaskIds,
        initialCategories: initialCategories,
        onSourceChanged: onSourceChanged ?? (_) {},
        onSearchFolderChanged: onSearchFolderChanged ?? (_) {},
        onMaskIdsChanged: onMaskIdsChanged ?? (_) {},
        onCategoriesChanged: onCategoriesChanged ?? (_) {},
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
