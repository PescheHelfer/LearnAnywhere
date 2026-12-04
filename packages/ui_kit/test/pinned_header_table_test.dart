import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learn_anywhere_ui_kit/learn_anywhere_ui_kit.dart';

void main() {
  testWidgets('the header stays on screen after the rows are scrolled', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_host(_table(rowCount: 200)));

    expect(find.text('Name').hitTestable(), findsOneWidget);
    expect(find.text('r0 c1'), findsOneWidget);

    await tester.drag(find.text('r3 c1'), const Offset(0, -600));
    await tester.pumpAndSettle();

    expect(find.text('r0 c1'), findsNothing);
    expect(find.text('Name').hitTestable(), findsOneWidget);
    // The header is still above the rows, not scrolled away with them.
    final double headerBottom = tester.getRect(find.text('Name')).bottom;
    final Finder firstVisibleRow = find
        .textContaining(' c1')
        .hitTestable()
        .first;
    expect(tester.getRect(firstVisibleRow).top, greaterThan(headerBottom));
  });

  for (final int zoomPercent in <int>[100, 200]) {
    testWidgets('headings and cells line up at $zoomPercent per cent', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _host(_table(rowCount: 3), zoomPercent: zoomPercent, width: 1000),
      );

      // Text columns start where their heading starts; the numeric column
      // ends where its heading ends.
      for (final (String heading, int column) in const <(String, int)>[
        ('#', 0),
        ('Name', 1),
      ]) {
        for (var row = 0; row < 3; row += 1) {
          expect(
            tester.getRect(find.text('r$row c$column')).left,
            tester.getRect(find.text(heading)).left,
            reason: '$heading, row $row',
          );
        }
      }
      for (var row = 0; row < 3; row += 1) {
        expect(
          tester.getRect(find.text('r$row c2')).right,
          tester.getRect(find.text('Count')).right,
          reason: 'Count, row $row',
        );
      }
      // No heading runs into the next column, even where the heading is
      // wider than the width asked for (Count at 200 per cent).
      expect(
        tester.getRect(find.text('#')).right,
        lessThan(tester.getRect(find.text('Name')).left),
      );
      expect(
        tester.getRect(find.text('Name')).right,
        lessThan(tester.getRect(find.text('Count')).left),
      );
      expect(
        tester.getRect(find.text('r0 c1')).right,
        lessThan(tester.getRect(find.text('r0 c2')).left),
      );
    });
  }

  for (final int zoomPercent in <int>[100, 200]) {
    testWidgets('a column as wide as widthForText shows its longest text '
        'whole at $zoomPercent per cent', (WidgetTester tester) async {
      const List<String> paths = <String>[
        '/short.vok',
        '/a/much/longer/path/to/a/deck/file.vok',
      ];
      await tester.pumpWidget(
        _host(
          Builder(
            builder: (BuildContext context) => PinnedHeaderTable(
              columns: <PinnedHeaderColumn>[
                PinnedHeaderColumn(
                  label: 'File',
                  width: PinnedHeaderTable.widthForText(context, paths),
                ),
              ],
              rowCount: paths.length,
              cellBuilder: (BuildContext context, int row, int column) =>
                  Text(paths[row]),
            ),
          ),
          zoomPercent: zoomPercent,
          width: 2000,
        ),
      );
      await tester.pumpAndSettle();

      for (final String path in paths) {
        expect(
          tester.renderObject<RenderParagraph>(find.text(path)).didExceedMaxLines,
          isFalse,
          reason: path,
        );
      }
    });
  }

  testWidgets('a column grows with the zoom level', (
    WidgetTester tester,
  ) async {
    /// The first column, 40 wide, from its heading's start to the next one's.
    Future<double> firstColumnWidth(int zoomPercent) async {
      await tester.pumpWidget(
        _host(_table(rowCount: 1), zoomPercent: zoomPercent, width: 1000),
      );
      // The theme animates from one zoom level to the next.
      await tester.pumpAndSettle();
      return tester.getRect(find.text('Name')).left -
          tester.getRect(find.text('#')).left;
    }

    final double normal = await firstColumnWidth(100);
    // Its content doubles to 80; the gaps between columns stay put.
    expect(await firstColumnWidth(200), normal + 40);
    // Below the normal level a column keeps its normal width.
    expect(await firstColumnWidth(75), normal);
  });

  testWidgets('tapping a sortable heading asks for a sort, and the arrow '
      'follows the direction', (WidgetTester tester) async {
    final List<bool> asked = <bool>[];
    Future<void> pumpSorted(bool? ascending) async {
      await tester.pumpWidget(
        _host(
          _table(rowCount: 3, sortAscending: ascending, onSort: asked.add),
        ),
      );
    }

    final Finder nameHeading = find.text('Name');
    Finder arrow(IconData icon) => find.descendant(
      of: find.ancestor(of: nameHeading, matching: find.byType(InkWell)),
      matching: find.byIcon(icon),
    );

    // Not the sorted column: no arrow, and a tap asks for ascending.
    await pumpSorted(null);
    expect(find.byIcon(Icons.arrow_upward), findsNothing);
    expect(find.byIcon(Icons.arrow_downward), findsNothing);
    await tester.tap(nameHeading);
    expect(asked, <bool>[true]);

    // Sorted ascending: an up arrow, and a tap flips to descending.
    await pumpSorted(true);
    expect(arrow(Icons.arrow_upward), findsOneWidget);
    expect(find.byIcon(Icons.arrow_downward), findsNothing);
    await tester.tap(nameHeading);
    expect(asked, <bool>[true, false]);

    // Sorted descending: a down arrow, and a tap flips back.
    await pumpSorted(false);
    expect(arrow(Icons.arrow_downward), findsOneWidget);
    expect(find.byIcon(Icons.arrow_upward), findsNothing);
    await tester.tap(nameHeading);
    expect(asked, <bool>[true, false, true]);

    // A heading without a sort callback does nothing when tapped.
    await tester.tap(find.text('Count'));
    expect(asked, <bool>[true, false, true]);
  });

  testWidgets('a sortable heading keeps its width when the sort moves to it', (
    WidgetTester tester,
  ) async {
    Future<double> countLeft(bool? ascending) async {
      await tester.pumpWidget(
        _host(
          _table(rowCount: 1, sortAscending: ascending, onSort: (_) {}),
          width: 1000,
        ),
      );
      return tester.getRect(find.text('r0 c2')).left;
    }

    final double unsorted = await countLeft(null);
    expect(await countLeft(true), unsorted);
  });

  testWidgets('selected rows are tinted and the others are not', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _host(_table(rowCount: 4, isRowSelected: (int row) => row.isOdd)),
    );

    /// The colour behind row [row]'s first cell.
    Color? background(int row) {
      final Iterable<DecoratedBox> boxes = tester.widgetList<DecoratedBox>(
        find.ancestor(
          of: find.text('r$row c0'),
          matching: find.byType(DecoratedBox),
        ),
      );
      for (final DecoratedBox box in boxes) {
        final Color? color = (box.decoration as BoxDecoration?)?.color;
        if (color != null) {
          return color;
        }
      }
      return null;
    }

    final ColorScheme colors = Theme.of(
      tester.element(find.text('r0 c0')),
    ).colorScheme;
    expect(background(0), isNull);
    expect(background(2), isNull);
    expect(background(1), colors.primary.withValues(alpha: 0.08));
    expect(background(3), colors.primary.withValues(alpha: 0.08));
  });

  testWidgets('with many rows only about a screenful is built', (
    WidgetTester tester,
  ) async {
    final Set<int> built = <int>{};
    await tester.pumpWidget(
      _host(
        PinnedHeaderTable(
          columns: const <PinnedHeaderColumn>[
            PinnedHeaderColumn(label: 'Row', width: 80),
          ],
          rowCount: 10000,
          cellBuilder: (BuildContext context, int row, int column) {
            built.add(row);
            return Text('$row');
          },
        ),
      ),
    );

    // 300 pixels hold the header and seven 36-pixel rows; the list builds a
    // little beyond what shows, but nowhere near ten thousand.
    expect(built, contains(0));
    expect(built.length, lessThan(30));

    // Scrolling far down builds the rows there, not everything on the way.
    built.clear();
    await tester.drag(find.text('3'), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(built.length, lessThan(30));
    expect(built.reduce((int a, int b) => a < b ? a : b), greaterThan(20));
  });

  testWidgets('sideways scrolling moves the header and the rows together', (
    WidgetTester tester,
  ) async {
    // Far wider than the 400-pixel host.
    await tester.pumpWidget(_host(_table(rowCount: 20, nameWidth: 900)));

    final double headingBefore = tester.getRect(find.text('Count')).right;
    final double cellBefore = tester.getRect(find.text('r0 c2')).right;
    expect(headingBefore, greaterThan(400));
    expect(find.text('Count').hitTestable(), findsNothing);

    await tester.drag(find.text('r1 c1'), const Offset(-2000, 0));
    await tester.pumpAndSettle();

    final double headingAfter = tester.getRect(find.text('Count')).right;
    expect(headingAfter, lessThan(headingBefore));
    expect(headingAfter, lessThan(400));
    expect(find.text('Count').hitTestable(), findsOneWidget);
    // Both moved by the same distance, so they are still lined up.
    expect(tester.getRect(find.text('r0 c2')).right, headingAfter);
    expect(cellBefore - headingAfter, headingBefore - headingAfter);
  });

  testWidgets('a new sort shows the top of the list, wherever it was '
      'scrolled to', (WidgetTester tester) async {
    await tester.pumpWidget(
      _host(_table(rowCount: 200, sortAscending: true, onSort: (_) {})),
    );
    await tester.drag(find.text('r3 c1'), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.text('r0 c1'), findsNothing);

    // Same rows, other direction: the caller has re-sorted them.
    await tester.pumpWidget(
      _host(_table(rowCount: 200, sortAscending: false, onSort: (_) {})),
    );
    await tester.pumpAndSettle();
    expect(find.text('r0 c1').hitTestable(), findsOneWidget);
  });

  testWidgets('a change that is not a sort keeps the scroll position', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_host(_table(rowCount: 200)));
    await tester.drag(find.text('r3 c1'), const Offset(0, -2000));
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      _host(_table(rowCount: 200, isRowSelected: (int row) => row == 60)),
    );
    await tester.pumpAndSettle();
    expect(find.text('r0 c1'), findsNothing);
  });
}

/// A three-column table of [rowCount] rows whose cells read "r<row> c<col>".
PinnedHeaderTable _table({
  required int rowCount,
  bool Function(int row)? isRowSelected,
  bool? sortAscending,
  ValueChanged<bool>? onSort,
  double nameWidth = 120,
}) {
  return PinnedHeaderTable(
    columns: <PinnedHeaderColumn>[
      const PinnedHeaderColumn(label: '#', width: 40),
      PinnedHeaderColumn(
        label: 'Name',
        width: nameWidth,
        onSort: onSort,
        sortAscending: sortAscending,
      ),
      const PinnedHeaderColumn(label: 'Count', width: 60, numeric: true),
    ],
    rowCount: rowCount,
    isRowSelected: isRowSelected,
    cellBuilder: (BuildContext context, int row, int column) =>
        Text('r$row c$column'),
  );
}

/// Hosts [child] in a 400×300 box at [zoomPercent].
Widget _host(
  Widget child, {
  int zoomPercent = LearnAnywhereZoom.normal,
  double width = 400,
}) {
  return MaterialApp(
    theme: LearnAnywhereTheme.light(zoomPercent: zoomPercent),
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: width, height: 300, child: child),
      ),
    ),
  );
}
