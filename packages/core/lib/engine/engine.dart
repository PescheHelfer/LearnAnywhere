/// Pure Dart learning, evaluation, statistics, and search engines.
library;

import 'dart:math';

import 'package:diacritic/diacritic.dart';

import '../models/models.dart';

/// Field-level answer evaluation result.
final class FieldEvaluation {
  /// Creates a field-level evaluation result.
  ///
  /// [pairedFieldId] defaults to [fieldId]: a field is judged against its own
  /// stored value unless an equal group paired it with another.
  const FieldEvaluation({
    required this.fieldName,
    required this.expected,
    required this.entered,
    required this.correct,
    this.fieldId,
    int? pairedFieldId,
    this.verbatim = false,
  }) : pairedFieldId = pairedFieldId ?? fieldId;

  /// Field name evaluated.
  final String fieldName;

  /// Expected normalized value: the paired solution field's stored value.
  final String expected;

  /// Entered normalized value.
  final String entered;

  /// Whether this field or pooled group member matched.
  final bool correct;

  /// Id of the answer field this entry was typed into.
  final int? fieldId;

  /// Id of the **paired solution field**, whose stored value [expected] was
  /// taken from. Differs from [fieldId] only inside an equal group.
  final int? pairedFieldId;

  /// Whether the trimmed entry equals the paired stored value's trimmed text
  /// character for character, case and accents included.
  final bool verbatim;
}

/// Answer evaluation result for one unit.
final class AnswerEvaluation {
  /// Creates an answer evaluation result.
  const AnswerEvaluation({required this.correct, required this.fields});

  /// Whether the whole unit attempt is correct.
  final bool correct;

  /// Field-level results for UI feedback.
  final List<FieldEvaluation> fields;

  /// Whether the answer is the stored solution character for character, in
  /// the stored order: every field [FieldEvaluation.verbatim] and paired with
  /// itself. Only leading and trailing spaces are ignored.
  bool get verbatim => fields.every(
    (FieldEvaluation field) =>
        field.verbatim && field.pairedFieldId == field.fieldId,
  );

  /// The id of the solution field whose stored value the entry typed into
  /// answer field [fieldId] was judged against; [fieldId] itself when it was
  /// not evaluated.
  int pairedFieldIdFor(int fieldId) {
    for (final FieldEvaluation field in fields) {
      if (field.fieldId == fieldId) {
        return field.pairedFieldId ?? fieldId;
      }
    }
    return fieldId;
  }
}

/// Rating choices after a revealed answer.
enum AttemptRating {
  /// Count the attempt as correct.
  correct,

  /// Count the attempt as wrong.
  wrong,

  /// Do not change statistics.
  noCount,
}

/// Wrong-answer ceiling options.
final class WrongAnswerCeiling {
  /// Creates wrong-answer ceiling options.
  const WrongAnswerCeiling({this.enabled = false, this.value = 10});

  /// Whether the ceiling is enabled.
  final bool enabled;

  /// Maximum wrong answers to record per item and direction.
  final int value;
}

/// Statistics direction view.
enum StatisticsDirectionView {
  /// Combine both directions for each unit.
  combined,

  /// Use only direction 1.
  direction1,

  /// Use only direction 2.
  direction2;

  /// The query directions this view covers: its own one, or both when
  /// combined.
  Set<QueryDirection> get directions => switch (this) {
    StatisticsDirectionView.direction1 => const <QueryDirection>{
      QueryDirection.direction1,
    },
    StatisticsDirectionView.direction2 => const <QueryDirection>{
      QueryDirection.direction2,
    },
    StatisticsDirectionView.combined => const <QueryDirection>{
      QueryDirection.direction1,
      QueryDirection.direction2,
    },
  };
}

/// Hit-rate bucket for statistics aggregation.
enum HitRateBucket {
  /// 100% hit rate.
  perfect,

  /// 75-99% hit rate.
  good,

  /// 50-74% hit rate.
  fair,

  /// 25-49% hit rate.
  unsure,

  /// 1-24% hit rate.
  veryUnsure,

  /// 0% hit rate.
  neverKnown,

  /// No attempts yet.
  notYetQueried,
}

/// Count and percentages for one statistics bucket.
final class BucketSummary {
  /// Creates a bucket summary.
  const BucketSummary({
    required this.bucket,
    required this.count,
    required this.percentageOfAll,
    required this.percentageOfQueried,
  });

  /// Bucket represented by this summary.
  final HitRateBucket bucket;

  /// Number of units in the bucket.
  final int count;

  /// Relative share of all units in scope.
  final double percentageOfAll;

  /// Relative share of queried units in scope.
  final double percentageOfQueried;
}

/// Aggregated statistics for a unit scope.
final class StatisticsSummary {
  /// Creates a statistics summary.
  const StatisticsSummary({
    required this.totalUnits,
    required this.queriedUnits,
    required this.buckets,
    required this.totalAttempts,
    required this.totalCorrect,
  });

  /// Number of units in scope.
  final int totalUnits;

  /// Number of units with at least one attempt.
  final int queriedUnits;

  /// Bucket summaries in legacy display order.
  final List<BucketSummary> buckets;

  /// Sum of attempts across in-scope units for the active direction view.
  final int totalAttempts;

  /// Sum of correct attempts across in-scope units for the active direction
  /// view.
  final int totalCorrect;

  /// Correct-attempt hit rate, or `null` when there are no attempts.
  double? get attemptsHitRate =>
      totalAttempts == 0 ? null : totalCorrect / totalAttempts;
}

/// Largest number of hits either search entry point returns by default.
///
/// A search walks every unit of every deck it is handed, and its caller renders
/// a row per hit. An unbounded result set is therefore what turns a broad query
/// — an empty one above all — over a large folder tree into an apparent freeze.
const int maxSearchResults = 2000;

/// A capped set of search hits, plus whether the cap cut the set short.
final class SearchOutcome {
  /// Creates a search outcome.
  const SearchOutcome({required this.results, required this.isTruncated});

  /// The hits, in deck order, never more than the search's `maxResults`.
  final List<SearchResult> results;

  /// Whether at least one further hit existed beyond the cap.
  ///
  /// False for a set that exactly fills the cap: nothing was left out.
  final bool isTruncated;
}

/// A memory or file-oriented search result.
final class SearchResult {
  /// Creates a search result.
  const SearchResult({
    required this.unitIndex,
    required this.categoryId,
    required this.matchedFieldNames,
    this.sourceFile,
  });

  /// One-based unit index in the searched deck.
  final int unitIndex;

  /// Category id of the matching unit.
  final int categoryId;

  /// Named fields that matched the query.
  final List<String> matchedFieldNames;

  /// Optional source file for file-oriented search.
  final String? sourceFile;
}

/// Normalizes text for answer comparison and search.
String normalizeText(String value, TextMatchOptions options) {
  var normalized = value.trim();
  if (!options.caseSensitive) {
    normalized = normalized.toLowerCase();
  }
  if (!options.accentSensitive) {
    normalized = removeDiacritics(normalized);
  }
  return normalized;
}

/// Returns prompt fields and values for a unit and direction.
Map<FieldDefinition, FieldValue> promptFields(
  LearningDeck deck,
  LearningUnit unit,
  QueryDirection direction,
) {
  return _fieldsForRole(deck, unit, direction, FieldRole.question);
}

/// Returns answer fields and values for a unit and direction.
Map<FieldDefinition, FieldValue> answerFields(
  LearningDeck deck,
  LearningUnit unit,
  QueryDirection direction,
) {
  return _fieldsForRole(deck, unit, direction, FieldRole.answer);
}

/// Returns remark fields and values for a unit and direction.
Map<FieldDefinition, FieldValue> remarkFields(
  LearningDeck deck,
  LearningUnit unit,
  QueryDirection direction,
) {
  return _fieldsForRole(deck, unit, direction, FieldRole.remark);
}

/// Whether [field] renders as a row for [direction] in the current session
/// state.
///
/// A remark row appears only after Check. An answer row appears before Check
/// only in typed-input mode, where it renders as an empty input box. A
/// hidden field never renders.
bool isFieldRowVisible(
  FieldDefinition field,
  QueryDirection direction, {
  required bool afterCheck,
  required bool withInput,
}) {
  if (field.isHidden) return false;
  return switch (field.roleFor(direction)) {
    FieldRole.question => true,
    FieldRole.remark => afterCheck,
    FieldRole.answer => afterCheck || withInput,
  };
}

/// Whether [field]'s value — not just an empty row — is on screen.
///
/// Distinct from [isFieldRowVisible]: in typed-input mode an answer row
/// renders before Check as an empty input box, so its row is visible while
/// its value is not. Speech must check this, not [isFieldRowVisible], or it
/// would read out the solution the learner is still trying to produce.
///
/// [answerShown] is the one case where an answer's value is on screen before
/// Check: Level Learning at [kMaxSupportLevel] shows the whole solution to be
/// read and memorized, until "Hide & type". Nothing is being withheld there,
/// so nothing can be given away.
bool isFieldValueVisible(
  FieldDefinition field,
  QueryDirection direction, {
  required bool afterCheck,
  bool answerShown = false,
}) {
  if (field.isHidden) return false;
  return switch (field.roleFor(direction)) {
    FieldRole.question => true,
    FieldRole.remark => afterCheck,
    FieldRole.answer => afterCheck || answerShown,
  };
}

