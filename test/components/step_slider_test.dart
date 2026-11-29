import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/step_slider.dart';

import '../support/pump_widget.dart';

void main() {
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
    expect(
      tester.getSemantics(find.byType(StepSlider)),
      matchesSemantics(
        isSlider: true,
        label: 'Cards per row',
        value: '3',
        increasedValue: '4',
        decreasedValue: 'Auto',
        hasIncreaseAction: true,
        hasDecreaseAction: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );
    semantics.dispose();
  });
}
