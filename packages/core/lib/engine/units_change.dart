/// Where a deck's units went when its unit list changed.
///
/// A learning session names its questions by unit position. When the deck is
/// edited while the session is suspended, a position alone no longer says
/// which unit it meant: a unit inserted or deleted ahead of it shifts every
/// later one. [UnitsChange] compares the units themselves, before and after,
/// so a session can follow each of its questions to where it went, and tell
/// a unit that was edited from one that was removed.
library;

import 'dart:math';

import '../models/models.dart';

/// The largest middle section, in compared pairs, that [UnitsChange.between]
/// lines up unit by unit. Past it the middle is paired by position: an editor
/// change is one unit at a time, so a middle this large only follows a
/// wholesale change, where position is as good a guess as any.
const int _alignmentCellLimit = 250000;

/// Whether [a] and [b] hold the same content: the same category and the same
/// field values. A field missing from one and empty in the other counts as
/// the same value.
///
/// The difficulty flags are not content, so changing them is not an edit.
///
/// Stricter than `unitIdentityHash`, which keeps a unit's statistics across
/// a changed remark or a re-coloured answer: a card on screen shows those
/// too, so for it they are an edit all the same.
bool sameUnitContent(LearningUnit a, LearningUnit b) {
  if (identical(a, b)) {
    return true;
  }
  if (a.categoryId != b.categoryId) {
    return false;
  }
  for (final int fieldId in <int>{...a.fields.keys, ...b.fields.keys}) {
    if (a.valueForFieldId(fieldId) != b.valueForFieldId(fieldId)) {
      return false;
    }
  }
  return true;
}

/// What became of each unit of a deck when its units changed from one list
/// to another: where it now stands, whether its content was edited, or that
/// it was removed. Units with no predecessor were added.
final class UnitsChange {
  UnitsChange._(this._targets, this._edited, this.newCount);

  /// Lines [before] up with [after].
  ///
  /// The units both lists start and end with are kept where content matches.
  /// In the section between, units of equal content are lined up in order.
  /// What is left between two of them is paired up, each pair one unit,
  /// edited: by position where as many old units as new are left, otherwise
  /// the pairs that share the most field values, so a unit added next to an
  /// edited one is not taken for it. Old units left over were removed, new
  /// ones added.
  factory UnitsChange.between(
    List<LearningUnit> before,
    List<LearningUnit> after,
  ) {
    final int oldCount = before.length;
    final int newCount = after.length;
    final List<int?> targets = List<int?>.filled(oldCount, null);
    final List<bool> edited = List<bool>.filled(oldCount, false);
    var prefix = 0;
    while (prefix < oldCount &&
        prefix < newCount &&
        sameUnitContent(before[prefix], after[prefix])) {
      targets[prefix] = prefix;
      prefix += 1;
    }
    var suffix = 0;
    while (suffix < oldCount - prefix &&
        suffix < newCount - prefix &&
        sameUnitContent(
          before[oldCount - 1 - suffix],
          after[newCount - 1 - suffix],
        )) {
      targets[oldCount - 1 - suffix] = newCount - 1 - suffix;
      suffix += 1;
    }
    _alignMiddle(
      before,
      after,
      oldStart: prefix,
      oldEnd: oldCount - suffix,
      newStart: prefix,
      newEnd: newCount - suffix,
      targets: targets,
      edited: edited,
    );
    return UnitsChange._(
      List<int?>.unmodifiable(targets),
      List<bool>.unmodifiable(edited),
      newCount,
    );
  }

  // Zero-based new position of each old unit, null when it was removed.
  final List<int?> _targets;
  final List<bool> _edited;

  /// How many units the deck had before the change.
  int get oldCount => _targets.length;

  /// How many units the deck has after the change.
  final int newCount;

  /// Whether every unit is still where it was, unedited, and none was added.
  bool get changesNothing {
    if (newCount != oldCount) {
      return false;
    }
    for (var index = 0; index < oldCount; index += 1) {
      if (_targets[index] != index || _edited[index]) {
        return false;
      }
    }
    return true;
  }