/// Evaluates an entered answer map against the deck solution.
AnswerEvaluation evaluateAnswer({
  required LearningDeck deck,
  required LearningUnit unit,
  required QueryDirection direction,
  required Map<int, FieldValue> enteredValues,
  AnswerEvaluationOptions options = const AnswerEvaluationOptions(),
}) {
  final CategoryDefinition category = deck.categoryForUnit(unit);
  final List<FieldDefinition> answerFields = category.fieldsForRole(
    direction,
    FieldRole.answer,
  );
  final List<FieldEvaluation> fieldResults = <FieldEvaluation>[];
  var allCorrect = true;

  final Map<int, List<FieldDefinition>> grouped =
      <int, List<FieldDefinition>>{};
  for (final FieldDefinition field in answerFields) {
    grouped.putIfAbsent(field.equalGroup, () => <FieldDefinition>[]).add(field);
  }

  for (final MapEntry<int, List<FieldDefinition>> entry in grouped.entries) {
    final int equalGroup = entry.key;
    final List<FieldDefinition> fields = entry.value;
    if (equalGroup == 0) {
      for (final FieldDefinition field in fields) {
        final FieldEvaluation result = _evaluatePositionalField(
          unit,
          field,
          enteredValues,
          options,
        );
        fieldResults.add(result);
        allCorrect = allCorrect && result.correct;
      }
    } else {
      final List<FieldEvaluation> results = _evaluateEqualGroup(
        unit,
        fields,
        enteredValues,
        options,
      );
      fieldResults.addAll(results);
      allCorrect =
          allCorrect &&
          results.every((FieldEvaluation result) => result.correct);
    }
  }

  return AnswerEvaluation(
    correct: allCorrect,
    fields: List<FieldEvaluation>.unmodifiable(fieldResults),
  );
}

// --- Answer similarity and the "Almost" outcome -----------------------------

/// The default similarity threshold for the "Almost" outcome (§9.1).
const double kDefaultAlmostThreshold = 0.8;

/// A display-only classification of a revealed answer.
///
/// This never changes what is recorded; it only drives the reveal-screen
/// messaging and which rating labels are shown (see [classifyOutcome]).
enum AnswerOutcome {
  /// An exact match after normalization.
  correct,

  /// Not exact, but similar enough to flag as a near-miss (scored as wrong
  /// unless the user overrides with "Close enough").
  almost,

  /// A plain wrong answer.
  wrong,
}

/// The Levenshtein edit distance between [a] and [b] (in UTF-16 code units).
///
/// Insertions, deletions, and substitutions each cost 1. Runs in `O(a·b)` time
/// with two rolling rows.
int levenshteinDistance(String a, String b) {
  if (identical(a, b) || a == b) {
    return 0;
  }
  if (a.isEmpty) {
    return b.length;
  }
  if (b.isEmpty) {
    return a.length;
  }
  List<int> previous = List<int>.generate(b.length + 1, (int j) => j);
  List<int> current = List<int>.filled(b.length + 1, 0);
  for (var i = 1; i <= a.length; i += 1) {
    current[0] = i;
    for (var j = 1; j <= b.length; j += 1) {
      final int cost = a[i - 1] == b[j - 1] ? 0 : 1;
      current[j] = min(
        min(current[j - 1] + 1, previous[j] + 1),
        previous[j - 1] + cost,
      );
    }
    final List<int> swap = previous;
    previous = current;
    current = swap;
  }
  return previous[b.length];
}

/// Normalized similarity of [a] and [b] in `0.0..1.0`.
///
/// Defined as `1 - editDistance / max(len(a), len(b))`. Two empty strings are
/// perfectly similar (`1.0`). Callers pass already-normalized text so the
/// similarity matches the case/accent rules used for scoring.
double normalizedSimilarity(String a, String b) {
  final int maxLen = max(a.length, b.length);
  if (maxLen == 0) {
    return 1;
  }
  return 1 - levenshteinDistance(a, b) / maxLen;
}

/// The whole-answer similarity of an [evaluation] in `0.0..1.0`.
///
/// The already-normalized per-field expected and entered values are joined (so
/// a single-field answer is compared directly) and run through
/// [normalizedSimilarity]. An equal-group row's expected value is its paired
/// solution field's, so swapped rows never lower the similarity.
double answerSimilarity(AnswerEvaluation evaluation) {
  final String expected = evaluation.fields
      .map((FieldEvaluation f) => f.expected)
      .join('\n');
  final String entered = evaluation.fields
      .map((FieldEvaluation f) => f.entered)
      .join('\n');
  return normalizedSimilarity(expected, entered);
}

/// Classifies [evaluation] as correct, almost, or wrong (display only).
///
/// An exact match is always [AnswerOutcome.correct]. When [similarityEnabled]
/// is on, a non-exact answer whose [answerSimilarity] reaches
/// [similarityThreshold] is [AnswerOutcome.almost]; otherwise it is
/// [AnswerOutcome.wrong]. This adds no stored statistic — it only selects the
/// reveal messaging and rating labels.
AnswerOutcome classifyOutcome(
  AnswerEvaluation evaluation, {
  bool similarityEnabled = false,
  double similarityThreshold = kDefaultAlmostThreshold,
}) {
  if (evaluation.correct) {
    return AnswerOutcome.correct;
  }
  if (!similarityEnabled) {
    return AnswerOutcome.wrong;
  }
  return answerSimilarity(evaluation) >= similarityThreshold
      ? AnswerOutcome.almost
      : AnswerOutcome.wrong;
}

// --- Diff alignment (for reveal-screen highlighting) ------------------------

/// The kind of a single [DiffOp] in an expected↔entered alignment.
enum DiffOpKind {
  /// The expected and entered characters match (after normalization).
  match,

  /// The student typed a different character in this position.
  substitute,

  /// A character present in the expected text but missing from the entry.
  delete,

  /// An extra character the student typed that the expected text lacks.
  insert,
}

/// One aligned operation between the expected and entered text.
///
/// [expectedIndex] indexes the expected string (or `-1` for [DiffOpKind.insert]);
/// [enteredIndex] indexes the entered string (or `-1` for [DiffOpKind.delete]).
final class DiffOp {
  /// Creates a diff operation.
  const DiffOp(this.kind, this.expectedIndex, this.enteredIndex);

  /// The kind of operation.
  final DiffOpKind kind;

  /// Index into the expected string, or `-1` for an insert.
  final int expectedIndex;

  /// Index into the entered string, or `-1` for a delete.
  final int enteredIndex;

  @override
  bool operator ==(Object other) =>
      other is DiffOp &&
      other.kind == kind &&
      other.expectedIndex == expectedIndex &&
      other.enteredIndex == enteredIndex;

  @override
  int get hashCode => Object.hash(kind, expectedIndex, enteredIndex);
}

/// Aligns [expected] to [entered] via Levenshtein backtrace, in text order.
///
/// [DiffOpKind.delete] marks a character present in [expected] but missing from
/// [entered]; [DiffOpKind.insert] marks an extra character in [entered].
/// Characters compare exactly, so a case or accent difference is a mismatch.
List<DiffOp> alignTexts(String expected, String entered) {
  final int m = expected.length;
  final int n = entered.length;
  final List<List<int>> dp = List<List<int>>.generate(
    m + 1,
    (int i) => List<int>.filled(n + 1, 0),
  );
  for (var i = 0; i <= m; i += 1) {
    dp[i][0] = i;
  }
  for (var j = 0; j <= n; j += 1) {
    dp[0][j] = j;
  }
  for (var i = 1; i <= m; i += 1) {
    for (var j = 1; j <= n; j += 1) {
      if (expected[i - 1] == entered[j - 1]) {
        dp[i][j] = dp[i - 1][j - 1];
      } else {
        dp[i][j] =
            1 + min(dp[i - 1][j - 1], min(dp[i - 1][j], dp[i][j - 1]));
      }
    }
  }

  final List<DiffOp> ops = <DiffOp>[];
  var i = m;
  var j = n;
  while (i > 0 || j > 0) {
    if (i > 0 && j > 0 && expected[i - 1] == entered[j - 1]) {
      ops.add(DiffOp(DiffOpKind.match, i - 1, j - 1));
      i -= 1;
      j -= 1;
    } else if (i > 0 && j > 0 && dp[i][j] == dp[i - 1][j - 1] + 1) {
      ops.add(DiffOp(DiffOpKind.substitute, i - 1, j - 1));
      i -= 1;
      j -= 1;
    } else if (i > 0 && dp[i][j] == dp[i - 1][j] + 1) {
      ops.add(DiffOp(DiffOpKind.delete, i - 1, -1));
      i -= 1;
    } else {
      ops.add(DiffOp(DiffOpKind.insert, -1, j - 1));
      j -= 1;
    }
  }
  return List<DiffOp>.unmodifiable(ops.reversed);
}

/// Applies a final attempt rating to direction statistics.
DirectionStats recordAttempt(
  DirectionStats stats,
  AttemptRating rating, {
  WrongAnswerCeiling wrongAnswerCeiling = const WrongAnswerCeiling(),
}) {
  return switch (rating) {
    AttemptRating.noCount => stats,
    AttemptRating.correct => stats.copyWith(
      attempts: stats.attempts + 1,
      correct: stats.correct + 1,
    ),
    AttemptRating.wrong =>
      wrongAnswerCeiling.enabled && stats.wrong >= wrongAnswerCeiling.value
          ? stats
          : stats.copyWith(attempts: stats.attempts + 1),
  };
}

/// Returns whether [stats] meets super-query mastery requirements.
///
/// The guard counts correct ratings, never attempts, so only a correct rating
/// can make a direction mastered: a wrong one neither adds a correct rating
/// nor raises the hit rate.
bool isMastered(DirectionStats stats, SessionParameters parameters) {
  final double? hitRate = stats.hitRate;
  if (hitRate == null || hitRate < parameters.masteryThreshold) {
    return false;
  }
  if (parameters.minimumCorrectGuardEnabled &&
      stats.correct < parameters.minCorrect) {
    return false;
  }
  return true;
}

