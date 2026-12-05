import 'package:path/path.dart' as p;

import '../compatibility/mask_compatibility.dart';
import '../models/models.dart';

/// One mask a folder search can be narrowed to: every deck in the folder
/// whose embedded mask carries [maskId], whatever copy or revision.
final class FolderMaskChoice {
  /// Creates a choice.
  const FolderMaskChoice({
    required this.maskId,
    required this.mask,
    required this.label,
    required this.categories,
  });

  /// The mask ID every deck of this choice shares.
  final String maskId;

  /// The newest revision of the mask among those decks ([newestMask]).
  final LearningMask mask;

  /// What the choice shows: the [mask]'s name, followed by a deck's folder
  /// in brackets when another choice has the same name.
  final String label;

  /// The categories of the mask across every revision among those decks, one
  /// per category id. Each is the category as the newest revision that has it
  /// defines it, and stands where that revision places it: the newest
  /// revision's categories first, then those found only in older ones.
  ///
  /// A category id keeps its meaning across the revisions of one mask, so
  /// these may narrow a search of all of its decks.
  final List<CategoryDefinition> categories;
}

/// The masks found in [decksBySource] (decks read from [searchFolder], keyed
/// by path), one choice per mask ID, sorted by name.
///
/// Decks whose masks share a mask ID are one choice, named after the newest
/// revision among them. When two choices would show the same name, each adds
/// the folder of one of its decks, relative to [searchFolder]: the first, by
/// path, that no same-named choice also uses, or simply its first when it
/// has none of its own. A deck right in [searchFolder] names [searchFolder]'s
/// own folder name. [context] defaults to the host's path style.
List<FolderMaskChoice> folderMaskChoices({
  required Map<String, LearningDeck> decksBySource,
  required String searchFolder,
  p.Context? context,
}) {
  final p.Context ctx = context ?? p.context;
  final List<String> paths = decksBySource.keys.toList()..sort();
  final Map<String, List<LearningMask>> masksById =
      <String, List<LearningMask>>{};
  // Each mask's deck folders, in path order, without repeats.
  final Map<String, List<String>> foldersById = <String, List<String>>{};
  for (final String path in paths) {
    final LearningMask mask = decksBySource[path]!.mask;
    masksById.putIfAbsent(mask.maskId, () => <LearningMask>[]).add(mask);
    final List<String> folders = foldersById.putIfAbsent(
      mask.maskId,
      () => <String>[],
    );
    final String folder = ctx.dirname(path);
    if (!folders.contains(folder)) {
      folders.add(folder);
    }
  }
  final Map<String, LearningMask> newestById = <String, LearningMask>{
    for (final MapEntry<String, List<LearningMask>> entry in masksById.entries)
      entry.key: newestMask(entry.value),
  };
  final Map<String, List<String>> idsByName = <String, List<String>>{};
  for (final MapEntry<String, LearningMask> entry in newestById.entries) {
    idsByName.putIfAbsent(entry.value.name, () => <String>[]).add(entry.key);
  }
  String labelFor(String maskId, LearningMask mask) {
    final List<String> sameName = idsByName[mask.name]!;
    if (sameName.length == 1) {
      return mask.name;
    }
    final Set<String> othersFolders = <String>{
      for (final String other in sameName)
        if (other != maskId) ...foldersById[other]!,
    };
    final List<String> folders = foldersById[maskId]!;
    final String folder = folders.firstWhere(
      (String folder) => !othersFolders.contains(folder),
      orElse: () => folders.first,
    );
    return '${mask.name} (${_relativeFolder(folder, searchFolder, ctx)})';
  }

  final List<FolderMaskChoice> choices = <FolderMaskChoice>[
    for (final MapEntry<String, LearningMask> entry in newestById.entries)
      FolderMaskChoice(
        maskId: entry.key,
        mask: entry.value,
        label: labelFor(entry.key, entry.value),
        categories: _mergedCategories(masksById[entry.key]!),
      ),
  ];
  choices.sort(_compareChoices);
  return List<FolderMaskChoice>.unmodifiable(choices);
}

/// The categories of [revisions], all of one mask ID, one per category id:
/// taken from the revisions newest first ([newestMask]), so each comes from
/// the newest revision that has it, and those of older revisions follow.
List<CategoryDefinition> _mergedCategories(List<LearningMask> revisions) {
  final List<LearningMask> remaining = List<LearningMask>.of(revisions);
  final Map<int, CategoryDefinition> byId = <int, CategoryDefinition>{};
  while (remaining.isNotEmpty) {
    final LearningMask newest = newestMask(remaining);
    remaining.remove(newest);
    for (final CategoryDefinition category in newest.categories) {
      byId.putIfAbsent(category.id, () => category);
    }
  }
  return List<CategoryDefinition>.unmodifiable(byId.values);
}

/// [folder] relative to [searchFolder]; for [searchFolder] itself, its own
/// name.
String _relativeFolder(String folder, String searchFolder, p.Context ctx) {
  final String relative = ctx.relative(folder, from: searchFolder);
  if (relative != '.') {
    return relative;
  }
  final String name = ctx.basename(searchFolder);
  return name.isEmpty ? searchFolder : name;
}

/// By name, ignoring case; then by label, so same-named masks follow their
/// folders; then by mask ID, so the order never depends on the folder walk.
int _compareChoices(FolderMaskChoice a, FolderMaskChoice b) {
  for (final int order in <int>[
    a.mask.name.toLowerCase().compareTo(b.mask.name.toLowerCase()),
    a.mask.name.compareTo(b.mask.name),
    a.label.toLowerCase().compareTo(b.label.toLowerCase()),
    a.label.compareTo(b.label),
  ]) {
    if (order != 0) {
      return order;
    }
  }
  return a.maskId.compareTo(b.maskId);
}
