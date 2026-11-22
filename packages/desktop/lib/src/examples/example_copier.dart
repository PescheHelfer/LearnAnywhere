import 'dart:io';

import 'package:flutter/services.dart';
import 'package:learn_anywhere_core/core.dart';

import '../file_operations/desktop_file_service.dart';

/// Reads the bytes of the bundled asset [key].
typedef ExampleAssetLoader = Future<Uint8List> Function(String key);

/// Copies the bundled example deck and mask out of the app into a folder the
/// learner can write to.
///
/// The examples ship as assets because a Microsoft Store install lives in a
/// locked folder: nothing beside the program can be opened for learning,
/// since a deck writes its statistics folder next to itself. The bytes go out
/// unchanged; the file names come from core's [exampleFileNames].
final class ExampleCopier {
  /// Creates a copier reading assets through [loadAsset], the root bundle by
  /// default.
  ExampleCopier({ExampleAssetLoader? loadAsset})
    : _loadAsset = loadAsset ?? _loadFromRootBundle;

  /// Asset folder holding the English examples. An asset key, so always
  /// written with forward slashes whatever the host.
  static const String assetFolder = 'assets/examples/English';

  final ExampleAssetLoader _loadAsset;

  static Future<Uint8List> _loadFromRootBundle(String key) async {
    final ByteData data = await rootBundle.load(key);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  /// Whether any example file already exists in [destination].
  bool anyExist(String destination) {
    return exampleFileNames.any(
      (String name) => File(ExamplePaths.file(destination, name)).existsSync(),
    );
  }

  /// Writes the example files into [destination], creating the folder, and
  /// returns the deck's path.
  ///
  /// Files of the same name are replaced, unless [keepExisting] is set: then
  /// only the missing ones are written, so "open the examples already there"
  /// still finds a deck even if only the mask was left behind.
  ///
  /// Throws a [FileOperationException] carrying
  /// [LearnAnywhereMessage.errorCopyExamplesFailed] when the folder cannot be
  /// created or a file cannot be written.
  Future<String> copyTo(String destination, {bool keepExisting = false}) async {
    try {
      await Directory(destination).create(recursive: true);
      for (final String name in exampleFileNames) {
        final File target = File(ExamplePaths.file(destination, name));
        if (keepExisting && target.existsSync()) {
          continue;
        }
        final Uint8List bytes = await _loadAsset('$assetFolder/$name');
        await target.writeAsBytes(bytes, flush: true);
      }
    } on FileSystemException catch (error) {
      throw FileOperationException(
        LearnAnywhereMessage.errorCopyExamplesFailed,
        detail: _reason(error),
      );
    }
    return ExamplePaths.deck(destination);
  }

  /// Creates [folder] and any missing parents.
  ///
  /// Throws a [FileOperationException] carrying
  /// [LearnAnywhereMessage.errorCreateFolderFailed] when that fails.
  Future<void> createFolder(String folder) async {
    try {
      await Directory(folder).create(recursive: true);
    } on FileSystemException catch (error) {
      throw FileOperationException(
        LearnAnywhereMessage.errorCreateFolderFailed,
        detail: _reason(error),
      );
    }
  }

  static String _reason(FileSystemException error) {
    final String? os = error.osError?.message;
    return os == null || os.isEmpty ? error.message : os;
  }
}
