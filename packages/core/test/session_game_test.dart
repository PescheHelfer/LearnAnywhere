import 'package:learn_anywhere_core/core.dart';
import 'package:test/test.dart';

const SessionItem _question = SessionItem(
  unitIndex: 1,
  direction: QueryDirection.direction1,
);

RatedAttempt _rated(AttemptRating rating) =>
    RatedAttempt(question: _question, rating: rating);

void main() {
  group('A session game', () {
    test('Tug of War names its choice and takes a rating by its own rules',
        () {
      final SessionGame game = TugOfWarGame(TugOfWarState.start());
      expect(game.choice, GameChoice.tugOfWar);
      final SessionGame next = game.apply(_rated(AttemptRating.wrong));
      expect(next, isA<TugOfWarGame>());
      expect((next as TugOfWarGame).state.rope, -1);
    });

    test('Territory names its choice and takes a rating by its own rules', () {
      final SessionGame game = TerritoryGame(
        TerritoryState.start(const <SessionItem>[_question]),
      );
      expect(game.choice, GameChoice.territory);
      final SessionGame next = game.apply(_rated(AttemptRating.correct));
      expect(next, isA<TerritoryGame>());
      expect(summarizeTerritory((next as TerritoryGame).state).claimed, 1);
    });

    test('a rating that changes nothing returns the identical game', () {
      final SessionGame tug = TugOfWarGame(TugOfWarState.start());
      expect(identical(tug.apply(_rated(AttemptRating.noCount)), tug), isTrue);
      final SessionGame territory = TerritoryGame(
        TerritoryState.start(const <SessionItem>[_question]),
      ).apply(_rated(AttemptRating.correct));
      expect(
        identical(territory.apply(_rated(AttemptRating.noCount)), territory),
        isTrue,
      );
    });

    test('Tug of War ignores the askable questions and deck edits', () {
      final SessionGame tug = TugOfWarGame(
        TugOfWarState.start(),
      ).apply(_rated(AttemptRating.correct));
      expect(identical(tug.followAskable(const <SessionItem>[]), tug), isTrue);
      expect(
        identical(tug.followMastered(const <SessionItem>[_question]), tug),
        isTrue,
      );
      expect(
        identical(
          tug.followUnitsChange(
            UnitsChange.between(<LearningUnit>[
              _unit('a'),
            ], const <LearningUnit>[]),
          ),
          tug,
        ),
        isTrue,
      );
    });

    test('Territory follows the askable questions and deck edits, and returns '
        'the identical game when nothing moves', () {
      final SessionGame game = TerritoryGame(
        TerritoryState.start(const <SessionItem>[_question]),
      );
      expect(
        identical(game.followAskable(const <SessionItem>[_question]), game),
        isTrue,
      );
      final SessionGame grown = game.followAskable(const <SessionItem>[
        _question,
        SessionItem(unitIndex: 2, direction: QueryDirection.direction1),
      ]);
      expect(
        summarizeTerritory((grown as TerritoryGame).state).territories.length,
        2,
      );
      final SessionGame shrunk = grown.followUnitsChange(
        UnitsChange.between(
          <LearningUnit>[_unit('a'), _unit('b')],
          <LearningUnit>[_unit('b')],
        ),
      );
      expect(
        summarizeTerritory((shrunk as TerritoryGame).state).territories.length,
        1,
      );
    });

    test('Territory follows the mastered questions, and returns the identical '
        'game when the set is unchanged', () {
      final SessionGame rated = TerritoryGame(
        TerritoryState.start(const <SessionItem>[_question]),
      ).apply(_rated(AttemptRating.correct));
      final SessionGame mastered = rated.followMastered(
        const <SessionItem>[_question],
      );
      expect(
        summarizeTerritory((mastered as TerritoryGame).state).claimed,
        1,
      );
      expect(
        identical(
          mastered.followMastered(const <SessionItem>[_question]),
          mastered,
        ),
        isTrue,
      );
      final SessionGame none = mastered.followMastered(null);
      expect((none as TerritoryGame).state.showsMastery, isFalse);
    });
  });
}

LearningUnit _unit(String text) => LearningUnit(
  categoryId: 0,
  fields: <int, FieldValue>{0: FieldValue.plain(text)},
);
