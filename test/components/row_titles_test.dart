import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/row_titles.dart';
import 'package:konsou/design/tokens.dart';

const _long = 'Monogatari Series: Off Monster Season';

Future<void> _pump(
  WidgetTester tester,
  RowTitles titles, {
  double width = 200,
}) => tester.pumpWidget(
  Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: const MediaQueryData(size: Size(800, 600)),
      child: Overlay(
        initialEntries: [
          OverlayEntry(
            builder: (_) => Align(
              alignment: Alignment.topLeft,
              child: SizedBox(width: width, child: titles),
            ),
          ),
        ],
      ),
    ),
  ),
);

void main() {
  testWidgets('a cut name shows whole in a tip after a short hover', (
    tester,
  ) async {
    await _pump(tester, const RowTitles(name: _long, line: 'TV'));
    expect(find.text(_long), findsOneWidget);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.text(_long)));
    await tester.pump(Tokens.tipDelay);
    await tester.pumpAndSettle();
    expect(find.text(_long), findsNWidgets(2));
  });

  testWidgets('a name that fits has no tip', (tester) async {
    await _pump(
      tester,
      const RowTitles(name: 'Bakemonogatari', line: 'TV'),
      width: 400,
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.text('Bakemonogatari')));
    await tester.pump(Tokens.tipDelay);
    await tester.pumpAndSettle();
    expect(find.text('Bakemonogatari'), findsOneWidget);
  });
}