/// Recomputes the active super-query pool from current statistics.
List<SessionItem> activeSuperQueryPool({
  required LearningDeck deck,
  required List<UnitStats> statistics,
  required SessionParameters parameters,
}) => _superQueryItems(deck, statistics, parameters, mastered: false);

/// The questions in scope that the super-query (Drill mode) pool leaves out
/// because they are mastered ([isMastered]): the rest of the scope beside
/// [activeSuperQueryPool], by the same rule. What a Territory board shows as
/// mastered.
List<SessionItem> masteredSuperQueryItems({
  required LearningDeck deck,
  required List<UnitStats> statistics,
  required SessionParameters parameters,
}) => _superQueryItems(deck, statistics, parameters, mastered: true);

/// The in-scope questions whose super-query mastery is [mastered].
List<SessionItem> _superQueryItems(
  LearningDeck deck,
  List<UnitStats> statistics,
  SessionParameters parameters, {
  required bool mastered,
}) {
  final Map<int, UnitStats> statsByIndex = _statsByIndex(statistics);
  return _questionsInScope(
    deck,
    parameters,
    (int index, QueryDirection direction) =>
        isMastered(
          (statsByIndex[index] ?? UnitStats(index: index)).statsFor(direction),
          parameters,
        ) ==
        mastered,
  );
}

/// The questions in [parameters]' range and direction selection that the
/// pools may hold ([_questionInPool]) and [keep] accepts, in unit order.
List<SessionItem> _questionsInScope(
  LearningDeck deck,
  SessionParameters parameters,
  bool Function(int index, QueryDirection direction) keep,
) {
  final List<SessionItem> items = <SessionItem>[];
  final Set<QueryDirection> directions = _directionsFor(
    parameters.directionSelection,
  );
  final int start = parameters.startIndex ?? 1;
  final int end = parameters.endIndex ?? deck.units.length;
  for (
    var index = start;
    index <= end && index <= deck.units.length;
    index += 1
  ) {
    for (final QueryDirection direction in directions) {
      if (_questionInPool(deck, parameters, index, direction) &&
          keep(index, direction)) {
        items.add(SessionItem(unitIndex: index, direction: direction));
      }
    }
  }
  return List<SessionItem>.unmodifiable(items);
}

/// Draws a random item from [pool], never repeating [lastItem] back-to-back.
///
/// When the drawn item is the one just shown it is re-drawn from the rest of
/// the pool — except when it is the only item left, which must still repeat.
/// A single extra draw (plus one linear scan for [lastItem]) keeps this cheap
/// enough to run on every unit change. Returns `null` for an empty pool.
SessionItem? pickAvoidingRepeat(
  List<SessionItem> pool,
  Random random, {
  SessionItem? lastItem,
}) {
  if (pool.isEmpty) {
    return null;
  }
  if (pool.length == 1 || lastItem == null) {
    return pool[random.nextInt(pool.length)];
  }
  final int lastIndex = pool.indexOf(lastItem);
  if (lastIndex < 0) {
    return pool[random.nextInt(pool.length)];
  }
  // Draw over the pool minus that one slot, then step past it.
  var index = random.nextInt(pool.length - 1);
  if (index >= lastIndex) {
    index += 1;
  }
  return pool[index];
}

/// Selects a random practice item, or `null` when the each-once set is exhausted.
///
/// In [SessionMode.onceThrough] each item is served at most once, so the result
/// is `null` once every in-scope item has been seen. Passing [lastItem] avoids
/// serving the same item twice in a row (see [pickAvoidingRepeat]).
SessionItem? pickPracticeItem({
  required LearningDeck deck,
  required SessionParameters parameters,
  required Random random,
  Set<SessionItem> seenItems = const <SessionItem>{},
  SessionItem? lastItem,
}) {
  final List<SessionItem> candidates = itemsInScope(deck, parameters);
  final List<SessionItem> available =
      parameters.mode == SessionMode.onceThrough
      ? candidates
            .where((SessionItem item) => !seenItems.contains(item))
            .toList(growable: false)
      : candidates;
  return pickAvoidingRepeat(available, random, lastItem: lastItem);
}

/// Returns every in-scope item for [parameters] in deck (file) order.
///
/// Items follow the unit order stored in the deck; each in-scope unit yields one
/// item per selected direction.
List<SessionItem> itemsInScope(
  LearningDeck deck,
  SessionParameters parameters,
) {
  return List<SessionItem>.unmodifiable(_allItemsInScope(deck, parameters));
}

/// Returns the in-scope items in presentation order for a session.
///
/// When [SessionParameters.shuffle] is `true` the items are returned in a
/// random permutation (driven by [random]); otherwise they follow deck order.
List<SessionItem> sessionItemOrder({
  required LearningDeck deck,
  required SessionParameters parameters,
  required Random random,
}) {
  final List<SessionItem> items = _allItemsInScope(deck, parameters);
  if (parameters.shuffle) {
    items.shuffle(random);
  }
  return List<SessionItem>.unmodifiable(items);
}

/// The order of a session that takes new [parameters] while it runs.
///
/// The part of [order] already asked (before [position], the item on screen
/// included) stays as it was, so the position still points past it. What is
/// left becomes the order [parameters] give ([sessionItemOrder]), without
/// anything already asked: a wider scope adds its items, a narrower one drops
/// them, and Shuffle and the direction take effect.
List<SessionItem> continuedOrder({
  required LearningDeck deck,
  required List<SessionItem> order,
  required int position,
  required SessionParameters parameters,
  required Random random,
}) {
  final List<SessionItem> asked = order.take(position).toList();
  final Set<SessionItem> askedSet = asked.toSet();
  return List<SessionItem>.unmodifiable(<SessionItem>[
    ...asked,
    for (final SessionItem item in sessionItemOrder(
      deck: deck,
      parameters: parameters,
      random: random,
    ))
      if (!askedSet.contains(item)) item,
  ]);
}

/// Aggregates hit-rate buckets for a unit scope and direction view.
StatisticsSummary aggregateStatistics({
  required int unitCount,
  required List<UnitStats> statistics,
  StatisticsDirectionView view = StatisticsDirectionView.combined,
  int? startIndex,
  int? endIndex,
}) {
  final int start = startIndex ?? 1;
  final int end = endIndex ?? unitCount;
  final Map<int, UnitStats> statsByIndex = _statsByIndex(statistics);
  final Map<HitRateBucket, int> counts = <HitRateBucket, int>{
    for (final HitRateBucket bucket in HitRateBucket.values) bucket: 0,
  };
  var total = 0;
  var queried = 0;
  var totalAttempts = 0;
  var totalCorrect = 0;

  for (var index = start; index <= end && index <= unitCount; index += 1) {
    if (index < 1) {
      continue;
    }
    total += 1;
    final UnitStats unitStats = statsByIndex[index] ?? UnitStats(index: index);
    final DirectionStats stats = statsForDirectionView(unitStats, view);
    final HitRateBucket bucket = bucketFor(stats);
    counts[bucket] = counts[bucket]! + 1;
    if (stats.attempts > 0) {
      queried += 1;
    }
    totalAttempts += stats.attempts;
    totalCorrect += stats.correct;
  }

  final List<BucketSummary> buckets = HitRateBucket.values
      .map(
        (HitRateBucket bucket) => BucketSummary(
          bucket: bucket,
          count: counts[bucket]!,
          percentageOfAll: total == 0 ? 0 : counts[bucket]! / total,
          percentageOfQueried:
              queried == 0 || bucket == HitRateBucket.notYetQueried
              ? 0
              : counts[bucket]! / queried,
        ),
      )
      .toList(growable: false);
  return StatisticsSummary(
    totalUnits: total,
    queriedUnits: queried,
    buckets: buckets,
    totalAttempts: totalAttempts,
    totalCorrect: totalCorrect,
  );
}

/// How many of a deck's units are difficult in a statistics View, split by the
/// flags that make them so.
///
/// Counts are units, never questions. The three flag counts never overlap, so
/// they always add up to [difficult].
final class DifficultBreakdown {
  /// Creates a breakdown.
  const DifficultBreakdown({
    required this.totalUnits,
    required this.manualOnly,
    required this.automaticOnly,
    required this.bothFlags,
  });

  /// The deck's units, difficult or not: what "% of all" is a share of.
  final int totalUnits;

  /// Units whose flags in view are manual ones only.
  final int manualOnly;

  /// Units whose flags in view are automatic ones only.
  final int automaticOnly;

  /// Units carrying a manual and an automatic flag in view, in the same
  /// direction or not.
  final int bothFlags;

  /// Units difficult in view, whichever flag makes them so.
  int get difficult => manualOnly + automaticOnly + bothFlags;

  /// [count] as a share (0..1) of [totalUnits]; 0 for an empty deck.
  double shareOfAll(int count) => totalUnits == 0 ? 0 : count / totalUnits;
}

/// How many units of [deck] are difficult under [view], and by which flags.
///
/// A unit is judged by its flags in the directions [view] covers, merged:
/// under Combined it is difficult when either direction is, counted once, and
/// it has both flags when it carries a manual and an automatic flag anywhere
/// across its directions. Flags live on the deck, not in a record, so neither
/// the current nor the all-time statistics change the result.
DifficultBreakdown difficultBreakdown(
  LearningDeck deck,
  StatisticsDirectionView view,
) {
  final Set<QueryDirection> directions = view.directions;
  var manualOnly = 0;
  var automaticOnly = 0;
  var bothFlags = 0;
  for (final LearningUnit unit in deck.units) {
    switch (unit.flagsIn(directions)) {
      case DifficultFlags(manual: true, automatic: true):
        bothFlags += 1;
      case DifficultFlags(manual: true):
        manualOnly += 1;
      case DifficultFlags(automatic: true):
        automaticOnly += 1;
      default:
        break;
    }
  }
  return DifficultBreakdown(
    totalUnits: deck.units.length,
    manualOnly: manualOnly,
    automaticOnly: automaticOnly,
    bothFlags: bothFlags,
  );
}

