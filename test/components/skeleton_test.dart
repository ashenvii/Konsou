import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/skeleton.dart';
import 'package:konsou/design/tokens.dart';

Widget host({required bool still, required Widget child}) => Directionality(
  textDirection: TextDirection.ltr,
  child: MediaQuery(
    data: MediaQueryData(disableAnimations: still),
    child: child,
  ),
);

void main() {
  testWidgets('it breathes while animations are on and stops when it goes', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        still: false,
        child: const Row(
          children: [
            Skeleton(width: 40, height: 60),
            Skeleton(width: 40, height: 60),
          ],
        ),
      ),
    );
    expect(SkeletonClock.instance.ticking, isTrue);
    expect(tester.binding.hasScheduledFrame, isTrue);
    expect(SkeletonClock.instance.phase, inInclusiveRange(0, 1));
    await tester.pumpWidget(const SizedBox());
    expect(SkeletonClock.instance.ticking, isFalse);
  });

  testWidgets('it stays still when the system turns animations off', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(still: true, child: const Skeleton(width: 40, height: 60)),
    );
    expect(SkeletonClock.instance.ticking, isFalse);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('it waits before it shows, so a quick answer never flashes it', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(still: false, child: const Skeleton(width: 40, height: 60)),
    );
    double shown() => tester
        .widget<FadeTransition>(
          find.descendant(
            of: find.byType(Skeleton),
            matching: find.byType(FadeTransition),
          ),
        )
        .opacity
        .value;
    expect(shown(), 0);
    await tester.pump(Tokens.skeletonWait - const Duration(milliseconds: 20));
    expect(shown(), 0);
    await tester.pump(
      Tokens.motionFirstFade + const Duration(milliseconds: 40),
    );
    expect(shown(), 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('with animations off it shows at once', (tester) async {
    await tester.pumpWidget(
      host(still: true, child: const Skeleton(width: 40, height: 60)),
    );
    final fade = tester.widget<FadeTransition>(
      find.descendant(
        of: find.byType(Skeleton),
        matching: find.byType(FadeTransition),
      ),
    );
    expect(fade.opacity.value, 1);
  });
}
