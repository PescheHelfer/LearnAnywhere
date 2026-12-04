import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learn_anywhere_ui_kit/learn_anywhere_ui_kit.dart';

void main() {
  testWidgets('with room to spare the body takes all that is left, between '
      'the controls above and below', (WidgetTester tester) async {
    await tester.pumpWidget(_host(height: 500));

    // 500 less 50 above, 40 below and two 10-pixel gaps.
    expect(tester.getRect(find.byKey(_above)).top, 0);
    expect(
      tester.getRect(find.byKey(_body)),
      const Rect.fromLTWH(0, 60, 300, 390),
    );
    expect(tester.getRect(find.byKey(_below)).bottom, 500);
    // Nothing to scroll: the page fits exactly.
    await tester.drag(find.byKey(_above), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(_above)).top, 0);
  });

  testWidgets('with too little room the body keeps its minimum and the whole '
      'page scrolls instead of overflowing', (WidgetTester tester) async {
    // 50 + 10 + 120 + 10 + 40 = 230 needed, 150 given.
    await tester.pumpWidget(_host(height: 150));

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byKey(_body)).height, 120);
    expect(find.byKey(_below).hitTestable(), findsNothing);

    await tester.drag(find.byKey(_above), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(_below)).bottom, 150);
    expect(find.byKey(_below).hitTestable(), findsOneWidget);
  });

  testWidgets('scrolled to its end, the fallback page shows the body and the '
      'controls below it together, with the body as tall as fits', (
    WidgetTester tester,
  ) async {
    // 230 needed, 200 given: the body may have 200 less the controls below
    // and their gap, more than its minimum.
    await tester.pumpWidget(_host(height: 200));
    expect(tester.getSize(find.byKey(_body)).height, 150);

    await tester.drag(find.byKey(_above), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byKey(_body)),
      const Rect.fromLTWH(0, 0, 300, 150),
    );
    expect(tester.getRect(find.byKey(_below)).bottom, 200);
  });
}

const Key _above = Key('above');
const Key _body = Key('body');
const Key _below = Key('below');

Widget _host({required double height}) {
  return MaterialApp(
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 300,
          height: height,
          child: const FillOrScrollLayout(
            gap: 10,
            minBodyHeight: 120,
            above: SizedBox(
              width: 200,
              height: 50,
              child: ColoredBox(key: _above, color: Colors.red),
            ),
            body: ColoredBox(key: _body, color: Colors.blue),
            below: SizedBox(
              width: 100,
              height: 40,
              child: ColoredBox(key: _below, color: Colors.green),
            ),
          ),
        ),
      ),
    ),
  );
}
