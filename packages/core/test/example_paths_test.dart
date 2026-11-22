import 'package:learn_anywhere_core/core.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// Every case is asserted against BOTH an explicit Windows context and an
/// explicit POSIX context, so the expectations hold on any host.
void main() {
  group('ExamplePaths.learnAnywhereFolder', () {
    test('appends the fixed folder name to Documents', () {
      expect(
        ExamplePaths.learnAnywhereFolder(
          r'C:\Users\leonie\Documents',
          context: p.windows,
        ),
        r'C:\Users\leonie\Documents\LearnAnywhere',
      );
      expect(
        ExamplePaths.learnAnywhereFolder(
          '/home/leonie/Documents',
          context: p.posix,
        ),
        '/home/leonie/Documents/LearnAnywhere',
      );
    });

    test('follows a redirected Documents folder', () {
      expect(
        ExamplePaths.learnAnywhereFolder(
          r'C:\Users\leonie\OneDrive\Dokumente',
          context: p.windows,
        ),
        r'C:\Users\leonie\OneDrive\Dokumente\LearnAnywhere',
      );
    });
  });

  group('ExamplePaths.examplesBase', () {
    test('prefers the Start folder when one is set', () {
      expect(
        ExamplePaths.examplesBase(
          startFolder: r'D:\Decks',
          documentsFolder: r'C:\Users\leonie\Documents',
          context: p.windows,
        ),
        r'D:\Decks',
      );
      expect(
        ExamplePaths.examplesBase(
          startFolder: '/data/decks',
          documentsFolder: '/home/leonie/Documents',
          context: p.posix,
        ),
        '/data/decks',
      );
    });

    test('falls back to the Learn Anywhere folder without a Start folder', () {
      for (final String? none in <String?>[null, '']) {
        expect(
          ExamplePaths.examplesBase(
            startFolder: none,
            documentsFolder: r'C:\Users\leonie\Documents',
            context: p.windows,
          ),
          r'C:\Users\leonie\Documents\LearnAnywhere',
        );
        expect(
          ExamplePaths.examplesBase(
            startFolder: none,
            documentsFolder: '/home/leonie/Documents',
            context: p.posix,
          ),
          '/home/leonie/Documents/LearnAnywhere',
        );
      }
    });
  });

  group('ExamplePaths.destination and files', () {
    test('puts the English examples under Examples/English', () {
      expect(
        ExamplePaths.destination(
          r'C:\Users\leonie\Documents\LearnAnywhere',
          context: p.windows,
        ),
        r'C:\Users\leonie\Documents\LearnAnywhere\Examples\English',
      );
      expect(
        ExamplePaths.destination(
          '/home/leonie/Documents/LearnAnywhere',
          context: p.posix,
        ),
        '/home/leonie/Documents/LearnAnywhere/Examples/English',
      );
    });

    test('names the deck and the mask inside the destination', () {
      expect(
        ExamplePaths.deck(r'D:\Decks\Examples\English', context: p.windows),
        r'D:\Decks\Examples\English\FamilyRelations.vok',
      );
      expect(
        ExamplePaths.file(
          '/data/decks/Examples/English',
          exampleMaskFileName,
          context: p.posix,
        ),
        '/data/decks/Examples/English/English.inf',
      );
    });

    test('keeps a POSIX backslash as part of the folder name', () {
      expect(
        ExamplePaths.deck(r'/home/leonie/odd\name', context: p.posix),
        r'/home/leonie/odd\name/FamilyRelations.vok',
      );
    });

    test('lists the deck first', () {
      expect(exampleFileNames.first, exampleDeckFileName);
      expect(exampleFileNames, contains(exampleMaskFileName));
    });
  });
}
