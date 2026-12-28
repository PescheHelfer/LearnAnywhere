import 'package:learn_anywhere_core/core.dart';

/// Desktop query options that affect learning sessions.
final class DesktopQueryOptions {
  /// Creates desktop query options.
  const DesktopQueryOptions({
    this.wrongInputCorrectable = true,
    this.completeInputRequired = true,
    this.caseSensitive = false,
    this.accentSensitive = false,
    this.almostEnabled = false,
    this.almostThreshold = kDefaultAlmostThreshold,
    this.showUnitTime = false,
    this.showSessionTime = false,
    this.showStatisticsTime = false,
    this.showTotalTime = false,
    this.timeLimitSeconds = 0,
    this.minimumCorrectGuardEnabled = false,
    this.minCorrect = 2,
    this.wrongAnswerCeilingEnabled = false,
    this.wrongAnswerCeiling = 10,
  });

  /// Whether a wrong answer can be rated as actually correct.
  final bool wrongInputCorrectable;

  /// Whether every non-empty solution field must be answered.
  final bool completeInputRequired;

  /// Whether case differences are significant.
  final bool caseSensitive;

  /// Whether accent differences are significant.
  final bool accentSensitive;

  /// Whether a near-miss answer is flagged as "Almost" (offering "Close
  /// enough") instead of a plain wrong.
  final bool almostEnabled;

  /// Similarity threshold (`0.0..1.0`) at or above which a non-exact answer is
  /// classified as "Almost".
  final double almostThreshold;

  /// Whether the learning screen shows the Unit time pill, which the time
  /// limit measures.
  final bool showUnitTime;

  /// Whether the learning screen shows the Session time pill.
  final bool showSessionTime;

  /// Whether the learning screen shows the Statistics time pill.
  final bool showStatisticsTime;

  /// Whether the learning screen shows the Total time pill.
  final bool showTotalTime;

  /// Warning time limit in seconds. Zero disables the warning.
  final int timeLimitSeconds;

  /// Whether mastery requires a minimum number of correct ratings.
  final bool minimumCorrectGuardEnabled;

  /// Correct ratings mastery requires when the guard is enabled.
  final int minCorrect;

  /// Whether wrong answers stop being counted after a ceiling.
  final bool wrongAnswerCeilingEnabled;

  /// Maximum wrong answers to count per unit and direction.
  final int wrongAnswerCeiling;

  /// Answer evaluation options derived from these desktop preferences.
  AnswerEvaluationOptions get evaluationOptions {
    return AnswerEvaluationOptions(
      caseSensitive: caseSensitive,
      accentSensitive: accentSensitive,
      completeInputRequired: completeInputRequired,
    );
  }

  /// Whether a unit on screen for [unitSeconds] has reached the time limit.
  ///
  /// The limit belongs to the Unit time pill: without it there is no limit,
  /// so neither the tone nor the highlight.
  bool timeLimitReached(int unitSeconds) =>
      showUnitTime && timeLimitSeconds > 0 && unitSeconds >= timeLimitSeconds;

  /// Wrong-answer ceiling options derived from these desktop preferences.
  WrongAnswerCeiling get wrongAnswerCeilingOptions {
    return WrongAnswerCeiling(
      enabled: wrongAnswerCeilingEnabled,
      value: wrongAnswerCeiling,
    );
  }

  /// Returns a copy with selected fields changed.
  DesktopQueryOptions copyWith({
    bool? wrongInputCorrectable,
    bool? completeInputRequired,
    bool? caseSensitive,
    bool? accentSensitive,
    bool? almostEnabled,
    double? almostThreshold,
    bool? showUnitTime,
    bool? showSessionTime,
    bool? showStatisticsTime,
    bool? showTotalTime,
    int? timeLimitSeconds,
    bool? minimumCorrectGuardEnabled,
    int? minCorrect,
    bool? wrongAnswerCeilingEnabled,
    int? wrongAnswerCeiling,
  }) {
    return DesktopQueryOptions(
      wrongInputCorrectable:
          wrongInputCorrectable ?? this.wrongInputCorrectable,
      completeInputRequired:
          completeInputRequired ?? this.completeInputRequired,
      caseSensitive: caseSensitive ?? this.caseSensitive,
      accentSensitive: accentSensitive ?? this.accentSensitive,
      almostEnabled: almostEnabled ?? this.almostEnabled,
      almostThreshold: almostThreshold ?? this.almostThreshold,
      showUnitTime: showUnitTime ?? this.showUnitTime,
      showSessionTime: showSessionTime ?? this.showSessionTime,
      showStatisticsTime: showStatisticsTime ?? this.showStatisticsTime,
      showTotalTime: showTotalTime ?? this.showTotalTime,
      timeLimitSeconds: timeLimitSeconds ?? this.timeLimitSeconds,
      minimumCorrectGuardEnabled:
          minimumCorrectGuardEnabled ?? this.minimumCorrectGuardEnabled,
      minCorrect: minCorrect ?? this.minCorrect,
      wrongAnswerCeilingEnabled:
          wrongAnswerCeilingEnabled ?? this.wrongAnswerCeilingEnabled,
      wrongAnswerCeiling: wrongAnswerCeiling ?? this.wrongAnswerCeiling,
    );
  }
}
