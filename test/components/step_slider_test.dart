import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/slider_track.dart';
import 'package:konsou/components/step_slider.dart';

import '../support/pump_widget.dart';

void main() {
  SemanticsNode sliderNode(WidgetTester tester) => tester.getSemantics(
    find.descendant(
      of: find.byType(StepSlider),
      matching: find.byType(FocusableActionDetector),
    ),
  );

  // what a screen reader hears from the slider at its 3 stop; one that is
  // off has nothing to step to and takes no focus
  Matcher sliderAtThree({required bool on}) => matchesSemantics(
    isSlider: true,
    label: 'Cards per row',
    value: '3',
    increasedValue: on ? '4' : null,
    decreasedValue: on ? 'Auto' : null,
    hasIncreaseAction: on,
    hasDecreaseAction: on,
    hasEnabledState: true,
    isEnabled: on,
    isFocusable: on,
    hasFocusAction: on,
  );

  const stops = ['Auto', '3', '4', '5'];

  Future<List<int>> pumpSlider(WidgetTester tester, {int index = 0}) async {
    final picked = <int>[];
    await pumpWidget(
      tester,
      SizedBox(
        width: 200,
        child: StatefulBuilder(
          builder: (context, setState) => StepSlider(
            label: 'Cards per row',
            stops: stops,
            index: index,
            onChanged: (stop) => setState(() {
              index = stop;
              picked.add(stop);
            }),
          ),
        ),
      ),
    );
    return picked;
  }

  testWidgets('a tap lands on the nearest stop', (tester) async {
    final picked = await pumpSlider(tester);
    final box = tester.getRect(find.byType(StepSlider));
    await tester.tapAt(Offset(box.right - 2, box.center.dy));
    await tester.tapAt(Offset(box.center.dx + 10, box.center.dy));
    expect(picked, [3, 2]);
  });

  testWidgets('the arrow keys step and stop at the ends', (tester) async {
    final picked = await pumpSlider(tester, index: 3);
    Focus.of(tester.element(find.byType(LayoutBuilder).first)).requestFocus();
    await tester.pump();
    for (final key in [
      LogicalKeyboardKey.arrowRight,
      LogicalKeyboardKey.arrowLeft,
      LogicalKeyboardKey.arrowLeft,
    ]) {
      await tester.sendKeyEvent(key);
      await tester.pump();
    }
    expect(picked, [2, 1]);
  });

  testWidgets('a screen reader hears it as a slider with its stop', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpSlider(tester, index: 1);
    expect(sliderNode(tester), sliderAtThree(on: true));
    semantics.dispose();
  });

  testWidgets('with no onChanged it is off: grayed, and a tap, a drag or an '
      'arrow key does nothing', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpWidget(
      tester,
      const SizedBox(
        width: 200,
        child: StepSlider(
          label: 'Cards per row',
          stops: stops,
          index: 1,
          onChanged: null,
        ),
      ),
    );
    final box = tester.getRect(find.byType(StepSlider));
    await tester.tapAt(Offset(box.right - 2, box.center.dy));
    await tester.dragFrom(box.centerLeft, const Offset(150, 0));
    await tester.pump();
    final track = tester.widget<SliderTrack>(find.byType(SliderTrack));
    expect(track.off, isTrue);
    expect(track.thumbs, [1 / 3]);
    expect(sliderNode(tester), sliderAtThree(on: false));
    semantics.dispose();
  });
}
