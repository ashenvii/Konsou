import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/flat_key.dart';
import 'package:konsou/components/touch_target.dart';
import 'package:konsou/design/tokens.dart';

import '../support/pump_widget.dart';

void main() {
  Widget key({required bool on, bool main = false}) => FlatKey(
    face: true,
    on: on,
    main: main,
    child: const SizedBox.square(dimension: 36),
  );

  // how wide the key is drawn
  double widthOf(WidgetTester tester) {
    final box = tester.renderObject<RenderBox>(
      find.descendant(
        of: find.byType(FlatKey),
        matching: find.byType(AnimatedContainer),
      ),
    );
    final left = box.localToGlobal(Offset.zero);
    final right = box.localToGlobal(Offset(box.size.width, 0));
    return (right - left).distance;
  }

  testWidgets('it lands like a stamp as it comes on, then nothing runs', (
    tester,
  ) async {
    await pumpWidget(tester, key(on: false));
    await pumpWidget(tester, key(on: true));
    expect(widthOf(tester), closeTo(36 * Tokens.stampFrom, 0.5));
    await tester.pump(Tokens.motionStamp * 0.45);
    expect(widthOf(tester), closeTo(36 * Tokens.stampLow, 0.5));
    await tester.pumpAndSettle();
    expect(widthOf(tester), closeTo(36, 0.01));
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('one that is on from the start, or goes off, does not stamp', (
    tester,
  ) async {
    await pumpWidget(tester, key(on: true));
    expect(widthOf(tester), closeTo(36, 0.01));
    await pumpWidget(tester, key(on: false));
    await tester.pump(const Duration(milliseconds: 16));
    expect(widthOf(tester), closeTo(36, 0.01));
  });

  testWidgets('a main action never stamps', (tester) async {
    await pumpWidget(tester, key(on: false));
    await pumpWidget(tester, key(on: false, main: true));
    expect(widthOf(tester), closeTo(36, 0.01));
  });

  testWidgets('with less motion asked for it only changes colour', (
    tester,
  ) async {
    Widget still(Widget child) => MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: child,
    );
    await pumpWidget(tester, still(key(on: false)));
    await pumpWidget(tester, still(key(on: true)));
    expect(widthOf(tester), closeTo(36, 0.01));
  });

  testWidgets('under a finger only a key without words shrinks', (
    tester,
  ) async {
    Future<double> pressed({required bool touch, required bool words}) async {
      TouchTarget.debugForce = touch;
      addTearDown(() => TouchTarget.debugForce = null);
      Widget key({required bool sunk}) => FlatKey(
        key: ValueKey((touch, words)),
        words: words,
        sunk: sunk,
        child: const SizedBox.square(dimension: 36),
      );
      await pumpWidget(tester, key(sunk: false));
      await pumpWidget(tester, key(sunk: true));
      await tester.pumpAndSettle();
      return widthOf(tester);
    }

    const shrunk = 36 * Tokens.pressScale;
    expect(await pressed(touch: true, words: true), closeTo(36, 0.01));
    expect(await pressed(touch: true, words: false), closeTo(shrunk, 0.01));
    expect(await pressed(touch: false, words: true), closeTo(shrunk, 0.01));
  });
}
