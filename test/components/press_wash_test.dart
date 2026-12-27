import 'package:flutter/gestures.dart' show kPressTimeout;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/press_wash.dart';
import 'package:konsou/components/pressable.dart';
import 'package:konsou/components/touch_target.dart';
import 'package:konsou/design/tokens.dart';

import '../support/pump_widget.dart';

void main() {
  setUp(() => TouchTarget.debugForce = true);
  tearDown(() => TouchTarget.debugForce = null);

  // a list of rows, the first with a key at its left
  Future<void> pump(WidgetTester tester) => pumpWidget(
    tester,
    SizedBox(
      width: 300,
      height: 400,
      child: ListView(
        children: [
          for (var row = 0; row < 20; row++)
            GestureDetector(
              onTap: () {},
              child: PressWash(
                key: ValueKey(row),
                child: SizedBox(
                  height: 60,
                  child: Row(
                    children: [
                      Pressable(
                        onPressed: () {},
                        builder: (_, _) => const SizedBox.square(dimension: 48),
                      ),
                      Text('row $row'),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );

  final row = find.byKey(const ValueKey(0));
  final painted = find.descendant(
    of: row,
    matching: find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.foregroundPainter != null,
    ),
  );
  void expectDark() => expect(painted, isNot(paints..rrect()));
  void expectLit([double share = 1]) => expect(
    painted,
    paints..rrect(
      color: Tokens.ink.withValues(alpha: Tokens.flatHoverAlpha * share),
    ),
  );

  const on = Offset(200, 30);

  testWidgets('a held finger washes it after the wait, and it goes with it', (
    tester,
  ) async {
    await pump(tester);
    final finger = await tester.startGesture(on);
    for (var time = 1; time < kPressTimeout.inMilliseconds; time++) {
      await tester.pump(const Duration(milliseconds: 1));
      expectDark();
    }
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(Tokens.motionHoverIn);
    expectLit();
    await finger.up();
    await tester.pump();
    await tester.pump(Tokens.motionOpen);
    expectDark();
  });

  testWidgets('a scroll that starts on it never lights it', (tester) async {
    await pump(tester);
    final finger = await tester.startGesture(on);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 10));
      expectDark();
    }
    await finger.moveBy(const Offset(0, -30));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expectDark();
    }
    await finger.up();
    await tester.pump();
    expectDark();
  });

  testWidgets('a quick tap shows at once and fades', (tester) async {
    await pump(tester);
    await tester.tapAt(on);
    await tester.pump();
    expectLit();
    await tester.pump(Tokens.motionOpen);
    expectDark();
  });

  testWidgets('a key inside it takes the press for itself', (tester) async {
    await pump(tester);
    final finger = await tester.startGesture(const Offset(20, 30));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(Tokens.motionHoverIn);
    expectDark();
    await finger.up();
    await tester.pump();
    expectDark();
  });

  testWidgets('on the PC it is not there', (tester) async {
    TouchTarget.debugForce = false;
    await pump(tester);
    expect(painted, findsNothing);
  });

  testWidgets('a row that leaves while a finger is on it lets go quietly', (
    tester,
  ) async {
    for (final end in ['lift', 'move', 'cancel']) {
      await pump(tester);
      final finger = await tester.startGesture(tester.getCenter(row));
      await tester.pump(kPressTimeout * 2);
      await tester.pumpWidget(const SizedBox());
      switch (end) {
        case 'lift':
          await finger.up();
        case 'move':
          await finger.moveBy(const Offset(0, 60));
          await finger.up();
        case 'cancel':
          await finger.cancel();
      }
      expect(tester.takeException(), isNull, reason: end);
    }
  });
}