/// Whether anything has actually been recorded yet.
///
/// True when any unit carries a drill attempt, or when the Level-Learning
/// ladder has any entry at all (an entry exists only once a session has
/// materialized it, so its mere presence is real progress). Used to decide
/// whether switching session mode is worth prompting about — with nothing
/// recorded there is nothing to keep or discard.
bool hasRecordedStatistics({
  required List<UnitStats> statistics,
  required List<LevelUnitStats> levelStatistics,
}) {
  if (levelStatistics.isNotEmpty) {
    return true;
  }
  return statistics.any((UnitStats stats) => stats.hasAttempts);
}

/// Returns the statistics bucket for [stats].
HitRateBucket bucketFor(DirectionStats stats) {
  final double? hitRate = stats.hitRate;
  if (hitRate == null) {
    return HitRateBucket.notYetQueried;
  }
  if (hitRate == 1) {
    return HitRateBucket.perfect;
  }
  if (hitRate >= 0.75) {
    return HitRateBucket.good;
  }
  if (hitRate >= 0.5) {
    return HitRateBucket.fair;
  }
  if (hitRate >= 0.25) {
    return HitRateBucket.unsure;
  }
  if (hitRate > 0) {
    return HitRateBucket.veryUnsure;
  }
  return HitRateBucket.neverKnown;
}

// --- Level Learning: statistics matrix --------------------------------------

/// One `(unit, direction)` placement in the Level×Bucket matrix.
///
/// Carries the direction that placed the unit and that level's own track-record
/// [stats], so the drill-down list can show the level-specific attempts/accuracy
/// (not the unit's other-mode counters).
final class LevelMatrixEntry {
  /// Creates a matrix cell entry.
  const LevelMatrixEntry({
    required this.unitIndex,
    required this.direction,
    required this.stats,
  });

  /// One-based unit index.
  final int unitIndex;

  /// Direction whose Level-Learning stats placed the unit in this cell.
  final QueryDirection direction;

  /// The unit's `levels[currentLevel]` counters for [direction].
  final DirectionStats stats;
}

/// A Level×Bucket count matrix for the Level-Learning statistics tab.
///
/// Rows are the four support levels (`0..3`), columns the seven
/// [HitRateBucket]s. Counts are over `(unit, direction)` entries, so in the
/// combined view a unit at different levels per direction contributes twice.
final class LevelBucketMatrix {
  /// Creates a Level×Bucket matrix.
  const LevelBucketMatrix({
    required this.cells,
    required this.rowTotals,
    required this.columnTotals,
    required this.grandTotal,
  });

  /// Per-cell entries keyed by level then bucket (every level/bucket present).
  final Map<int, Map<HitRateBucket, List<LevelMatrixEntry>>> cells;

  /// Entry count per level (the row's own total).
  final Map<int, int> rowTotals;

  /// Entry count per bucket across all levels (the column's own total).
  final Map<HitRateBucket, int> columnTotals;

  /// Total entries in scope.
  final int grandTotal;

  /// Entries currently at [level] in [bucket] (empty when none).
  List<LevelMatrixEntry> entriesAt(int level, HitRateBucket bucket) {
    return cells[level]?[bucket] ?? const <LevelMatrixEntry>[];
  }

  /// Count of entries currently at [level] in [bucket].
  int countAt(int level, HitRateBucket bucket) {
    return entriesAt(level, bucket).length;
  }
}

/// Builds the Level×Bucket matrix for the Level-Learning statistics tab.
///
/// Each in-scope unit ([unitIndices]) that has a [levelStatistics] entry
/// contributes one entry per selected direction ([view]); the combined view
/// counts both directions independently (Batch 1 pool convention — see
/// [activeLevelLearningPool]), so a unit at different levels per direction lands
/// in two rows. An entry sits in the row of its `currentLevel` and the column of
/// `bucketFor(levels[currentLevel])`. Units without a Level-Learning entry are
/// excluded (they have not yet entered Level Learning). Row, column, and grand
/// totals count entries, not distinct units.
LevelBucketMatrix levelBucketMatrix({
  required List<LevelUnitStats> levelStatistics,
  required List<int> unitIndices,
  StatisticsDirectionView view = StatisticsDirectionView.combined,
}) {
  final Map<int, LevelUnitStats> byIndex = <int, LevelUnitStats>{
    for (final LevelUnitStats stats in levelStatistics) stats.index: stats,
  };
  final Map<int, Map<HitRateBucket, List<LevelMatrixEntry>>> cells =
      <int, Map<HitRateBucket, List<LevelMatrixEntry>>>{
        for (var level = kMaxSupportLevel; level >= kFreeRecallLevel; level -= 1)
          level: <HitRateBucket, List<LevelMatrixEntry>>{
            for (final HitRateBucket bucket in HitRateBucket.values)
              bucket: <LevelMatrixEntry>[],
          },
      };
  final Map<int, int> rowTotals = <int, int>{
    for (var level = kMaxSupportLevel; level >= kFreeRecallLevel; level -= 1)
      level: 0,
  };
  final Map<HitRateBucket, int> columnTotals = <HitRateBucket, int>{
    for (final HitRateBucket bucket in HitRateBucket.values) bucket: 0,
  };
  var grandTotal = 0;

  final Set<QueryDirection> directions = view.directions;

  for (final int index in unitIndices) {
    final LevelUnitStats? levelStats = byIndex[index];
    if (levelStats == null) {
      continue;
    }
    for (final QueryDirection direction in directions) {
      final LevelDirectionStats dirStats = levelStats.statsFor(direction);
      final int level = dirStats.currentLevel;
      final DirectionStats levelCounters =
          dirStats.levels[level] ?? const DirectionStats();
      final HitRateBucket bucket = bucketFor(levelCounters);
      cells[level]![bucket]!.add(
        LevelMatrixEntry(
          unitIndex: index,
          direction: direction,
          stats: levelCounters,
        ),
      );
      rowTotals[level] = rowTotals[level]! + 1;
      columnTotals[bucket] = columnTotals[bucket]! + 1;
      grandTotal += 1;
    }
  }

  return LevelBucketMatrix(
    cells: <int, Map<HitRateBucket, List<LevelMatrixEntry>>>{
      for (final MapEntry<int, Map<HitRateBucket, List<LevelMatrixEntry>>> row
          in cells.entries)
        row.key: <HitRateBucket, List<LevelMatrixEntry>>{
          for (final MapEntry<HitRateBucket, List<LevelMatrixEntry>> cell
              in row.value.entries)
            cell.key: List<LevelMatrixEntry>.unmodifiable(cell.value),
        },
    },
    rowTotals: Map<int, int>.unmodifiable(rowTotals),
    columnTotals: Map<HitRateBucket, int>.unmodifiable(columnTotals),
    grandTotal: grandTotal,
  );
}

/// Deck-wide Level-Learning attempt totals.
///
/// Summed across **every** level of the ladder and **both** directions, so a
/// unit's climb from level 3 to level 0 keeps counting after it has left a
/// level behind. Deliberately larger than [StatisticsSummary.totalAttempts] for
/// the same deck: only attempts answered at level 0 (free recall) are written
/// through to the mode-agnostic statistics.
final class LadderAttemptTotals {
  /// Creates ladder attempt totals.
  const LadderAttemptTotals({required this.attempts, required this.correct});

  /// Sum of attempts across all levels and both directions.
  final int attempts;

  /// Sum of correct attempts across all levels and both directions.
  final int correct;
}

/// Sums the Level-Learning ladder's own counters for the whole deck.
///
/// Every entry in [levelStatistics] contributes all four per-level counters of
/// each direction [view] selects; the combined view sums both. Units without a
/// ladder entry contribute nothing — they have not entered Level Learning — so
/// no unit count or scope is needed.
///
/// This is what the live **Attempts** readout shows in Level Learning, where
/// the mode-agnostic statistics would sit almost still while the student climbs.
/// Pass the session's own view ([directionViewFor]) so a single-direction
/// session does not count the direction it never asks.
///
/// Entries whose index falls outside [unitCount] are ignored, like every
/// sibling aggregator ([aggregateStatistics], [levelBucketMatrix]) bounds
/// itself to the deck. This is the only consumer that walks the entry list
/// instead of the deck, so it is the one place a stray out-of-range entry
/// (an orphan a producer failed to drop) could otherwise reach the pill.
LadderAttemptTotals aggregateLadderAttempts({
  required List<LevelUnitStats> levelStatistics,
  required int unitCount,
  StatisticsDirectionView view = StatisticsDirectionView.combined,
}) {
  var attempts = 0;
  var correct = 0;
  for (final LevelUnitStats unit in levelStatistics) {
    if (unit.index < 1 || unit.index > unitCount) {
      continue;
    }
    for (final LevelDirectionStats direction in <LevelDirectionStats>[
      if (view != StatisticsDirectionView.direction2) unit.dir1,
      if (view != StatisticsDirectionView.direction1) unit.dir2,
    ]) {
      for (final DirectionStats stats in direction.levels.values) {
        attempts += stats.attempts;
        correct += stats.correct;
      }
    }
  }
  return LadderAttemptTotals(attempts: attempts, correct: correct);
}

// --- Level Learning: masking ------------------------------------------------

final RegExp _maskWhitespace = RegExp(r'\s');
final RegExp _maskCandidate = RegExp(r'[\p{L}\p{N}]', unicode: true);

