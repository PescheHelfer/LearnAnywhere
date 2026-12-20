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
  });
}
