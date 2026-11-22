/// Pure Dart derivation of where a learner's Learn Anywhere folder and the
/// bundled examples go.
///
/// The desktop shell offers a first-time learner `<Documents>/LearnAnywhere`
/// as their Start folder, and **Help ▸ Copy examples…** writes the bundled
/// example deck and mask to `<base>/Examples/English`. Both shells must agree
/// on these names, and a Windows path must be parsed with Windows rules and a
/// POSIX path with POSIX rules, so the derivation lives here.
///
/// Every function takes an optional [p.Context], defaulting to the host's.
/// Pass [p.windows] or [p.posix] explicitly to get deterministic results.
library;

import 'package:path/path.dart' as p;

/// Name of the folder inside the user's Documents folder that a first-time
/// learner is offered as their Start folder.
///
/// Fixed and never translated, like the statistics folder, so instructions,
/// screenshots and a folder shared between an English and a German learner
/// all name the same place.
const String learnAnywhereFolderName = 'LearnAnywhere';

/// Name of the folder that receives the copied examples, inside the base
/// folder.
const String examplesFolderName = 'Examples';

/// Name of the subfolder holding the English examples, inside
/// [examplesFolderName]. Leaves room for examples in other languages.
const String englishExamplesFolderName = 'English';

/// File name of the bundled example deck.
const String exampleDeckFileName = 'FamilyRelations.vok';

/// File name of the bundled example mask.
const String exampleMaskFileName = 'English.inf';

/// Every bundled example file, deck first.
const List<String> exampleFileNames = <String>[
  exampleDeckFileName,
  exampleMaskFileName,
];

/// Separator-safe derivation of the Learn Anywhere folder and the examples'
/// destination.
final class ExamplePaths {
  const ExamplePaths._();

  /// Returns the Learn Anywhere folder inside [documentsFolder].
  static String learnAnywhereFolder(
    String documentsFolder, {
    p.Context? context,
  }) {
    return (context ?? p.context).join(
      documentsFolder,
      learnAnywhereFolderName,
    );
  }

  /// Returns the base folder the examples are offered in: the [startFolder]
  /// when one is set, else the Learn Anywhere folder in [documentsFolder].
  static String examplesBase({
    required String? startFolder,
    required String documentsFolder,
    p.Context? context,
  }) {
    if (startFolder != null && startFolder.isNotEmpty) {
      return startFolder;
    }
    return learnAnywhereFolder(documentsFolder, context: context);
  }

  /// Returns the folder the English examples are copied into, under [base].
  static String destination(String base, {p.Context? context}) {
    return (context ?? p.context).join(
      base,
      examplesFolderName,
      englishExamplesFolderName,
    );
  }

  /// Returns the path of the example file [fileName] inside [destination].
  static String file(
    String destination,
    String fileName, {
    p.Context? context,
  }) {
    return (context ?? p.context).join(destination, fileName);
  }

  /// Returns the path of the example deck inside [destination].
  static String deck(String destination, {p.Context? context}) {
    return file(destination, exampleDeckFileName, context: context);
  }
}
