import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/episode_control.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    List<int> steps, {
    bool minusOff = false,
  }) => tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: const MediaQueryData(),
        child: Center(
          child: EpisodeControl(
            count: (done: '9', total: '28', unit: null),
            progress: 0.3,
            onSet: (_) {},
            onMinus: minusOff ? null : (by) => steps.add(-by),
            onPlus: steps.add,
          ),
        ),
      ),
    ),
  );

  testWidgets('a tap steps once', (tester) async {
    final steps = <int>[];
    await pump(tester, steps);
    await tester.tap(find.bySemanticsLabel('One episode more'));
    await tester.pump(const Duration(seconds: 1));
    expect(steps, [1]);
  });

  testWidgets('held, it steps again, quicker the longer it is held', (
    tester,
  ) async {
    final steps = <int>[];
    await pump(tester, steps);
    final hold = await tester.startGesture(
      tester.getCenter(find.bySemanticsLabel('One episode more')),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump();
    expect(steps, [1]);
    await tester.pump(const Duration(milliseconds: 700));
    expect(steps.length, greaterThan(1));
    await tester.pump(const Duration(milliseconds: 3000));
    expect(steps, contains(5));
    await hold.up();
    final count = steps.length;
    await tester.pump(const Duration(seconds: 2));
    expect(steps, hasLength(count));
  });

  testWidgets('minus steps down by the same amounts', (tester) async {
    final steps = <int>[];
    await pump(tester, steps);
    final hold = await tester.startGesture(
      tester.getCenter(find.bySemanticsLabel('One episode less')),
    );
    await tester.pump(const Duration(milliseconds: 700));
    await hold.up();
    expect(steps.every((step) => step < 0), isTrue);
    expect(steps.length, greaterThan(1));
  });

  testWidgets('a minus that is off does nothing', (tester) async {
    final steps = <int>[];
    await pump(tester, steps, minusOff: true);
    await tester.tap(find.bySemanticsLabel('One episode less'));
    await tester.pump(const Duration(seconds: 1));
    expect(steps, isEmpty);
  });
}