/// Builds a per-character scaffold template for one answer field at [level].
///
/// Scaffolding is applied **per word**: whitespace runs are always
/// [MaskCellKind.shown] verbatim and reset the reveal pattern, so it restarts at
/// the start of each word. Within a word only letters and digits are mask
/// candidates (enumerated 0,1,2…); all other characters (punctuation) are always
/// [MaskCellKind.shown] and do not advance the candidate counter.
///
/// Per candidate, by [level] (higher = more support):
/// - **3** every candidate [MaskCellKind.revealed];
/// - **2** even candidate index [MaskCellKind.blank], odd revealed;
/// - **1** first and last candidate revealed, middle blank; a two-candidate word
///   reveals the first and blanks the last, a one-candidate word is blank;
/// - **0** every candidate blank.
///
/// Below level 3 every word therefore keeps at least one blank, so no field is
/// ever served with nothing for the student to type. One consequence is
/// accepted: a three-candidate word reveals two characters at level 1 and one at
/// level 2, so level 1 is marginally easier at that single length. The two levels
/// also reveal equally many characters at 1, 2, 4 and 5 candidates; only from 6 on
/// does level 2 reveal strictly more.
///
/// This is a pure rendering concern; grading still runs the student's full typed
/// string through [evaluateAnswer].
List<MaskCell> maskFieldValue(String expectedPlainText, int level) {
  if (!isValidLevel(level)) {
    throw ArgumentError.value(level, 'level', 'Level must be 0..3');
  }
  final List<String> chars = expectedPlainText.runes
      .map(String.fromCharCode)
      .toList(growable: false);
  final List<MaskCell> cells = <MaskCell>[];
  var i = 0;
  while (i < chars.length) {
    if (_maskWhitespace.hasMatch(chars[i])) {
      cells.add(MaskCell(chars[i], MaskCellKind.shown));
      i += 1;
      continue;
    }
    // Collect one word run (up to the next whitespace) and index its candidates.
    final int wordStart = i;
    final Map<int, int> candidateIndexAt = <int, int>{};
    var candidateCount = 0;
    while (i < chars.length && !_maskWhitespace.hasMatch(chars[i])) {
      if (_maskCandidate.hasMatch(chars[i])) {
        candidateIndexAt[i] = candidateCount;
        candidateCount += 1;
      }
      i += 1;
    }
    for (var j = wordStart; j < i; j += 1) {
      final int? candidateIndex = candidateIndexAt[j];
      if (candidateIndex == null) {
        cells.add(MaskCell(chars[j], MaskCellKind.shown));
        continue;
      }
      cells.add(
        MaskCell(chars[j], _maskCellKind(level, candidateIndex, candidateCount)),
      );
    }
  }
  return List<MaskCell>.unmodifiable(cells);
}

MaskCellKind _maskCellKind(int level, int candidateIndex, int candidateCount) {
  switch (level) {
    case 3:
      return MaskCellKind.revealed;
    case 2:
      // Even candidates are the student's, so the first letter of every word —
      // and the only letter of a one-letter word — has to be recalled.
      return candidateIndex.isEven ? MaskCellKind.blank : MaskCellKind.revealed;
    case 1:
      if (candidateCount == 1) {
        return MaskCellKind.blank;
      }
      if (candidateCount == 2) {
        // No "between" to blank: keep the first as the anchor and ask for the
        // last, rather than revealing the whole word.
        return candidateIndex == 0 ? MaskCellKind.revealed : MaskCellKind.blank;
      }
      final bool isEdge =
          candidateIndex == 0 || candidateIndex == candidateCount - 1;
      return isEdge ? MaskCellKind.revealed : MaskCellKind.blank;
    default: // 0
      return MaskCellKind.blank;
  }
}

// --- Level Learning: leveling engine ----------------------------------------

/// Maps a prior hit-rate [bucket] to a Level-Learning start level (`0..3`).
///
/// Higher level = more support. This table is a first guess (roadmap §11 flag);
/// it lives in one function so it is easy to tune later.
int levelForBucket(HitRateBucket bucket) {
  return switch (bucket) {
    HitRateBucket.perfect || HitRateBucket.good => 0,
    HitRateBucket.fair => 1,
    HitRateBucket.unsure => 2,
    HitRateBucket.veryUnsure ||
    HitRateBucket.neverKnown ||
    HitRateBucket.notYetQueried => kMaxSupportLevel,
  };
}

/// Seeds fresh Level-Learning stats for a unit+direction new to Level Learning.
///
/// The start level is [levelForBucket] of [priorStats]'s bucket (its existing,
/// mode-agnostic per-direction counters), then capped by [entryLevelCap]. Since a
/// higher number means more support, `min` applies the cap correctly (cap 3 = no
/// restriction). All four level counters start 0/0. Seeding runs once; afterward
/// the promotion cascade owns the level.
LevelDirectionStats seedLevelLearningStats(
  DirectionStats priorStats, {
  int entryLevelCap = kMaxSupportLevel,
}) {
  final int mapped = levelForBucket(bucketFor(priorStats));
  return LevelDirectionStats.fresh(min(mapped, entryLevelCap));
}

/// Records a Level-Learning attempt at the current level, then auto-promotes.
///
/// The attempt is applied to `levels[currentLevel]` with [recordAttempt]
/// semantics ([AttemptRating.noCount] records nothing). Then, if the current
/// level now meets mastery ([isMastered] against [parameters]) and it is not
/// already the free-recall level, the unit promotes one level down; that lower
/// level's counters are already fresh 0/0. There is no auto-demotion — a wrong
/// answer only adds to the current level's attempts.
LevelDirectionStats recordLevelLearningAttempt(
  LevelDirectionStats stats,
  AttemptRating rating, {
  required SessionParameters parameters,
}) {
  final DirectionStats updatedLevel = recordAttempt(
    stats.currentLevelStats,
    rating,
  );
  var next = stats.withLevelStats(stats.currentLevel, updatedLevel);
  if (next.currentLevel > kFreeRecallLevel &&
      isMastered(updatedLevel, parameters)) {
    next = next.withCurrentLevel(next.currentLevel - 1);
  }
  return next;
}

/// Whether [stats] has reached free-recall (level 0) mastery and leaves the pool.
///
/// True only when the unit is at [kFreeRecallLevel] and its level-0 track record
/// meets mastery under [parameters]. With the minimum-correct guard off
/// (default) a single correct level-0 answer (1/1) already qualifies.
bool isLevelLearningMastered(
  LevelDirectionStats stats, {
  required SessionParameters parameters,
}) {
  return stats.currentLevel == kFreeRecallLevel &&
      isMastered(
        stats.levels[kFreeRecallLevel] ?? const DirectionStats(),
        parameters,
      );
}

/// Moves [stats] to [newLevel] and resets THAT level's counters to 0/0.
///
/// This is the manual override (§10.4): the unit starts building a fresh track
/// record at [newLevel] like any newly-arrived unit, with no penalty. The other
/// levels' counters — and all other-mode statistics — are untouched.
LevelDirectionStats setLevelLearningLevel(
  LevelDirectionStats stats,
  int newLevel,
) {
  if (!isValidLevel(newLevel)) {
    throw ArgumentError.value(newLevel, 'newLevel', 'Level must be 0..3');
  }
  return LevelDirectionStats(
    currentLevel: newLevel,
    levels: <int, DirectionStats>{
      ...stats.levels,
      newLevel: const DirectionStats(),
    },
  );
}

/// Recomputes the active Level-Learning pool from current statistics.
///
/// Every `(unit, direction)` in range and in the direction selection is included
/// unless it has reached level-0 mastery ([isLevelLearningMastered]). A unit with
/// no [levelStatistics] entry yet is seeded on the fly from its prior [statistics]
/// bucket (see [seedLevelLearningStats]) so a fresh deck yields the full pool. For
/// `direction = both` a unit leaves the pool only when both directions are
/// mastered, because each direction is evaluated independently here.
List<SessionItem> activeLevelLearningPool({
  required LearningDeck deck,
  required List<UnitStats> statistics,
  required List<LevelUnitStats> levelStatistics,
  required SessionParameters parameters,
  int entryLevelCap = kMaxSupportLevel,
}) => _levelLearningItems(
  deck,
  statistics,
  levelStatistics,
  parameters,
  entryLevelCap,
  mastered: false,
);

/// The questions in scope that the Level-Learning pool leaves out because
/// they reached level-0 mastery ([isLevelLearningMastered]): the rest of the
/// scope beside [activeLevelLearningPool], by the same rule and seeding.
/// What a Territory board shows as mastered.
List<SessionItem> masteredLevelLearningItems({
  required LearningDeck deck,
  required List<UnitStats> statistics,
  required List<LevelUnitStats> levelStatistics,
  required SessionParameters parameters,
  int entryLevelCap = kMaxSupportLevel,
}) => _levelLearningItems(
  deck,
  statistics,
  levelStatistics,
  parameters,
  entryLevelCap,
  mastered: true,
);

/// The in-scope questions whose Level-Learning mastery is [mastered].
List<SessionItem> _levelLearningItems(
  LearningDeck deck,
  List<UnitStats> statistics,
  List<LevelUnitStats> levelStatistics,
  SessionParameters parameters,
  int entryLevelCap, {
  required bool mastered,
}) {
  final Map<int, UnitStats> statsByIndex = _statsByIndex(statistics);
  final Map<int, LevelUnitStats> levelByIndex = <int, LevelUnitStats>{
    for (final LevelUnitStats stats in levelStatistics) stats.index: stats,
  };
  return _questionsInScope(deck, parameters, (
    int index,
    QueryDirection direction,
  ) {
    final LevelUnitStats? levelStats = levelByIndex[index];
    final LevelDirectionStats dirStats = levelStats != null
        ? levelStats.statsFor(direction)
        : seedLevelLearningStats(
            (statsByIndex[index] ?? UnitStats(index: index)).statsFor(
              direction,
            ),
            entryLevelCap: entryLevelCap,
          );
    return isLevelLearningMastered(dirStats, parameters: parameters) ==
        mastered;
  });
}

