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

LearningDeck _deck(String maskId, String name, {int revision = 0}) {
  return LearningDeck(
    mask: LearningMask(
      maskId: maskId,
      name: name,
      direction1Label: 'Direction 1',
      direction2Label: 'Direction 2',
      categories: const <CategoryDefinition>[],
      revision: revision,
    ),
    units: const <LearningUnit>[],
  );
}
