import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/range_slider.dart';
import 'package:konsou/components/slider_track.dart';

import '../support/pump_widget.dart';

void main() {
  // eleven stops, 20 px apart
  Future<List<(int, int)>> pumpRange(
    WidgetTester tester, {
    int from = 0,
    int to = 10,
  }) async {
    final picked = <(int, int)>[];
    await pumpWidget(
      tester,
      SizedBox(
        width: 200 + SliderTrack.thumb,
        child: StatefulBuilder(
          builder: (context, setState) => RangeStepSlider(
            stops: 11,
            from: from,
            to: to,
            onChanged: (a, b) => setState(() {
              from = a;
              to = b;
              picked.add((a, b));
            }),
          ),
        ),
      ),
    );
    return picked;
  }

  SliderTrack track(WidgetTester tester) =>
      tester.widget(find.byType(SliderTrack));

  Offset stop(WidgetTester tester, int at) =>
      tester.getRect(find.byType(RangeStepSlider)).centerLeft +
      Offset(SliderTrack.thumb / 2 + 20 * at, 0);

  testWidgets('a tap moves the nearer handle', (tester) async {
    final picked = await pumpRange(tester);
    await tester.tapAt(stop(tester, 2));
    await tester.pump();
    await tester.tapAt(stop(tester, 7));
    expect(picked, [(2, 10), (2, 7)]);
  });

  testWidgets('it is gray over everything and garnet once set', (tester) async {
    await pumpRange(tester);
    expect(track(tester).unset, isTrue);
    await tester.tapAt(stop(tester, 2));
    await tester.pump();
    expect(track(tester).unset, isFalse);
  });

  testWidgets('the handle under the pointer is held until it lets go', (
    tester,
  ) async {
    await pumpRange(tester);
    final drag = await tester.startGesture(stop(tester, 10));
    await tester.pump();
    expect(track(tester).held, 1);
    await drag.moveBy(const Offset(-60, 0));
    await tester.pump();
    expect(track(tester).held, 1);
    await drag.up();
    await tester.pump();
    expect(track(tester).held, isNull);
  });

  for (final (way, by, end) in [
    ('up', 80.0, (5, 9)),
    ('down', -80.0, (1, 5)),
  ]) {
    testWidgets('both handles on one stop come apart when dragged $way', (
      tester,
    ) async {
      final picked = await pumpRange(tester, from: 5, to: 5);
      final drag = await tester.startGesture(stop(tester, 5));
      for (var i = 0; i < 8; i++) {
        await drag.moveBy(Offset(by / 8, 0));
        await tester.pump();
      }
      await drag.up();
      expect(picked.last, end);
    });
  }
}