/// Returns zeroed statistics for every unit in [deck].
List<UnitStats> clearStatistics(LearningDeck deck) {
  return List<UnitStats>.generate(
    deck.units.length,
    (int index) => UnitStats(index: index + 1),
    growable: false,
  );
}

/// Returns [statistics] re-indexed to exactly [unitCount] units.
///
/// Existing per-unit counters are kept by their 1-based index; missing indices
/// (e.g. after the deck grew) are filled with zeroed [UnitStats], and any
/// entries beyond [unitCount] are dropped. Used whenever a deck's unit count
/// changes without a positional insert/delete (open, merge, load-stats).
List<UnitStats> resizeUnitStats(List<UnitStats> statistics, int unitCount) {
  final Map<int, UnitStats> byIndex = <int, UnitStats>{
    for (final UnitStats stats in statistics) stats.index: stats,
  };
  return List<UnitStats>.generate(
    unitCount,
    (int index) => byIndex[index + 1] ?? UnitStats(index: index + 1),
    growable: false,
  );
}

/// Remaps per-unit [statistics] after a unit is inserted at 1-based [position].
///
/// Counters for units at or after [position] shift up by one index; the newly
/// inserted position gets zeroed stats. This keeps learning history attached to
/// the units it belongs to when a unit is inserted mid-deck (see the editor's
/// insert-before action). [newUnitCount] is the deck's unit count *after* the
/// insertion.
List<UnitStats> statsAfterInsert(
  List<UnitStats> statistics,
  int position,
  int newUnitCount,
) {
  final Map<int, UnitStats> byIndex = <int, UnitStats>{
    for (final UnitStats stats in statistics) stats.index: stats,
  };
  return List<UnitStats>.generate(newUnitCount, (int slot) {
    final int index = slot + 1;
    if (index < position) {
      return byIndex[index] ?? UnitStats(index: index);
    }
    if (index == position) {
      return UnitStats(index: index);
    }
    final UnitStats? old = byIndex[index - 1];
    return old == null
        ? UnitStats(index: index)
        : UnitStats(
            index: index,
            direction1: old.direction1,
            direction2: old.direction2,
          );
  }, growable: false);
}

/// Remaps per-unit [statistics] after the unit at 1-based [position] is removed.
///
/// The removed unit's counters are dropped and every later unit shifts down by
/// one index, so surviving units keep their history. [newUnitCount] is the
/// deck's unit count *after* the deletion.
List<UnitStats> statsAfterDelete(
  List<UnitStats> statistics,
  int position,
  int newUnitCount,
) {
  final Map<int, UnitStats> byIndex = <int, UnitStats>{
    for (final UnitStats stats in statistics) stats.index: stats,
  };
  return List<UnitStats>.generate(newUnitCount, (int slot) {
    final int index = slot + 1;
    final UnitStats? source = index < position
        ? byIndex[index]
        : byIndex[index + 1];
    return source == null
        ? UnitStats(index: index)
        : UnitStats(
            index: index,
            direction1: source.direction1,
            direction2: source.direction2,
          );
  }, growable: false);
}

/// Returns [levelStatistics] with entries outside a deck of [unitCount] units
/// dropped.
///
/// Unlike [resizeUnitStats], missing indices are not filled in: a
/// Level-Learning entry exists only once a unit has actually entered the
/// ladder (see [levelStatsAfterInsert]), so the list stays sparse by design.
/// Used whenever a deck's unit count changes without a positional
/// insert/delete (open, merge, load-stats).
List<LevelUnitStats> resizeLevelStats(
  List<LevelUnitStats> levelStatistics,
  int unitCount,
) {
  return List<LevelUnitStats>.unmodifiable(<LevelUnitStats>[
    for (final LevelUnitStats stats in levelStatistics)
      if (stats.index >= 1 && stats.index <= unitCount) stats,
  ]);
}

/// Remaps Level-Learning [levelStatistics] after a unit is inserted at
/// 1-based [position], mirroring how [statsAfterInsert] shifts drill
/// statistics.
///
/// Entries at or after [position] shift up by one index. Unlike
/// [statsAfterInsert], the newly inserted position gets **no** entry: a fresh
/// unit has no drill stats to seed a ladder entry from, and minting a zeroed
/// one here would freeze the entry-level cap as it stood at insert time
/// instead of the cap in force when the unit is first served. It is seeded
/// lazily on first serve instead, exactly like a freshly appended unit.
List<LevelUnitStats> levelStatsAfterInsert(
  List<LevelUnitStats> levelStatistics,
  int position,
) {
  return List<LevelUnitStats>.unmodifiable(<LevelUnitStats>[
    for (final LevelUnitStats stats in levelStatistics)
      if (stats.index < position)
        stats
      else
        LevelUnitStats(
          index: stats.index + 1,
          dir1: stats.dir1,
          dir2: stats.dir2,
        ),
  ]);
}

/// Remaps Level-Learning [levelStatistics] after the unit at 1-based
/// [position] is removed, mirroring how [statsAfterDelete] shifts drill
/// statistics.
///
/// The removed unit's ladder entry is dropped and reports nothing: the
/// delete already asks for confirmation, and losing that unit's ladder
/// history is the point of the action, not a loss to flag. Every later entry
/// shifts down by one index.
List<LevelUnitStats> levelStatsAfterDelete(
  List<LevelUnitStats> levelStatistics,
  int position,
) {
  return List<LevelUnitStats>.unmodifiable(<LevelUnitStats>[
    for (final LevelUnitStats stats in levelStatistics)
      if (stats.index < position)
        stats
      else if (stats.index > position)
        LevelUnitStats(
          index: stats.index - 1,
          dir1: stats.dir1,
          dir2: stats.dir2,
        ),
  ]);
}

/// Searches the in-memory deck.
///
/// A [query] that normalizes to nothing — empty, or only whitespace — matches
/// every unit, so [categoryIds] on their own list those categories. Such a hit
/// names no matched fields: there was no text to match one with. A query with
/// text matches the plain text of the named (non-hidden) fields of the unit's
/// own category, under [options].
///
/// [categoryIds] keeps only units in one of those categories; null keeps
/// every category, while an empty set keeps none.
///
/// [difficultOnly] keeps only units difficult in either direction: a search
/// has no direction in view. The flags live in the deck, so this needs no
/// statistics.
///
/// Stops after [maxResults] hits and reports that in [SearchOutcome.isTruncated].
SearchOutcome searchDeck({
  required LearningDeck deck,
  required String query,
  TextMatchOptions options = const TextMatchOptions(),
  Set<int>? categoryIds,
  bool difficultOnly = false,
  String? sourceFile,
  int maxResults = maxSearchResults,
}) {
  final String normalizedQuery = normalizeText(query, options);
  final bool matchesEveryUnit = normalizedQuery.isEmpty;
  final List<SearchResult> results = <SearchResult>[];
  var isTruncated = false;
  for (var unitOffset = 0; unitOffset < deck.units.length; unitOffset += 1) {
    final LearningUnit unit = deck.units[unitOffset];
    if (categoryIds != null && !categoryIds.contains(unit.categoryId)) {
      continue;
    }
    if (difficultOnly && !unit.isDifficultInEither) {
      continue;
    }
    var matchedFields = const <String>[];
    if (!matchesEveryUnit) {
      final CategoryDefinition category = deck.categoryForUnit(unit);
      final List<String> matches = <String>[];
      for (final FieldDefinition field in category.fields) {
        if (field.isHidden) {
          continue;
        }
        final String text = normalizeText(
          unit.valueForFieldId(field.id).plainText,
          options,
        );
        if (text.contains(normalizedQuery)) {
          matches.add(field.name);
        }
      }
      if (matches.isEmpty) {
        continue;
      }
      matchedFields = List<String>.unmodifiable(matches);
    }
    // The cap is tested only once a hit is in hand, so a set that exactly
    // fills it is reported as complete rather than as truncated.
    if (results.length >= maxResults) {
      isTruncated = true;
      break;
    }
    results.add(
      SearchResult(
        unitIndex: unitOffset + 1,
        categoryId: unit.categoryId,
        matchedFieldNames: matchedFields,
        sourceFile: sourceFile,
      ),
    );
  }
  return SearchOutcome(
    results: List<SearchResult>.unmodifiable(results),
    isTruncated: isTruncated,
  );
}

