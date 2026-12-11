import 'package:learn_anywhere_core/core.dart';
import 'package:test/test.dart';

void main() {
  LearningUnit unit(String text) => LearningUnit(
    categoryId: 0,
    fields: <int, FieldValue>{0: FieldValue.plain(text)},
  );

  List<LearningUnit> units(List<String> texts) =>
      <LearningUnit>[for (final String text in texts) unit(text)];

  group('UnitsChange.between', () {
    test('an insert ahead of a unit only moves it', () {
      final UnitsChange change = UnitsChange.between(
        units(<String>['a', 'b', 'c']),
        units(<String>['a', 'new', 'b', 'c']),
      );

      expect(change.indexAfter(1), 1);
      expect(change.indexAfter(2), 3);
      expect(change.indexAfter(3), 4);
      expect(change.editedAt(2), isFalse);
      expect(change.changesNothing, isFalse);
    });

    test('a deleted unit has no position, and later ones move up', () {
      final UnitsChange change = UnitsChange.between(
        units(<String>['a', 'b', 'c']),
        units(<String>['a', 'c']),
      );

      expect(change.indexAfter(2), isNull);
      expect(change.indexAfter(3), 2);
      expect(
        change.itemAfter(
          const SessionItem(
            unitIndex: 3,
            direction: QueryDirection.direction2,
          ),
        ),
        const SessionItem(unitIndex: 2, direction: QueryDirection.direction2),
      );
      expect(
        change.itemAfter(
          const SessionItem(
            unitIndex: 2,
            direction: QueryDirection.direction1,
          ),
        ),
        isNull,
      );
    });

    test('an edited unit keeps its position and counts as edited', () {
      final UnitsChange change = UnitsChange.between(
        units(<String>['a', 'b', 'c']),
        units(<String>['a', 'b fixed', 'c']),
      );

      expect(change.indexAfter(2), 2);
      expect(change.editedAt(2), isTrue);
      expect(change.editedAt(1), isFalse);
      expect(change.editedAt(3), isFalse);
    });

    test('changing a flag is not an edit', () {
      final List<LearningUnit> before = units(<String>['a', 'b']);
      final List<LearningUnit> after = <LearningUnit>[
        before[0],
        before[1].withFlags(
          QueryDirection.direction1,
          const DifficultFlags(manual: true),
        ),
      ];

      final UnitsChange change = UnitsChange.between(before, after);

      expect(change.editedAt(2), isFalse);
      expect(change.changesNothing, isTrue);
    });

    test('an insert and an edit seen at once are told apart', () {
      final UnitsChange change = UnitsChange.between(
        units(<String>['a', 'b', 'c', 'd', 'e']),
        units(<String>['a', 'new', 'b', 'c', 'd fixed', 'e']),
      );

      expect(change.indexAfter(2), 3);
      expect(change.editedAt(2), isFalse);
      expect(change.indexAfter(3), 4);
      expect(change.indexAfter(4), 5);
      expect(change.editedAt(4), isTrue);
      expect(change.indexAfter(5), 6);
    });
  });

  group('UnitsChange.between, units next to each other', () {
    LearningUnit twoFields(String question, String answer) => LearningUnit(
      categoryId: 0,
      fields: <int, FieldValue>{
        0: FieldValue.plain(question),
        1: FieldValue.plain(answer),
      },
    );

    test('a blank unit inserted right before an edited one is not taken for '
        'it', () {
      final UnitsChange change = UnitsChange.between(
        <LearningUnit>[
          twoFields('a', '1'),
          twoFields('b', '2'),
          twoFields('c', '3'),
        ],
        <LearningUnit>[
          twoFields('a', '1'),
          twoFields('', ''),
          twoFields('b', '2 fixed'),
          twoFields('c', '3'),
        ],
      );

      expect(change.indexAfter(2), 3);
      expect(change.editedAt(2), isTrue);
    });

    test('a deleted unit next to an edited one is the one removed', () {
      final UnitsChange change = UnitsChange.between(
        <LearningUnit>[
          twoFields('a', '1'),
          twoFields('b', '2'),
          twoFields('c', '3'),
          twoFields('d', '4'),
        ],
        <LearningUnit>[
          twoFields('a', '1'),
          twoFields('c', '3 fixed'),
          twoFields('d', '4'),
        ],
      );

      expect(change.indexAfter(2), isNull);
      expect(change.indexAfter(3), 2);
      expect(change.editedAt(3), isTrue);
    });

    test('a large rewrite is paired by position', () {
      final UnitsChange change = UnitsChange.between(
        units(<String>[for (var i = 0; i < 600; i += 1) 'old $i']),
        units(<String>[for (var i = 0; i < 601; i += 1) 'new $i']),
      );

      expect(change.indexAfter(1), 1);
      expect(change.indexAfter(600), 600);
      expect(change.editedAt(600), isTrue);
    });
  });

  group('sameUnitContent', () {
    test('a field missing on one side and empty on the other is the same', () {
      expect(
        sameUnitContent(
          LearningUnit(
            categoryId: 0,
            fields: <int, FieldValue>{0: FieldValue.plain('a')},
          ),
          LearningUnit(
            categoryId: 0,
            fields: <int, FieldValue>{
              0: FieldValue.plain('a'),
              1: FieldValue.empty,
            },
          ),
        ),
        isTrue,
      );
    });

    test('another category is other content', () {
      expect(
        sameUnitContent(
          unit('a'),
          LearningUnit(
            categoryId: 1,
            fields: <int, FieldValue>{0: FieldValue.plain('a')},
          ),
        ),
        isFalse,
      );
    });
  });

  group('UnitsChange.orderAfter', () {
    SessionItem ask(int unitIndex) =>
        SessionItem(unitIndex: unitIndex, direction: QueryDirection.direction1);

    test('a removed question leaves the order, an added unit stays out, and '
        'the served count is taken again', () {
      final UnitsChange change = UnitsChange.between(
        units(<String>['a', 'b', 'c', 'd']),
        units(<String>['new', 'a', 'c', 'd', 'added']),
      );

      final ({List<SessionItem> order, int position}) followed = change
          .orderAfter(<SessionItem>[ask(1), ask(2), ask(3), ask(4)], 2);

      expect(followed.order, <SessionItem>[ask(2), ask(3), ask(4)]);
      expect(followed.position, 1);
    });

    test('a session range follows its units, and an open one stays open', () {
      final UnitsChange change = UnitsChange.between(
        units(<String>['a', 'b', 'c', 'd']),
        units(<String>['new', 'a', 'b', 'c', 'd']),
      );

      final SessionParameters ranged = change.parametersAfter(
        const SessionParameters(startIndex: 2, endIndex: 3),
      );
      expect((ranged.startIndex, ranged.endIndex), (3, 4));
      final SessionParameters open = change.parametersAfter(
        const SessionParameters(),
      );
      expect((open.startIndex, open.endIndex), (null, null));
    });
  });

  group('UnitsChange.rangeAfter', () {
    test('a whole-deck range takes in units added at either end', () {
      final UnitsChange change = UnitsChange.between(
        units(<String>['a', 'b', 'c']),
        units(<String>['first', 'a', 'b', 'c', 'last']),
      );

      expect(change.rangeAfter(start: 1, end: 3), (start: 1, end: 5));
    });

    test('a part range follows its end units past an insert ahead', () {
      final UnitsChange change = UnitsChange.between(
        units(<String>['a', 'b', 'c', 'd', 'e']),
        units(<String>['new', 'a', 'b', 'c', 'd', 'e']),
      );

      expect(change.rangeAfter(start: 2, end: 4), (start: 3, end: 5));
    });

    test('a range whose end unit was deleted ends at the one before', () {
      final UnitsChange change = UnitsChange.between(
        units(<String>['a', 'b', 'c', 'd', 'e']),
        units(<String>['a', 'b', 'c', 'e']),
      );

      expect(change.rangeAfter(start: 2, end: 4), (start: 2, end: 3));
    });

    test('a range with nothing left is empty', () {
      final UnitsChange change = UnitsChange.between(
        units(<String>['a', 'b', 'c']),
        units(<String>['a', 'c']),
      );

      final ({int start, int end}) range = change.rangeAfter(
        start: 2,
        end: 2,
      );
      expect(range.start, greaterThan(range.end));
    });
  });
}
