import 'package:flutter/foundation.dart';

/// The categories the lexicon's search is narrowed to, together with the mask
/// they belong to.
///
/// A category id means something only within one mask, so the selection
/// applies only while the mask in view carries [maskId], whatever revision;
/// on any other mask the lexicon shows *Any category* and leaves the selection
/// as it is. Only ticking replaces it. Empty [categoryIds] means any category.
@immutable
final class LexiconCategorySelection {
  /// Creates a selection of [categoryIds] within the mask [maskId].
  const LexiconCategorySelection({
    required this.maskId,
    required this.categoryIds,
  });

  /// No categories ticked, for no mask.
  static const LexiconCategorySelection none = LexiconCategorySelection(
    maskId: '',
    categoryIds: <int>{},
  );

  /// The mask the ticked categories belong to.
  final String maskId;

  /// The ticked category ids; empty for any category.
  final Set<int> categoryIds;

  /// The ticked ids that apply to a mask carrying [maskId] with the
  /// categories [available]: none on another mask, and only those it still
  /// has on this one.
  Set<int> appliedTo(String maskId, Iterable<int> available) {
    if (maskId != this.maskId) {
      return const <int>{};
    }
    return categoryIds.intersection(available.toSet());
  }

  @override
  bool operator ==(Object other) =>
      other is LexiconCategorySelection &&
      other.maskId == maskId &&
      setEquals(other.categoryIds, categoryIds);

  @override
  int get hashCode =>
      Object.hash(maskId, Object.hashAllUnordered(categoryIds));

  @override
  String toString() => 'LexiconCategorySelection($maskId, $categoryIds)';
}