/// Searches already-loaded file decks with source labels.
///
/// [maskIds] narrows the search to the decks whose embedded mask carries one
/// of those mask IDs, whatever copy or revision; null searches every deck,
/// while an empty set searches none.
///
/// [categoryIds] keeps only units in one of those categories, as in
/// [searchDeck]. A category id means something only within one mask, and the
/// decks of a folder may be on many, so it takes [maskIds] holding exactly one
/// mask ID: its decks share the ids whatever their revision. Anything else
/// throws an [ArgumentError].
///
/// [maxResults] caps the whole set, not each file: the walk stops at the first
/// hit past the cap, wherever in the map it falls.
SearchOutcome searchDeckFiles({
  required Map<String, LearningDeck> decksBySource,
  required String query,
  TextMatchOptions options = const TextMatchOptions(),
  Set<String>? maskIds,
  Set<int>? categoryIds,
  bool difficultOnly = false,
  int maxResults = maxSearchResults,
}) {
  if (categoryIds != null && maskIds?.length != 1) {
    throw ArgumentError.value(
      maskIds,
      'maskIds',
      'A category filter needs exactly one mask ID',
    );
  }
  final List<SearchResult> results = <SearchResult>[];
  var isTruncated = false;
  for (final MapEntry<String, LearningDeck> entry in decksBySource.entries) {
    if (maskIds != null && !maskIds.contains(entry.value.mask.maskId)) {
      continue;
    }
    final SearchOutcome outcome = searchDeck(
      deck: entry.value,
      query: query,
      options: options,
      categoryIds: categoryIds,
      difficultOnly: difficultOnly,
      sourceFile: entry.key,
      maxResults: maxResults - results.length,
    );
    results.addAll(outcome.results);
    if (outcome.isTruncated) {
      isTruncated = true;
      break;
    }
  }
  return SearchOutcome(
    results: List<SearchResult>.unmodifiable(results),
    isTruncated: isTruncated,
  );
}

Map<FieldDefinition, FieldValue> _fieldsForRole(
  LearningDeck deck,
  LearningUnit unit,
  QueryDirection direction,
  FieldRole role,
) {
  final CategoryDefinition category = deck.categoryForUnit(unit);
  return <FieldDefinition, FieldValue>{
    for (final FieldDefinition field in category.fieldsForRole(direction, role))
      field: unit.valueForFieldId(field.id),
  };
}

FieldEvaluation _evaluatePositionalField(
  LearningUnit unit,
  FieldDefinition field,
  Map<int, FieldValue> enteredValues,
  AnswerEvaluationOptions options,
) {
  final String storedText = unit.valueForFieldId(field.id).plainText.trim();
  final String enteredText = (enteredValues[field.id] ?? FieldValue.empty)
      .plainText
      .trim();
  final String expected = normalizeText(storedText, options);
  final String entered = normalizeText(enteredText, options);
  final bool checked = options.completeInputRequired || entered.isNotEmpty;
  final bool correct = checked ? expected == entered : true;
  return FieldEvaluation(
    fieldName: field.name,
    expected: expected,
    entered: entered,
    correct: correct,
    fieldId: field.id,
    verbatim: enteredText == storedText,
  );
}

List<FieldEvaluation> _evaluateEqualGroup(
  LearningUnit unit,
  List<FieldDefinition> fields,
  Map<int, FieldValue> enteredValues,
  AnswerEvaluationOptions options,
) {
  final List<String> storedTexts = <String>[
    for (final FieldDefinition field in fields)
      unit.valueForFieldId(field.id).plainText.trim(),
  ];
  final List<String> enteredTexts = <String>[
    for (final FieldDefinition field in fields)
      (enteredValues[field.id] ?? FieldValue.empty).plainText.trim(),
  ];
  final List<String> expected = <String>[
    for (final String text in storedTexts) normalizeText(text, options),
  ];
  final List<String> entered = <String>[
    for (final String text in enteredTexts) normalizeText(text, options),
  ];

  final List<_GroupedAnswer> expectedAnswers = <_GroupedAnswer>[
    for (final String value in expected)
      if (value.isNotEmpty) _GroupedAnswer(value),
  ];
  final List<_GroupedAnswer> enteredAnswers = <_GroupedAnswer>[
    for (final String value in entered)
      if (value.isNotEmpty) _GroupedAnswer(value),
  ];
  final Map<String, int> expectedCounts = _valueCounts(expectedAnswers);
  final Map<String, int> enteredCounts = _valueCounts(enteredAnswers);
  final bool groupCorrect = options.completeInputRequired
      ? _sameCounts(expectedCounts, enteredCounts)
      : _containsCounts(expectedCounts, enteredCounts);

  final List<int> pairing = _pairEqualGroup(
    storedTexts: storedTexts,
    enteredTexts: enteredTexts,
    expected: expected,
    entered: entered,
  );
  return <FieldEvaluation>[
    for (var row = 0; row < fields.length; row += 1)
      FieldEvaluation(
        fieldName: fields[row].name,
        expected: expected[pairing[row]],
        entered: entered[row],
        correct: groupCorrect,
        fieldId: fields[row].id,
        pairedFieldId: fields[pairing[row]].id,
        verbatim: enteredTexts[row] == storedTexts[pairing[row]],
      ),
  ];
}

/// Assigns each row of an equal group one solution field, one to one.
///
/// All lists are indexed by the group's field order; [storedTexts] and
/// [enteredTexts] are trimmed, [expected] and [entered] also normalized.
/// Returns, per row, the index of its paired solution field. In order of
/// preference:
/// 1. a row keeps its own field when its entry matches it exactly;
/// 2. otherwise it takes a field whose stored text it matches exactly;
/// 3. then one it matches after normalization, its own field first;
/// 4. the remaining non-empty rows take the remaining fields by smallest
///    edit distance of the normalized texts, ties broken by stored order;
/// 5. empty rows take what is left, preferring their own field.
///
/// Groups are a handful of fields, so stage 4 is a plain greedy scan.
List<int> _pairEqualGroup({
  required List<String> storedTexts,
  required List<String> enteredTexts,
  required List<String> expected,
  required List<String> entered,
}) {
  final int count = storedTexts.length;
  final List<int?> pairing = List<int?>.filled(count, null);
  final List<bool> taken = List<bool>.filled(count, false);
  void pair(int row, int field) {
    pairing[row] = field;
    taken[field] = true;
  }

  for (var row = 0; row < count; row += 1) {
    if (enteredTexts[row] == storedTexts[row]) {
      pair(row, row);
    }
  }

  bool pending(int row) => pairing[row] == null && entered[row].isNotEmpty;
  // Its own field first, so a row matching duplicates never crosses needlessly.
  void pairEqualTexts(List<String> rowTexts, List<String> fieldTexts) {
    for (var row = 0; row < count; row += 1) {
      if (!pending(row)) continue;
      for (final int field in <int>[row, for (var f = 0; f < count; f++) f]) {
        if (!taken[field] && rowTexts[row] == fieldTexts[field]) {
          pair(row, field);
          break;
        }
      }
    }
  }

  pairEqualTexts(enteredTexts, storedTexts);
  pairEqualTexts(entered, expected);

  while (true) {
    int? bestRow;
    int? bestField;
    var bestDistance = 0;
    for (var field = 0; field < count; field += 1) {
      if (taken[field]) continue;
      for (var row = 0; row < count; row += 1) {
        if (!pending(row)) continue;
        final int distance = levenshteinDistance(entered[row], expected[field]);
        if (bestRow == null || distance < bestDistance) {
          bestRow = row;
          bestField = field;
          bestDistance = distance;
        }
      }
    }
    if (bestRow == null) break;
    pair(bestRow, bestField!);
  }

  for (var row = 0; row < count; row += 1) {
    if (pairing[row] == null && !taken[row]) {
      pair(row, row);
    }
  }
  for (var row = 0; row < count; row += 1) {
    if (pairing[row] != null) continue;
    pair(row, taken.indexOf(false));
  }
  return <int>[for (final int? field in pairing) field!];
}

Map<String, int> _valueCounts(List<_GroupedAnswer> answers) {
  final Map<String, int> counts = <String, int>{};
  for (final _GroupedAnswer answer in answers) {
    counts[answer.value] = (counts[answer.value] ?? 0) + 1;
  }
  return counts;
}

bool _sameCounts(Map<String, int> left, Map<String, int> right) {
  if (left.length != right.length) {
    return false;
  }
  for (final MapEntry<String, int> entry in left.entries) {
    if (right[entry.key] != entry.value) {
      return false;
    }
  }
  return true;
}

bool _containsCounts(Map<String, int> expected, Map<String, int> entered) {
  for (final MapEntry<String, int> entry in entered.entries) {
    if ((expected[entry.key] ?? 0) < entry.value) {
      return false;
    }
  }
  return true;
}

Set<QueryDirection> _directionsFor(DirectionSelection selection) {
  return switch (selection) {
    DirectionSelection.direction1 => <QueryDirection>{
      QueryDirection.direction1,
    },
    DirectionSelection.direction2 => <QueryDirection>{
      QueryDirection.direction2,
    },
    DirectionSelection.both => <QueryDirection>{
      QueryDirection.direction1,
      QueryDirection.direction2,
    },
  };
}

List<SessionItem> _allItemsInScope(
  LearningDeck deck,
  SessionParameters parameters,
) {
  final List<SessionItem> items = <SessionItem>[];
  final Set<QueryDirection> directions = _directionsFor(
    parameters.directionSelection,
  );
  final int start = parameters.startIndex ?? 1;
  final int end = parameters.endIndex ?? deck.units.length;
  for (
    var index = start;
    index <= end && index <= deck.units.length;
    index += 1
  ) {
    for (final QueryDirection direction in directions) {
      if (_questionInPool(deck, parameters, index, direction)) {
        items.add(SessionItem(unitIndex: index, direction: direction));
      }
    }
  }
  return items;
}

/// Whether the unit at the one-based [index], already within the unit range's
/// upper bound, is asked in [direction] by the pool every mode builds for
/// [parameters].
///
/// The one place **Difficult units only** narrows a pool, so the drill,
/// Level-Learning and ordered pools cannot disagree about it. It narrows per
/// question: a unit is asked in a direction only if it is difficult in that
/// direction, so a **Both** session does not drill the easy way round.
bool _questionInPool(
  LearningDeck deck,
  SessionParameters parameters,
  int index,
  QueryDirection direction,
) {
  return index >= 1 &&
      (!parameters.difficultOnly ||
          deck.units[index - 1].isDifficultIn(direction));
}

