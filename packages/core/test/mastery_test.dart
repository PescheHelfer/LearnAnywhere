import 'package:learn_anywhere_core/core.dart';
import 'package:test/test.dart';

/// The statistics a direction holds after [ratings], `true` for correct.
DirectionStats _rated(
  List<bool> ratings, {
  WrongAnswerCeiling ceiling = const WrongAnswerCeiling(),
}) {
  DirectionStats stats = const DirectionStats();
  for (final bool correct in ratings) {
    stats = recordAttempt(
      stats,
      correct ? AttemptRating.correct : AttemptRating.wrong,
      wrongAnswerCeiling: ceiling,
    );
  }
  return stats;
}

void main() {
  const SessionParameters guardAtTwo = SessionParameters(
    mode: SessionMode.superQuery,
    minimumCorrectGuardEnabled: true,
    minCorrect: 2,
  );

  group('mastery with the minimum-correct guard', () {
    test('counts correct ratings, not attempts', () {
      // The worked example of the ticket, at the default 40 % threshold.
      expect(isMastered(_rated(<bool>[true]), guardAtTwo), isFalse);
      expect(isMastered(_rated(<bool>[true, false]), guardAtTwo), isFalse);
      expect(isMastered(_rated(<bool>[true, false, true]), guardAtTwo), isTrue);
      expect(isMastered(_rated(<bool>[false, true, true]), guardAtTwo), isTrue);
    });

    test('with the guard off, one correct rating still masters', () {
      const SessionParameters noGuard = SessionParameters(
        mode: SessionMode.superQuery,
      );
      expect(isMastered(_rated(<bool>[true]), noGuard), isTrue);
      expect(isMastered(_rated(<bool>[true, false]), noGuard), isTrue);
      expect(isMastered(_rated(<bool>[false]), noGuard), isFalse);
    });

    test('a wrong rating never turns a direction mastered', () {
      final List<SessionParameters> rules = <SessionParameters>[
        for (final double threshold in <double>[0.4, 0.8])
          for (final int? minCorrect in <int?>[null, 1, 2, 3])
            SessionParameters(
              mode: SessionMode.superQuery,
              masteryThreshold: threshold,
              minimumCorrectGuardEnabled: minCorrect != null,
              minCorrect: minCorrect ?? 2,
            ),
      ];
      const List<WrongAnswerCeiling> ceilings = <WrongAnswerCeiling>[
        WrongAnswerCeiling(),
        WrongAnswerCeiling(enabled: true, value: 0),
        WrongAnswerCeiling(enabled: true, value: 2),
      ];
      var checked = 0;
      for (var attempts = 0; attempts <= 6; attempts += 1) {
        for (var correct = 0; correct <= attempts; correct += 1) {
          final DirectionStats before = DirectionStats(
            attempts: attempts,
            correct: correct,
          );
          for (final WrongAnswerCeiling ceiling in ceilings) {
            final DirectionStats after = recordAttempt(
              before,
              AttemptRating.wrong,
              wrongAnswerCeiling: ceiling,
            );
            for (final SessionParameters rule in rules) {
              if (!isMastered(before, rule)) {
                checked += 1;
                expect(
                  isMastered(after, rule),
                  isFalse,
                  reason:
                      '$correct/$attempts, wrong, threshold '
                      '${rule.masteryThreshold}, guard '
                      '${rule.minimumCorrectGuardEnabled ? rule.minCorrect : 'off'}, '
                      'ceiling ${ceiling.enabled ? ceiling.value : 'off'}',
                );
              }
            }
          }
        }
      }
      expect(checked, greaterThan(0));
    });

    test('Level learning: a wrong rating never promotes a unit', () {
      const SessionParameters ladder = SessionParameters(
        mode: SessionMode.levelLearning,
        minimumCorrectGuardEnabled: true,
        minCorrect: 2,
      );
      LevelDirectionStats stats = const LevelDirectionStats(
        currentLevel: 2,
        levels: <int, DirectionStats>{},
      );
      stats = recordLevelLearningAttempt(
        stats,
        AttemptRating.correct,
        parameters: ladder,
      );
      expect(stats.currentLevel, 2);
      // 1 of 2 is above the threshold, but the wrong does not promote.
      stats = recordLevelLearningAttempt(
        stats,
        AttemptRating.wrong,
        parameters: ladder,
      );
      expect(stats.currentLevel, 2);
      // The second correct does.
      stats = recordLevelLearningAttempt(
        stats,
        AttemptRating.correct,
        parameters: ladder,
      );
      expect(stats.currentLevel, 1);
    });

    test(
      'Level learning: free recall is mastered on a correct rating only',
      () {
        const SessionParameters ladder = SessionParameters(
          mode: SessionMode.levelLearning,
          minimumCorrectGuardEnabled: true,
          minCorrect: 2,
        );
        LevelDirectionStats atFreeRecall(List<bool> ratings) =>
            LevelDirectionStats(
              currentLevel: kFreeRecallLevel,
              levels: <int, DirectionStats>{kFreeRecallLevel: _rated(ratings)},
            );
        expect(
          isLevelLearningMastered(
            atFreeRecall(<bool>[true, false]),
            parameters: ladder,
          ),
          isFalse,
        );
        expect(
          isLevelLearningMastered(
            atFreeRecall(<bool>[true, false, true]),
            parameters: ladder,
          ),
          isTrue,
        );
      },
    );
  });

  group('the guard on disk', () {
    test('keeps its former keys, so a stored guard carries over', () {
      final LearnAnywhereSettings settings = decodeSettingsJson(
        '{"minimumAttemptsGuardEnabled": true, "minAttempts": 3}',
      );
      expect(settings.minimumCorrectGuardEnabled, isTrue);
      expect(settings.minCorrect, 3);
      final Map<String, Object?> encoded = encodeSettings(settings);
      expect(encoded['minimumAttemptsGuardEnabled'], isTrue);
      expect(encoded['minAttempts'], 3);
    });
  });
}