  /// The one-based position the unit at the one-based [index] now has, or
  /// null when it was removed (or [index] was not a unit of the deck).
  int? indexAfter(int index) {
    if (index < 1 || index > oldCount) {
      return null;
    }
    final int? target = _targets[index - 1];
    return target == null ? null : target + 1;
  }

  /// Whether the unit at the one-based [index] is still in the deck with its
  /// content edited.
  bool editedAt(int index) {
    return index >= 1 && index <= oldCount && _edited[index - 1];
  }

  /// [item]'s question at the position its unit now has, or null when the
  /// unit was removed.
  SessionItem? itemAfter(SessionItem item) {
    final int? index = indexAfter(item.unitIndex);
    return index == null
        ? null
        : SessionItem(unitIndex: index, direction: item.direction);
  }

  /// A session's [order] carried onto the changed deck: each question at its
  /// unit's new position, the questions of removed units left out, and units
  /// added since not in it. [position], how many of the order's questions
  /// were already served, is counted again over what is left.
  ({List<SessionItem> order, int position}) orderAfter(
    List<SessionItem> order,
    int position,
  ) {
    final List<SessionItem> followed = <SessionItem>[];
    var served = 0;
    for (var index = 0; index < order.length; index += 1) {
      final SessionItem? item = itemAfter(order[index]);
      if (item != null) {
        followed.add(item);
      }
      if (index < position) {
        served = followed.length;
      }
    }
    return (
      order: List<SessionItem>.unmodifiable(followed),
      position: served,
    );
  }

  /// [parameters] with their unit range carried onto the changed deck by
  /// [rangeAfter]. A range left open stays open.
  SessionParameters parametersAfter(SessionParameters parameters) {
    final int? start = parameters.startIndex;
    final int? end = parameters.endIndex;
    if (start == null && end == null) {
      return parameters;
    }
    final ({int start, int end}) range = rangeAfter(
      start: start ?? 1,
      end: end ?? oldCount,
    );
    return parameters.copyWith(startIndex: range.start, endIndex: range.end);
  }

  /// The one-based unit range [start]..[end] carried onto the changed deck.
  ///
  /// Each end follows its unit, or the nearest one inside the range that is
  /// left. A range that began at the deck's first unit still does, and one
  /// that reached its last unit still does, so units added at either end
  /// fall inside it, as a whole-deck range would expect. With nothing of the
  /// range left, start comes after end.
  ({int start, int end}) rangeAfter({required int start, required int end}) {
    int newStart = newCount + 1;
    if (start <= 1) {
      newStart = 1;
    } else {
      for (var index = start; index <= oldCount; index += 1) {
        final int? target = indexAfter(index);
        if (target != null) {
          newStart = target;
          break;
        }
      }
    }
    int newEnd = 0;
    if (end >= oldCount) {
      newEnd = newCount;
    } else {
      for (var index = end; index >= 1; index -= 1) {
        final int? target = indexAfter(index);
        if (target != null) {
          newEnd = target;
          break;
        }
      }
    }
    return (start: newStart, end: newEnd);
  }
}

/// Lines up `before[oldStart, oldEnd)` with `after[newStart, newEnd)`: units
/// of equal content by a longest common subsequence where the section is
/// small enough, and whatever lies between two such anchors by position.
void _alignMiddle(
  List<LearningUnit> before,
  List<LearningUnit> after, {
  required int oldStart,
  required int oldEnd,
  required int newStart,
  required int newEnd,
  required List<int?> targets,
  required List<bool> edited,
}) {
  final int rows = oldEnd - oldStart;
  final int columns = newEnd - newStart;
  if (rows == 0 || columns == 0) {
    return;
  }
  if (rows * columns > _alignmentCellLimit) {
    _pairByPosition(oldStart, oldEnd, newStart, newEnd, targets, edited);
    return;
  }
  // lengths[i][j]: the longest common run of before[oldStart + i..] and
  // after[newStart + j..], flattened row by row.
  final int width = columns + 1;
  final List<int> lengths = List<int>.filled((rows + 1) * width, 0);
  for (var i = rows - 1; i >= 0; i -= 1) {
    for (var j = columns - 1; j >= 0; j -= 1) {
      lengths[i * width + j] =
          sameUnitContent(before[oldStart + i], after[newStart + j])
          ? lengths[(i + 1) * width + j + 1] + 1
          : max(lengths[(i + 1) * width + j], lengths[i * width + j + 1]);
    }
  }
  var i = 0;
  var j = 0;
  var gapOld = 0;
  var gapNew = 0;
  while (i < rows && j < columns) {
    if (sameUnitContent(before[oldStart + i], after[newStart + j]) &&
        lengths[i * width + j] == lengths[(i + 1) * width + j + 1] + 1) {
      _pairGap(
        before,
        after,
        oldStart + gapOld,
        oldStart + i,
        newStart + gapNew,
        newStart + j,
        targets,
        edited,
      );
      targets[oldStart + i] = newStart + j;
      i += 1;
      j += 1;
      gapOld = i;
      gapNew = j;
    } else if (lengths[(i + 1) * width + j] >= lengths[i * width + j + 1]) {
      i += 1;
    } else {
      j += 1;
    }
  }
  _pairGap(
    before,
    after,
    oldStart + gapOld,
    oldEnd,
    newStart + gapNew,
    newEnd,
    targets,
    edited,
  );
}