Map<int, UnitStats> _statsByIndex(List<UnitStats> statistics) {
  return <int, UnitStats>{
    for (final UnitStats unitStats in statistics) unitStats.index: unitStats,
  };
}

/// Returns the [DirectionStats] for [stats] under a statistics [view].
///
/// The [StatisticsDirectionView.combined] view sums both directions. This is
/// the single source of truth for the combined-direction rule; UI code must
/// use it rather than re-summing.
DirectionStats statsForDirectionView(
  UnitStats stats,
  StatisticsDirectionView view,
) {
  return switch (view) {
    StatisticsDirectionView.direction1 => stats.direction1,
    StatisticsDirectionView.direction2 => stats.direction2,
    StatisticsDirectionView.combined => DirectionStats(
      attempts: stats.direction1.attempts + stats.direction2.attempts,
      correct: stats.direction1.correct + stats.direction2.correct,
    ),
  };
}

/// Returns the counters recorded against unit [unitIndex] in [direction].
///
/// Defensive by design: a unit with no entry in [statistics] answers with
/// zeroed counters rather than throwing. The list is only normalised
/// ([resizeUnitStats]) when a deck is opened or an attempt recorded, so a
/// session can legitimately serve a unit that has never been written down.
///
/// Looked up by [UnitStats.index], not by list position, so an unsorted or
/// partial list still answers correctly.
DirectionStats unitDirectionStats({
  required List<UnitStats> statistics,
  required int unitIndex,
  required QueryDirection direction,
}) {
  for (final UnitStats stats in statistics) {
    if (stats.index == unitIndex) {
      return stats.statsFor(direction);
    }
  }
  return const DirectionStats();
}

/// Returns [stats] as a whole-number percentage, zero when nothing was asked.
///
/// The one place the readout rounding rule lives, so the two shells cannot
/// drift apart on what a percentage means: `correct / attempts`, scaled and
/// rounded half away from zero, with no attempts reading as a definite `0`
/// rather than a blank or a division error.
int accuracyPercent(DirectionStats stats) {
  if (stats.attempts == 0) {
    return 0;
  }
  return ((stats.correct / stats.attempts) * 100).round();
}

// --- Live readout scope -----------------------------------------------------
//
// The rule the live readouts follow: attempts, accuracy, what is mastered, what
// is left, and each Level-Learning level are **deck totals in the session's
// direction**. Restricting the unit range, or asking difficult units only,
// narrows what is asked, never what is counted, so figures standing side by
// side cannot contradict each other; selecting a single direction narrows both.
// The one addition is Remaining's second figure in a restricted session
// ([remainingReadout]), which counts what the session itself has left to ask.
// Item selection keeps the session's own parameters — pass [deckWideScope] only
// where a readout is computed.
//
// The rule lives here, rather than in one shell's session page, so that every
// shell showing these readouts derives the same figures from the same helpers
// instead of restating it.

/// The readout scope for a session run with [parameters]: the whole deck.
///
/// Drops the unit range and **Difficult units only**, which likewise narrow
/// what is asked, and keeps everything else — above all the direction
/// selection and the mastery rule, so the widened readout still answers the same
/// question, just about every unit. [parameters] itself is untouched.
SessionParameters deckWideScope(SessionParameters parameters) {
  // Not copyWith: its `??` fallbacks cannot clear an index back to null.
  return SessionParameters(
    directionSelection: parameters.directionSelection,
    withInput: parameters.withInput,
    mode: parameters.mode,
    shuffle: parameters.shuffle,
    masteryThreshold: parameters.masteryThreshold,
    minimumCorrectGuardEnabled: parameters.minimumCorrectGuardEnabled,
    minCorrect: parameters.minCorrect,
  );
}

/// The statistics view that shows exactly what a [selection] session asks.
///
/// Its point is that a readout and the statistics screen agree: a **Both**
/// session is the screen's **Combined** view, and a single-direction session is
/// that direction's view.
StatisticsDirectionView directionViewFor(DirectionSelection selection) {
  return switch (selection) {
    DirectionSelection.both => StatisticsDirectionView.combined,
    DirectionSelection.direction1 => StatisticsDirectionView.direction1,
    DirectionSelection.direction2 => StatisticsDirectionView.direction2,
  };
}

/// How many unit+direction items [parameters] covers over a deck of [unitCount].
///
/// A unit range reaching past either end of the deck is clamped, so an
/// out-of-range range counts zero rather than a negative. **Both** counts each
/// unit twice — one item per direction. Pass [deckWideScope] parameters for the
/// denominator of a live readout, the session's own for what it will serve.
/// Without the deck it cannot see flags, so it ignores
/// [SessionParameters.difficultOnly]; count [itemsInScope] for that.
int sessionItemCount({
  required int unitCount,
  required SessionParameters parameters,
}) {
  final int start = max(1, parameters.startIndex ?? 1);
  final int end = min(parameters.endIndex ?? unitCount, unitCount);
  final int units = max(0, end - start + 1);
  return switch (parameters.directionSelection) {
    DirectionSelection.both => units * 2,
    DirectionSelection.direction1 || DirectionSelection.direction2 => units,
  };
}

/// How many units a **Difficult units only** session could ask, as the setup
/// shows it before starting: [inRange] of the deck's [inDeck].
final class DifficultUnitCount {
  /// Creates a count.
  const DifficultUnitCount({required this.inRange, required this.inDeck});

  /// Difficult units within the unit range.
  final int inRange;

  /// Difficult units in the whole deck.
  final int inDeck;

  /// Whether the range leaves no difficult unit out.
  bool get coversDeck => inRange == inDeck;

  /// The count as the option's label shows it: "y" when the range
  /// [coversDeck], else "x/y".
  String get text => coversDeck ? '$inDeck' : '$inRange/$inDeck';
}

/// Counts the units of [deck] difficult in the direction [parameters] choose,
/// within their unit range and in the whole deck.
///
/// A unit counts when it is difficult in the chosen direction; under **Both**
/// when it is difficult in either, once — the count is of units, never
/// questions. A range reaching past either end of the deck simply counts the
/// units it covers, and [SessionParameters.difficultOnly] is ignored: the count
/// is what that option would narrow the pool to.
DifficultUnitCount countDifficultUnits(
  LearningDeck deck,
  SessionParameters parameters,
) {
  final Set<QueryDirection> directions = _directionsFor(
    parameters.directionSelection,
  );
  final int start = parameters.startIndex ?? 1;
  final int end = parameters.endIndex ?? deck.units.length;
  var inRange = 0;
  var inDeck = 0;
  for (var index = 1; index <= deck.units.length; index += 1) {
    final LearningUnit unit = deck.units[index - 1];
    if (!directions.any(unit.isDifficultIn)) {
      continue;
    }
    inDeck += 1;
    if (index >= start && index <= end) {
      inRange += 1;
    }
  }
  return DifficultUnitCount(inRange: inRange, inDeck: inDeck);
}

/// The drill's **Remaining** readout: questions not yet mastered in the whole
/// deck ([inDeck], the readout rule's figure) and in what this session asks
/// ([inSession]).
final class RemainingReadout {
  /// Creates a readout.
  const RemainingReadout({
    required this.inDeck,
    required this.inSession,
    required this.restricted,
  });

  /// Questions not yet mastered in the whole deck, in the session's direction.
  final int inDeck;

  /// Questions not yet mastered in what the session asks — its range and
  /// **Difficult units only** applied. The drill ends exactly when it is 0.
  final int inSession;

  /// Whether the session asks less than the whole deck, so [inSession] is
  /// worth showing. Fixed by the parameters, never by what is left.
  final bool restricted;

  /// The pill's value: "n (m)" when [restricted], else "n".
  String get text => restricted ? '$inDeck ($inSession)' : '$inDeck';
}

/// The **Remaining** readout of a session run with [parameters] over [deck].
///
/// Both figures count questions, so a **Both** session counts a unit once per
/// direction. The session figure is the drill's own pool
/// ([activeSuperQueryPool] with [parameters]); the deck figure the same pool
/// over [deckWideScope]. A session is restricted when **Difficult units only**
/// is on or its range leaves a unit of the deck out.
RemainingReadout remainingReadout({
  required LearningDeck deck,
  required List<UnitStats> statistics,
  required SessionParameters parameters,
}) {
  final int unitCount = deck.units.length;
  final bool restricted =
      parameters.difficultOnly ||
      (parameters.startIndex ?? 1) > 1 ||
      (parameters.endIndex ?? unitCount) < unitCount;
  final int inDeck = activeSuperQueryPool(
    deck: deck,
    statistics: statistics,
    parameters: deckWideScope(parameters),
  ).length;
  return RemainingReadout(
    inDeck: inDeck,
    inSession: restricted
        ? activeSuperQueryPool(
            deck: deck,
            statistics: statistics,
            parameters: parameters,
          ).length
        : inDeck,
    restricted: restricted,
  );
}

/// Whether a **Difficult units only** session run with [parameters] that has
/// run out did so because the learner unmarked what was left, not by mastering
/// it — so it ends saying so, not "all mastered".
///
/// That is the case when no unit in its range is difficult in the asked
/// direction any more, and also when [lastItem], the question asked last, no
/// longer is: mastering a unit keeps its flag, so a drill whose other units are
/// mastered still holds difficult units after the last one is unmarked.
bool noDifficultUnitsLeft(
  LearningDeck deck,
  SessionParameters parameters, {
  SessionItem? lastItem,
}) {
  if (!parameters.difficultOnly) {
    return false;
  }
  final List<SessionItem> asked = itemsInScope(deck, parameters);
  return asked.isEmpty || (lastItem != null && !asked.contains(lastItem));
}

final class _GroupedAnswer {
  const _GroupedAnswer(this.value);

  final String value;
}
