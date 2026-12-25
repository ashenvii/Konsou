import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/screens/detail/detail_section.dart';

void main() {
  Future<void> pumpSection(WidgetTester tester, {double width = 800}) =>
      tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DetailSection(
                    title: 'Songs',
                    count: '4 songs',
                    aside: SizedBox(key: Key('aside'), width: 120, height: 10),
                    child: SizedBox(key: Key('content'), height: 40),
                  ),
                  SizedBox(key: Key('next'), height: 10),
                ],
              ),
            ),
          ),
        ),
      );

  Rect at(WidgetTester tester, String key) =>
      tester.getRect(find.byKey(Key(key)));

  testWidgets('room, not a line, sets the name off from what it holds', (
    tester,
  ) async {
    await pumpSection(tester);
    final name = tester.getRect(find.text('Songs'));
    expect(at(tester, 'content').top - name.bottom, Tokens.space4);
    expect(at(tester, 'next').top - at(tester, 'content').bottom, 48);
  });

  testWidgets('the note stands at the right, or under the name with no room', (
    tester,
  ) async {
    await pumpSection(tester);
    expect(at(tester, 'aside').right, 800);
    await pumpSection(tester, width: 260);
    final name = tester.getRect(find.text('Songs'));
    expect(at(tester, 'aside').top, greaterThanOrEqualTo(name.bottom));
    expect(at(tester, 'aside').left, 0);
  });

  testWidgets('the count goes under a name it has no room beside', (
    tester,
  ) async {
    await pumpSection(tester);
    final oneLine = tester.getRect(find.text('Songs'));
    expect(tester.getRect(find.text('4 songs')).left, oneLine.right + 12);

    await pumpSection(tester, width: oneLine.width + 20);
    final name = tester.getRect(find.text('Songs'));
    expect(name.height, oneLine.height);
    expect(tester.getRect(find.text('4 songs')).top, greaterThan(name.top));
    expect(tester.getRect(find.text('4 songs')).left, name.left);
  });
}