/// Pairs `before[oldStart, oldEnd)` with `after[newStart, newEnd)`, a gap
/// between two units of equal content, each pair an edited unit.
///
/// As many old units as new: an edit in place, paired by position. Otherwise
/// as many pairs as the smaller side has, in order, chosen to share the most
/// field values; the rest were removed or added.
void _pairGap(
  List<LearningUnit> before,
  List<LearningUnit> after,
  int oldStart,
  int oldEnd,
  int newStart,
  int newEnd,
  List<int?> targets,
  List<bool> edited,
) {
  final int rows = oldEnd - oldStart;
  final int columns = newEnd - newStart;
  if (rows == 0 || columns == 0) {
    return;
  }
  if (rows == columns) {
    _pairByPosition(oldStart, oldEnd, newStart, newEnd, targets, edited);
    return;
  }
  // best[i][j]: the best score pairing before[oldStart + i..] with
  // after[newStart + j..]. Every pair is worth more than any number of shared
  // values, so the most pairs always win and shared values break the tie.
  var pairWorth = 1;
  for (var index = oldStart; index < oldEnd; index += 1) {
    pairWorth = max(pairWorth, before[index].fields.length + 1);
  }
  int score(int i, int j) =>
      pairWorth +
      _sharedValues(before[oldStart + i], after[newStart + j]);
  final int width = columns + 1;
  final List<int> best = List<int>.filled((rows + 1) * width, 0);
  for (var i = rows - 1; i >= 0; i -= 1) {
    for (var j = columns - 1; j >= 0; j -= 1) {
      best[i * width + j] = max(
        score(i, j) + best[(i + 1) * width + j + 1],
        max(best[(i + 1) * width + j], best[i * width + j + 1]),
      );
    }
  }
  var i = 0;
  var j = 0;
  while (i < rows && j < columns) {
    if (best[i * width + j] == score(i, j) + best[(i + 1) * width + j + 1]) {
      targets[oldStart + i] = newStart + j;
      edited[oldStart + i] = true;
      i += 1;
      j += 1;
    } else if (best[i * width + j] == best[(i + 1) * width + j]) {
      i += 1;
    } else {
      j += 1;
    }
  }
}

/// How many non-blank field values [a] and [b] have in common.
int _sharedValues(LearningUnit a, LearningUnit b) {
  if (a.categoryId != b.categoryId) {
    return 0;
  }
  var shared = 0;
  for (final MapEntry<int, FieldValue> entry in a.fields.entries) {
    if (!entry.value.isBlank && b.valueForFieldId(entry.key) == entry.value) {
      shared += 1;
    }
  }
  return shared;
}

/// Pairs `before[oldStart, oldEnd)` with `after[newStart, newEnd)` by
/// position, each pair an edited unit; old units left over were removed.
void _pairByPosition(
  int oldStart,
  int oldEnd,
  int newStart,
  int newEnd,
  List<int?> targets,
  List<bool> edited,
) {
  final int pairs = min(oldEnd - oldStart, newEnd - newStart);
  for (var offset = 0; offset < pairs; offset += 1) {
    targets[oldStart + offset] = newStart + offset;
    edited[oldStart + offset] = true;
  }
}
