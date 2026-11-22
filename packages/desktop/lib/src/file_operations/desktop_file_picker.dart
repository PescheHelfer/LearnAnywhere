import 'dart:io';

import 'package:file_selector/file_selector.dart' as fs;
import 'package:learn_anywhere_core/core.dart';
import 'package:path/path.dart' as p;

/// Bridges desktop file operations to the native OS open/save dialogs.
///
/// This class deliberately holds no user-facing strings: every label shown to
/// the user (the type-group caption in the filter dropdown) is passed in by the
/// caller so it can be sourced from the i18n catalog. The class only resolves
/// a path and never touches serialization, keeping all business logic in core.
///
/// Deliberately not `final`: the shell takes its picker as a constructor
/// argument so a test can substitute a recording subclass and observe which
/// starting directory each dialog was opened with.
class DesktopFilePicker {
  /// Creates a desktop file picker.
  const DesktopFilePicker({this.documentsFolder});

  /// The user's Documents folder as the operating system reports it, resolved
  /// once at start-up: Windows' known folder, which follows a OneDrive
  /// redirection, or the XDG documents directory on Linux. Null when it could
  /// not be resolved, and in a test that passes none; the profile/home folder
  /// stands in then.
  final String? documentsFolder;

  /// Shows a native "Open file" dialog filtered to [extension].
  ///
  /// [typeLabel] is the localized caption for the extension filter and
  /// [initialDirectory] is where the dialog opens. Returns the chosen absolute
  /// path, or null when the user cancels.
  Future<String?> openPath({
    required String extension,
    required String typeLabel,
    String? initialDirectory,
  }) async {
    final fs.XFile? file = await fs.openFile(
      acceptedTypeGroups: <fs.XTypeGroup>[
        fs.XTypeGroup(label: typeLabel, extensions: <String>[extension]),
      ],
      initialDirectory: initialDirectory,
    );
    return file?.path;
  }

  /// Shows a native "Save file" dialog filtered to [extension], pre-filling
  /// [suggestedName] as the file name.
  ///
  /// Returns the chosen absolute path, or null when the user cancels.
  Future<String?> savePath({
    required String extension,
    required String typeLabel,
    required String suggestedName,
    String? initialDirectory,
  }) async {
    final fs.FileSaveLocation? location = await fs.getSaveLocation(
      acceptedTypeGroups: <fs.XTypeGroup>[
        fs.XTypeGroup(label: typeLabel, extensions: <String>[extension]),
      ],
      initialDirectory: initialDirectory,
      suggestedName: suggestedName,
    );
    return location?.path;
  }

  /// Shows a native "Choose folder" dialog, returning the chosen absolute
  /// directory path or null when the user cancels.
  Future<String?> pickDirectory({String? initialDirectory}) async {
    return fs.getDirectoryPath(initialDirectory: initialDirectory);
  }

  /// Returns the folder the dialog should open in.
  ///
  /// Uses the folder of [currentPath] when a file is loaded, otherwise the
  /// Learn Anywhere folder in Documents when it exists, else Documents (or the
  /// home folder), else null so the dialog picks for itself.
  String? initialDirectory(String? currentPath) {
    if (currentPath != null) {
      final String directory = directoryOf(currentPath);
      if (directory.isNotEmpty) {
        return directory;
      }
    }
    return _documentsOrHome();
  }

  /// Whether [path] names a directory that exists right now.
  ///
  /// Lets a configured start folder that has since been deleted, renamed or
  /// left on a disconnected drive be ignored, so a stale setting can never keep
  /// a dialog from opening.
  bool directoryExists(String path) => Directory(path).existsSync();

  /// Returns the file name portion of [path] (without its directory).
  ///
  /// Uses the host's path rules, so on Linux a backslash inside a file name is
  /// kept as part of the name instead of being mistaken for a separator.
  String fileNameOf(String path) => p.basename(path);

  /// Returns the directory portion of [path], or an empty string when [path]
  /// has no directory component.
  String directoryOf(String path) {
    final String directory = p.dirname(path);
    // `p.dirname` reports '.' for a bare file name; callers here treat "no
    // directory" as the empty string and fall back to the documents folder.
    return directory == '.' && !path.startsWith('.') ? '' : directory;
  }

  /// The user's Documents folder, else their profile/home folder, else null.
  ///
  /// The base the Learn Anywhere folder and the examples are offered in.
  String? documentsOrHome() {
    final String? documents = documentsFolder;
    if (documents != null && documents.isNotEmpty) {
      return documents;
    }
    final Map<String, String> env = Platform.environment;
    final String? home = Platform.isWindows ? env['USERPROFILE'] : env['HOME'];
    return home == null || home.isEmpty ? null : home;
  }

  /// Where a dialog opens when nothing more specific applies: the Learn
  /// Anywhere folder inside Documents when it exists, else Documents (or
  /// home).
  String? _documentsOrHome() {
    final String? base = documentsOrHome();
    if (base == null) {
      return null;
    }
    final String learnAnywhere = ExamplePaths.learnAnywhereFolder(base);
    return directoryExists(learnAnywhere) ? learnAnywhere : base;
  }
}
