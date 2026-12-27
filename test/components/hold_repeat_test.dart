import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/hold_repeat.dart';
import 'package:konsou/components/touch_target.dart';

void main() {
  group('holdPace', () {
    test('is slow at first, then quicker, then five at a time', () {
      expect(holdPace(const Duration(milliseconds: 500)), (
        gap: const Duration(milliseconds: 150),
        by: 1,
      ));
      expect(holdPace(const Duration(milliseconds: 1500)), (
        gap: const Duration(milliseconds: 80),
        by: 1,
      ));
      expect(holdPace(const Duration(milliseconds: 3000)), (
        gap: const Duration(milliseconds: 120),
        by: 5,
      ));
    });
  });

  group('HoldRepeat', () {
    testWidgets('steps once at once, then after the wait, then keeps going', (
      tester,
    ) async {
      final steps = <int>[];
      final hold = HoldRepeat()..start(steps.add);
      expect(steps, [1]);
      await tester.pump(const Duration(milliseconds: 499));
      expect(steps, [1]);
      await tester.pump(const Duration(milliseconds: 1));
      expect(steps, [1, 1]);
      await tester.pump(const Duration(milliseconds: 150));
      expect(steps, [1, 1, 1]);
      hold.stop();
      await tester.pump(const Duration(seconds: 5));
      expect(steps, hasLength(3));
    });

    testWidgets('a finger holds for as long as Android waits', (tester) async {
      TouchTarget.debugForce = true;
      addTearDown(() => TouchTarget.debugForce = null);
      final steps = <int>[];
      final hold = HoldRepeat()..start(steps.add, waits: true);
      await tester.pump(const Duration(milliseconds: 399));
      expect(steps, isEmpty);
      await tester.pump(const Duration(milliseconds: 1));
      expect(steps, [1]);
      hold.stop();
    });

    testWidgets('takes five at a time once held three seconds', (tester) async {
      final steps = <int>[];
      final hold = HoldRepeat()..start(steps.add);
      for (var i = 0; i < 64; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(steps, contains(5));
      // nothing before the jump took more than one
      expect(steps.takeWhile((by) => by == 1).length, greaterThan(10));
      hold.stop();
    });
  });
}
