import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/episode_control.dart';
import 'package:konsou/components/typed_count.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    List<int> steps, {
    bool minusOff = false,
    ValueChanged<int>? onSet,
  }) => tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: const MediaQueryData(),
        child: TapRegionSurface(
          child: ColoredBox(
            color: const Color(0x00000000),
            child: Center(
              child: EpisodeControl(
                count: (done: '9', total: '28', unit: null),
                progress: 0.3,
                onSet: onSet ?? (_) {},
                onMinus: minusOff ? null : (by) => steps.add(-by),
                onPlus: steps.add,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
    group('with a number typed, a ${kind.name}', () {
      late List<int> steps;
      late List<int> set;

      Future<void> type(WidgetTester tester) async {
        steps = [];
        set = [];
        // a step before the number is set is told apart by a 0
        await pump(
          tester,
          steps,
          onSet: (count) => set.addAll([...steps.map((_) => 0), count]),
        );
        await tester.tap(find.byType(TypedCount), kind: kind);
        await tester.pump();
        await tester.enterText(find.byType(EditableText), '12');
      }

      testWidgets('elsewhere sets it', (tester) async {
        await type(tester);
        await tester.tapAt(const Offset(5, 5), kind: kind);
        await tester.pump();
        expect(set, [12]);
        expect(find.byType(EditableText), findsNothing);
      });

      testWidgets('on plus or minus sets it first, then steps', (tester) async {
        for (final (key, by) in [
          ('One episode more', 1),
          ('One episode less', -1),
        ]) {
          await type(tester);
          await tester.tap(find.bySemanticsLabel(key), kind: kind);
          await tester.pump();
          expect(set, [12]);
          expect(steps, [by]);
          expect(find.byType(EditableText), findsNothing);
          // as leaving the page does: nothing is set again
          await tester.pumpWidget(const SizedBox());
          expect(set, [12]);
        }
      });
    });
  }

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
