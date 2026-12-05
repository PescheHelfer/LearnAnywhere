import 'package:learn_anywhere_core/core.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  group('folderMaskChoices', () {
    test('decks sharing a mask ID give one entry named after the newest '
        'revision, whatever order the folder gives them in', () {
      final List<FolderMaskChoice> choices = folderMaskChoices(
        decksBySource: <String, LearningDeck>{
          '/decks/a.vok': _deck('m_a', 'Englisch alt', revision: 2),
          '/decks/b.vok': _deck('m_a', 'Englisch', revision: 5),
          '/decks/c.vok': _deck('m_a', 'Englisch mittel', revision: 3),
        },
        searchFolder: '/decks',
        context: p.posix,
      );

      expect(choices, hasLength(1));
      expect(choices.single.maskId, 'm_a');
      expect(choices.single.label, 'Englisch');
      expect(choices.single.mask.revision, 5);
    });

    test('two masks of the same name each name a folder relative to the '
        'search folder, on Windows paths', () {
      final List<FolderMaskChoice> choices = folderMaskChoices(
        decksBySource: <String, LearningDeck>{
          r'C:\Decks\Schule\Englisch 2\unit 1.vok': _deck('m_a', 'Englisch'),
          r'C:\Decks\Privat\reise.vok': _deck('m_b', 'Englisch'),
          r'C:\Decks\Schule\Englisch 2\unit 2.vok': _deck('m_a', 'Englisch'),
        },
        searchFolder: r'C:\Decks',
        context: p.windows,
      );

      expect(_labels(choices), <String>[
        'Englisch (Privat)',
        r'Englisch (Schule\Englisch 2)',
      ]);
    });

    test('two masks of the same name each name a folder relative to the '
        'search folder, on POSIX paths', () {
      final List<FolderMaskChoice> choices = folderMaskChoices(
        decksBySource: <String, LearningDeck>{
          '/home/me/Decks/Schule/Englisch 2/unit.vok': _deck('m_a', 'Englisch'),
          '/home/me/Decks/reise.vok': _deck('m_b', 'Englisch'),
          // A backslash is an ordinary file-name character here.
          r'/home/me/Decks/a\b/x.vok': _deck('m_c', 'Englisch'),
        },
        searchFolder: '/home/me/Decks',
        context: p.posix,
      );

      // A deck right in the search folder names the search folder itself.
      expect(_labels(choices), <String>[
        r'Englisch (a\b)',
        'Englisch (Decks)',
        'Englisch (Schule/Englisch 2)',
      ]);
    });

    test('same-named masks sharing a folder each name a folder only they '
        'use, where they have one', () {
      final List<FolderMaskChoice> choices = folderMaskChoices(
        decksBySource: <String, LearningDeck>{
          '/decks/Alpha/a.vok': _deck('m_a', 'Englisch'),
          '/decks/Alpha/b.vok': _deck('m_b', 'Englisch'),
          '/decks/X/a.vok': _deck('m_a', 'Englisch'),
          '/decks/Y/b.vok': _deck('m_b', 'Englisch'),
          '/decks/Alpha/c.vok': _deck('m_c', 'Englisch'),
        },
        searchFolder: '/decks',
        context: p.posix,
      );

      // m_c has no folder of its own, so it names its first one.
      expect(_labels(choices), <String>[
        'Englisch (Alpha)',
        'Englisch (X)',
        'Englisch (Y)',
      ]);
    });

    test('a unique name shows no folder, and entries are sorted by name', () {
      final List<FolderMaskChoice> choices = folderMaskChoices(
        decksBySource: <String, LearningDeck>{
          '/decks/z/z.vok': _deck('m_z', 'Spanisch'),
          '/decks/e/e.vok': _deck('m_e', 'englisch'),
          '/decks/f/f.vok': _deck('m_f', 'Französisch'),
          '/decks/d/d.vok': _deck('m_d', 'Deutsch'),
        },
        searchFolder: '/decks',
        context: p.posix,
      );

      expect(_labels(choices), <String>[
        'Deutsch',
        'englisch',
        'Französisch',
        'Spanisch',
      ]);
      expect(choices.map((FolderMaskChoice choice) => choice.maskId), <String>[
        'm_d',
        'm_e',
        'm_f',
        'm_z',
      ]);
    });

    group('merged categories', () {
      test('a category in two revisions is named as in the newer one', () {
        final List<FolderMaskChoice> choices = folderMaskChoices(
          decksBySource: <String, LearningDeck>{
            '/decks/new.vok': _deck(
              'm_fr',
              'Französisch',
              revision: 4,
              categories: <(int, String)>[(0, 'Verben'), (1, 'Nomen')],
            ),
            '/decks/old.vok': _deck(
              'm_fr',
              'Französisch',
              revision: 2,
              categories: <(int, String)>[(0, 'Verb'), (1, 'Nomen')],
            ),
          },
          searchFolder: '/decks',
          context: p.posix,
        );

        expect(_categories(choices.single), <String>['0 Verben', '1 Nomen']);
      });

      test('categories only in older revisions follow the newest revision\'s, '
          'newer before older, in each revision\'s own order', () {
        final List<FolderMaskChoice> choices = folderMaskChoices(
          decksBySource: <String, LearningDeck>{
            '/decks/a.vok': _deck(
              'm_fr',
              'Französisch',
              revision: 1,
              categories: <(int, String)>[(3, 'Zahlen'), (0, 'Verb')],
            ),
            '/decks/b.vok': _deck(
              'm_fr',
              'Französisch',
              revision: 6,
              // Reordered in the newest revision: its order wins.
              categories: <(int, String)>[(2, 'Adjektive'), (0, 'Verben')],
            ),
            '/decks/c.vok': _deck(
              'm_fr',
              'Französisch',
              revision: 3,
              categories: <(int, String)>[(0, 'Verb'), (4, 'Sätze')],
            ),
          },
          searchFolder: '/decks',
          context: p.posix,
        );

        expect(_categories(choices.single), <String>[
          '2 Adjektive',
          '0 Verben',
          '4 Sätze',
          '3 Zahlen',
        ]);
      });

      test('a category deleted in the newest revision is still listed while '
          'an older deck uses it', () {
        final LearningDeck older = _deck(
          'm_fr',
          'Französisch',
          revision: 2,
          categories: <(int, String)>[(0, 'Verben'), (1, 'Redewendungen')],
        );
        final List<FolderMaskChoice> choices = folderMaskChoices(
          decksBySource: <String, LearningDeck>{
            '/decks/new.vok': _deck(
              'm_fr',
              'Französisch',
              revision: 3,
              categories: <(int, String)>[(0, 'Verben')],
            ),
            '/decks/old.vok': older.copyWith(
              units: <LearningUnit>[
                const LearningUnit(categoryId: 1, fields: <int, FieldValue>{}),
              ],
            ),
          },
          searchFolder: '/decks',
          context: p.posix,
        );

        expect(_categories(choices.single), <String>[
          '0 Verben',
          '1 Redewendungen',
        ]);
        // The choice's mask is still the newest revision, without it.
        expect(choices.single.mask.categories, hasLength(1));
      });

      test('each mask lists only its own categories', () {
        final List<FolderMaskChoice> choices = folderMaskChoices(
          decksBySource: <String, LearningDeck>{
            '/decks/fr.vok': _deck(
              'm_fr',
              'Französisch',
              categories: <(int, String)>[(0, 'Verben')],
            ),
            '/decks/en.vok': _deck(
              'm_en',
              'Englisch',
              categories: <(int, String)>[(0, 'Words'), (1, 'Phrases')],
            ),
          },
          searchFolder: '/decks',
          context: p.posix,
        );

        expect(choices.map(_categories), <List<String>>[
          <String>['0 Words', '1 Phrases'],
          <String>['0 Verben'],
        ]);
      });
    });

    test('no decks give no choices', () {
      expect(
        folderMaskChoices(
          decksBySource: const <String, LearningDeck>{},
          searchFolder: '/decks',
          context: p.posix,
        ),
        isEmpty,
      );
    });
  });
}

List<String> _labels(List<FolderMaskChoice> choices) => <String>[
  for (final FolderMaskChoice choice in choices) choice.label,
];

/// Each merged category as `'<id> <name>'`, in the order listed.
List<String> _categories(FolderMaskChoice choice) => <String>[
  for (final CategoryDefinition category in choice.categories)
    '${category.id} ${category.name}',
];

LearningDeck _deck(
  String maskId,
  String name, {
  int revision = 0,
  List<(int, String)> categories = const <(int, String)>[],
}) {
  return LearningDeck(
    mask: LearningMask(
      maskId: maskId,
      name: name,
      direction1Label: 'Direction 1',
      direction2Label: 'Direction 2',
      categories: <CategoryDefinition>[
        for (final (int id, String categoryName) in categories)
          CategoryDefinition(
            id: id,
            name: categoryName,
            fields: const <FieldDefinition>[],
          ),
      ],
      revision: revision,
    ),
    units: const <LearningUnit>[],
  );
}
