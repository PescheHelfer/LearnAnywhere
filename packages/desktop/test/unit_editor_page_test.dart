import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learn_anywhere_core/core.dart';
import 'package:learn_anywhere_desktop/src/editor/unit_editor_page.dart';
import 'package:learn_anywhere_ui_kit/learn_anywhere_ui_kit.dart';

void main() {
  const LearningMask mask = LearningMask(
    maskId: 'm_new_unit-editor-fixture',
    name: 'Fixture',
    direction1Label: 'A',
    direction2Label: 'B',
    categories: <CategoryDefinition>[
      CategoryDefinition(
        id: 0,
        name: 'Cat',
        fields: <FieldDefinition>[
          FieldDefinition(
            id: 0,
            name: 'Question',
            length: 40,
            equalGroup: 0,
            role1: FieldRole.question,
            role2: FieldRole.answer,
          ),
        ],
      ),
    ],
  );

  testWidgets(
    'F12 reports the current unit\'s one-based position, and the badge '
    'follows the flag on navigation',
    (WidgetTester tester) async {
      LearningDeck deck = LearningDeck(
        mask: mask,
        units: const <LearningUnit>[
          LearningUnit(
            categoryId: 0,
            fields: <int, FieldValue>{0: FieldValue.plain('one')},
          ),
          LearningUnit(
            categoryId: 0,
            fields: <int, FieldValue>{0: FieldValue.plain('two')},
            direction1Flags: DifficultFlags(manual: true),
          ),
        ],
      );
      final List<(int, QueryDirection)> toggled = <(int, QueryDirection)>[];
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates:
              LearnAnywhereLocalizations.localizationsDelegates,
          supportedLocales: LearnAnywhereLocalizations.supportedLocales,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return UnitEditorPage(
                  deck: deck,
                  onChanged: (LearningDeck value, {int? insertedAt, int? deletedAt}) {
                    setState(() => deck = value);
                  },
                  onDone: () {},
                  onCancel: () {},
                  onToggleDifficult:
                      (int unitIndex, QueryDirection direction) {
                        toggled.add((unitIndex, direction));
                        setState(
                          () => deck = toggleDifficultAt(
                            deck,
                            unitIndex,
                            direction,
                          ),
                        );
                      },
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // First unit carries no flag.
      expect(find.byTooltip('Manual flag'), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.f3);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Manual flag'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.f12);
      await tester.pumpAndSettle();
      // Plain F12 acts on Direction 1 in the editor.
      expect(toggled, <(int, QueryDirection)>[(2, QueryDirection.direction1)]);
      expect(find.byTooltip('Manual flag'), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.f2);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Manual flag'), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.f12);
      await tester.pumpAndSettle();
      expect(toggled, <(int, QueryDirection)>[
        (2, QueryDirection.direction1),
        (1, QueryDirection.direction1),
      ]);
      expect(find.byTooltip('Manual flag'), findsOneWidget);
    },
  );

  testWidgets(
    'Shift+F12 toggles Direction 2, and each direction has its own pill and '
    'badge showing the pending flag',
    (WidgetTester tester) async {
      LearningDeck deck = const LearningDeck(
        mask: mask,
        units: <LearningUnit>[
          LearningUnit(
            categoryId: 0,
            fields: <int, FieldValue>{0: FieldValue.plain('one')},
          ),
        ],
      );
      final List<(int, QueryDirection)> toggled = <(int, QueryDirection)>[];
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates:
              LearnAnywhereLocalizations.localizationsDelegates,
          supportedLocales: LearnAnywhereLocalizations.supportedLocales,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return UnitEditorPage(
                  deck: deck,
                  onChanged:
                      (LearningDeck value, {int? insertedAt, int? deletedAt}) {
                        setState(() => deck = value);
                      },
                  onDone: () {},
                  onCancel: () {},
                  onToggleDifficult:
                      (int unitIndex, QueryDirection direction) {
                        toggled.add((unitIndex, direction));
                        setState(
                          () => deck = toggleDifficultAt(
                            deck,
                            unitIndex,
                            direction,
                          ),
                        );
                      },
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Finder pill1 = find.byKey(const Key('editorDifficultPill1'));
      final Finder pill2 = find.byKey(const Key('editorDifficultPill2'));
      final Finder badge1 = find.byKey(const Key('editorDifficultBadge1'));
      final Finder badge2 = find.byKey(const Key('editorDifficultBadge2'));
      bool filled(Finder pill) =>
          find.descendant(of: pill, matching: find.byType(FilledButton))
              .evaluate()
              .isNotEmpty;

      // Both outlined; each tooltip names the mask's label for its direction.
      expect(filled(pill1), isFalse);
      expect(filled(pill2), isFalse);
      expect(
        find.descendant(of: pill1, matching: find.byTooltip('A')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: pill2, matching: find.byTooltip('B')),
        findsOneWidget,
      );
      expect(badge1, findsNothing);
      expect(badge2, findsNothing);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.f12);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(toggled, <(int, QueryDirection)>[(1, QueryDirection.direction2)]);
      expect(filled(pill1), isFalse);
      expect(filled(pill2), isTrue);
      expect(badge1, findsNothing);
      expect(
        find.descendant(of: badge2, matching: find.text('Difficult 2')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: badge2, matching: find.byIcon(Icons.flag)),
        findsOneWidget,
      );
      expect(find.byTooltip('Manual flag'), findsOneWidget);

      // The pill does what its key does.
      await tester.tap(pill1);
      await tester.pumpAndSettle();
      expect(toggled, <(int, QueryDirection)>[
        (1, QueryDirection.direction2),
        (1, QueryDirection.direction1),
      ]);
      expect(filled(pill1), isTrue);
      expect(
        find.descendant(of: badge1, matching: find.text('Difficult 1')),
        findsOneWidget,
      );
      expect(badge2, findsOneWidget);
    },
  );

  testWidgets(
    'deleting the last unit leaves the empty editor focusable '
    '(Enter still inserts a unit)',
    (WidgetTester tester) async {
      LearningDeck deck = const LearningDeck(
        mask: mask,
        units: <LearningUnit>[
          LearningUnit(
            categoryId: 0,
            fields: <int, FieldValue>{0: FieldValue.plain('only')},
          ),
        ],
      );
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates:
              LearnAnywhereLocalizations.localizationsDelegates,
          supportedLocales: LearnAnywhereLocalizations.supportedLocales,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return UnitEditorPage(
                  deck: deck,
                  onChanged: (LearningDeck value, {int? insertedAt, int? deletedAt}) {
                    setState(() => deck = value);
                  },
                  onDone: () {},
                  onCancel: () {},
                  onToggleDifficult: (int _, QueryDirection _) {},
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.f7);
      await tester.pumpAndSettle();
      expect(find.text('Please confirm'), findsOneWidget);

      final Finder confirmDialog = find.byType(AlertDialog);
      await tester.tap(
        find.descendant(of: confirmDialog, matching: find.text('Delete')),
      );
      await tester.pumpAndSettle();

      expect(find.text('No learning units'), findsOneWidget);

      // The empty state has no focusable widget of its own; Enter must
      // still reach the page's root Shortcuts and insert a unit (the
      // _EnterIntent -> _appendUnit() flow; one category, so no dialog).
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(deck.units, hasLength(1));
      expect(find.text('Unit 1 of 1 - Cat'), findsOneWidget);
    },
  );

  group('inserting a unit', () {
    const LearningMask twoCategoryMask = LearningMask(
      maskId: 'm_new_unit-editor-two-categories',
      name: 'Fixture',
      direction1Label: 'A',
      direction2Label: 'B',
      categories: <CategoryDefinition>[
        CategoryDefinition(
          id: 0,
          name: 'Nouns',
          fields: <FieldDefinition>[
            FieldDefinition(
              id: 0,
              name: 'Question',
              length: 40,
              equalGroup: 0,
              role1: FieldRole.question,
              role2: FieldRole.answer,
            ),
          ],
        ),
        CategoryDefinition(
          id: 1,
          name: 'Verbs',
          fields: <FieldDefinition>[
            FieldDefinition(
              id: 0,
              name: 'Question',
              length: 40,
              equalGroup: 0,
              role1: FieldRole.question,
              role2: FieldRole.answer,
            ),
          ],
        ),
      ],
    );

    Future<LearningDeck Function()> pumpEditor(
      WidgetTester tester,
      LearningDeck initial,
    ) async {
      LearningDeck deck = initial;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates:
              LearnAnywhereLocalizations.localizationsDelegates,
          supportedLocales: LearnAnywhereLocalizations.supportedLocales,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return UnitEditorPage(
                  deck: deck,
                  onChanged:
                      (LearningDeck value, {int? insertedAt, int? deletedAt}) {
                        setState(() => deck = value);
                      },
                  onDone: () {},
                  onCancel: () {},
                  onToggleDifficult: (int _, QueryDirection _) {},
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return () => deck;
    }

    List<String> firstFields(LearningDeck deck) => <String>[
      for (final LearningUnit unit in deck.units)
        unit.valueForFieldId(0).plainText,
    ];

    testWidgets(
      'on a one-category mask, F8 inserts before the current unit and F3 on '
      'the last unit appends, without the Choose category dialog',
      (WidgetTester tester) async {
        final LearningDeck Function() deck = await pumpEditor(
          tester,
          const LearningDeck(
            mask: mask,
            units: <LearningUnit>[
              LearningUnit(
                categoryId: 0,
                fields: <int, FieldValue>{0: FieldValue.plain('only')},
              ),
            ],
          ),
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.f8);
        await tester.pumpAndSettle();
        expect(find.text('Choose category'), findsNothing);
        expect(firstFields(deck()), <String>['', 'only']);
        expect(find.text('Unit 1 of 2 - Cat'), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.f3);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.f3);
        await tester.pumpAndSettle();
        expect(find.text('Choose category'), findsNothing);
        expect(firstFields(deck()), <String>['', 'only', '']);
        expect(find.text('Unit 3 of 3 - Cat'), findsOneWidget);
      },
    );

    testWidgets(
      'the formatting toolbar stays usable after F8 inserts without a dialog',
      (WidgetTester tester) async {
        await pumpEditor(
          tester,
          const LearningDeck(
            mask: mask,
            units: <LearningUnit>[
              LearningUnit(
                categoryId: 0,
                fields: <int, FieldValue>{0: FieldValue.plain('only')},
              ),
            ],
          ),
        );
        bool boldEnabled() =>
            tester
                .widget<IconButton>(
                  find.ancestor(
                    of: find.byIcon(Icons.format_bold),
                    matching: find.byType(IconButton),
                  ),
                )
                .onPressed !=
            null;

        expect(boldEnabled(), isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.f8);
        await tester.pumpAndSettle();
        expect(find.text('Unit 1 of 2 - Cat'), findsOneWidget);
        expect(boldEnabled(), isTrue);
      },
    );

    testWidgets(
      'on a two-category mask, F8 and F3 on the last unit still ask, '
      'preselecting the category used last',
      (WidgetTester tester) async {
        final LearningDeck Function() deck = await pumpEditor(
          tester,
          const LearningDeck(
            mask: twoCategoryMask,
            units: <LearningUnit>[
              LearningUnit(
                categoryId: 0,
                fields: <int, FieldValue>{0: FieldValue.plain('only')},
              ),
            ],
          ),
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.f8);
        await tester.pumpAndSettle();
        expect(find.text('Choose category'), findsOneWidget);
        await tester.tap(find.text('Verbs'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(deck().units.map((LearningUnit u) => u.categoryId), <int>[1, 0]);

        // Move to the last unit, then F3 appends: the dialog asks again and
        // Continue alone takes the preselected (last used) category.
        await tester.sendKeyEvent(LogicalKeyboardKey.f3);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.f3);
        await tester.pumpAndSettle();
        expect(find.text('Choose category'), findsOneWidget);
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(
          deck().units.map((LearningUnit u) => u.categoryId),
          <int>[1, 0, 1],
        );
      },
    );

    testWidgets(
      'on a mask with no categories, F8 refuses and inserts nothing',
      (WidgetTester tester) async {
        final LearningDeck Function() deck = await pumpEditor(
          tester,
          const LearningDeck(
            mask: LearningMask(
              maskId: 'm_new_unit-editor-no-categories',
              name: 'Fixture',
              direction1Label: 'A',
              direction2Label: 'B',
              categories: <CategoryDefinition>[],
            ),
            units: <LearningUnit>[],
          ),
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.f8);
        await tester.pumpAndSettle();
        expect(find.text('Choose category'), findsNothing);
        expect(find.text('The current mask has no categories.'), findsOneWidget);
        expect(deck().units, isEmpty);
      },
    );
  });

  testWidgets(
    'Text color stores text1 on the selection and removes it when pressed '
    'again, drawing its icon in the theme\'s colour',
    (WidgetTester tester) async {
      final ThemeData theme = LearnAnywhereTheme.darkBlue();
      LearningDeck deck = const LearningDeck(
        mask: mask,
        units: <LearningUnit>[
          LearningUnit(
            categoryId: 0,
            fields: <int, FieldValue>{0: FieldValue.plain('bonjour')},
          ),
        ],
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          localizationsDelegates:
              LearnAnywhereLocalizations.localizationsDelegates,
          supportedLocales: LearnAnywhereLocalizations.supportedLocales,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return UnitEditorPage(
                  deck: deck,
                  onChanged:
                      (LearningDeck value, {int? insertedAt, int? deletedAt}) {
                        setState(() => deck = value);
                      },
                  onDone: () {},
                  onCancel: () {},
                  onToggleDifficult: (int _, QueryDirection _) {},
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Color text1 = theme.extension<LearnAnywhereFormatColours>()!.text1;
      expect(
        tester.widget<Icon>(find.byIcon(Icons.format_color_text)).color,
        text1,
      );

      tester
          .widget<EditableText>(find.byType(EditableText))
          .controller
          .selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 3,
      );
      await tester.pump();

      await tester.tap(find.byTooltip('Text color'));
      await tester.pumpAndSettle();
      expect(
        deck.units.single.valueForFieldId(0),
        FieldValue.rich(<RichTextRun>[
          const RichTextRun(text: 'bon', color: TextColourToken.text1),
          const RichTextRun(text: 'jour'),
        ]),
      );
      expect(
        tester
            .widget<IconButton>(
              find.ancestor(
                of: find.byIcon(Icons.format_color_text),
                matching: find.byType(IconButton),
              ),
            )
            .isSelected,
        isTrue,
      );

      await tester.tap(find.byTooltip('Text color'));
      await tester.pumpAndSettle();
      expect(
        deck.units.single.valueForFieldId(0),
        const FieldValue.plain('bonjour'),
      );
    },
  );

  testWidgets(
    'Highlight stores highlight1 on the selection and removes it when pressed '
    'again, drawing its icon in the theme\'s highlight',
    (WidgetTester tester) async {
      final ThemeData theme = LearnAnywhereTheme.light();
      LearningDeck deck = const LearningDeck(
        mask: mask,
        units: <LearningUnit>[
          LearningUnit(
            categoryId: 0,
            fields: <int, FieldValue>{0: FieldValue.plain('bonjour')},
          ),
        ],
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          localizationsDelegates:
              LearnAnywhereLocalizations.localizationsDelegates,
          supportedLocales: LearnAnywhereLocalizations.supportedLocales,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return UnitEditorPage(
                  deck: deck,
                  onChanged:
                      (LearningDeck value, {int? insertedAt, int? deletedAt}) {
                        setState(() => deck = value);
                      },
                  onDone: () {},
                  onCancel: () {},
                  onToggleDifficult: (int _, QueryDirection _) {},
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Color highlight1 = theme
          .extension<LearnAnywhereFormatColours>()!
          .highlight1;
      expect(
        tester.widget<Icon>(find.byIcon(Icons.format_color_fill)).color,
        highlight1,
      );

      tester
          .widget<EditableText>(find.byType(EditableText))
          .controller
          .selection = const TextSelection(
        baseOffset: 3,
        extentOffset: 7,
      );
      await tester.pump();

      await tester.tap(find.byTooltip('Highlight'));
      await tester.pumpAndSettle();
      expect(
        deck.units.single.valueForFieldId(0),
        FieldValue.rich(<RichTextRun>[
          const RichTextRun(text: 'bon'),
          const RichTextRun(
            text: 'jour',
            highlight: HighlightToken.highlight1,
          ),
        ]),
      );
      expect(
        tester
            .widget<IconButton>(
              find.ancestor(
                of: find.byIcon(Icons.format_color_fill),
                matching: find.byType(IconButton),
              ),
            )
            .isSelected,
        isTrue,
      );

      await tester.tap(find.byTooltip('Highlight'));
      await tester.pumpAndSettle();
      expect(
        deck.units.single.valueForFieldId(0),
        const FieldValue.plain('bonjour'),
      );
    },
  );

  testWidgets(
    'field value containers render with the BUNDLED monospace family',
    (WidgetTester tester) async {
      // The PRD's fixed-width containers size themselves by measuring one
      // character, so they must not fall back to a host font: Consolas and
      // Cascadia Mono do not exist on Linux, and a generic "monospace" request
      // can resolve to a PROPORTIONAL face. Assert the concrete family reaches
      // the rendered field, not just that a fallback list was supplied.
      const LearningDeck deck = LearningDeck(
        mask: mask,
        units: <LearningUnit>[
          LearningUnit(
            categoryId: 0,
            fields: <int, FieldValue>{0: FieldValue.plain('bonjour')},
          ),
        ],
      );
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates:
              LearnAnywhereLocalizations.localizationsDelegates,
          supportedLocales: LearnAnywhereLocalizations.supportedLocales,
          home: Scaffold(
            body: UnitEditorPage(
              deck: deck,
              onChanged:
                  (LearningDeck value, {int? insertedAt, int? deletedAt}) {},
              onDone: () {},
              onCancel: () {},
              onToggleDifficult: (int _, QueryDirection _) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Finder fieldRow = find.byType(FieldRow);
      expect(fieldRow, findsWidgets);
      final Finder valueField = find.descendant(
        of: fieldRow.first,
        matching: find.byType(EditableText),
      );
      expect(valueField, findsOneWidget);
      final EditableText editable = tester.widget<EditableText>(valueField);
      expect(
        editable.style.fontFamily,
        LearnAnywhereTokens.monospaceFamily,
        reason: 'the value column must use the ui_kit-bundled Lab Mono',
      );
      expect(
        editable.style.fontFamilyFallback,
        LearnAnywhereTokens.monospaceFallback,
      );
    },
  );
}
