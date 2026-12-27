import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/app_scroll_behavior.dart';
import 'package:konsou/components/touch_target.dart';

import '../support/pump_widget.dart';

void main() {
  setUp(() => TouchTarget.debugForce = true);
  tearDown(() => TouchTarget.debugForce = null);

  FixedScrollMetrics at(double pixels, {double end = 10000}) =>
      FixedScrollMetrics(
        minScrollExtent: 0,
        maxScrollExtent: end,
        pixels: pixels,
        viewportDimension: 700,
        axisDirection: AxisDirection.down,
        devicePixelRatio: 2,
      );

  Simulation fling(ScrollMetrics from, double velocity) =>
      AppScrollBehavior.bounce.createBallisticSimulation(from, velocity)!;

  test('a small flick goes a short way', () {
    expect(fling(at(0), 500).x(10), closeTo(58, 1));
    TouchTarget.debugForce = false;
    expect(fling(at(0), 500).x(10), closeTo(249, 1));
  });

  test("a fling that stays inside is Android's own", () {
    for (final velocity in [120.0, 900.0, 4000.0, -3000.0]) {
      final from = at(5000);
      final ours = fling(from, velocity);
      final android = const ClampingScrollPhysics().createBallisticSimulation(
        from,
        velocity,
      )!;
      for (var time = 0.0; time < 3; time += 0.016) {
        expect(ours.x(time), android.x(time));
        expect(ours.dx(time), android.dx(time));
        expect(ours.isDone(time), android.isDone(time));
      }
    }
  });

  for (final (name, from, velocity, end) in [
    ('foot', 200.0, 4000.0, 700.0),
    // faster there than the iPhone's bounce takes over
    ('foot, fast', 690.0, 8000.0, 700.0),
    ('top', 500.0, -4000.0, 0.0),
    ('end it stands on', 700.0, 900.0, 700.0),
  ]) {
    test('a fling to the $name bounces with no jump', () {
      final way = velocity.sign;
      final run = fling(at(from, end: 700), velocity);
      final android = ClampingScrollSimulation(
        position: from,
        velocity: velocity,
      );
      const step = 0.0001;
      var time = 0.0;
      var furthest = 0.0;
      // it lands the last half pixel at once
      while (!run.isDone(time + step)) {
        final place = run.x(time);
        if ((end - place) * way > 0 && furthest == 0) {
          // Android's curve all the way to the end
          expect(place, closeTo(android.x(time), 1e-6));
        }
        furthest = furthest > (place - end) * way
            ? furthest
            : (place - end) * way;
        expect(
          (run.x(time + step) - place).abs(),
          lessThanOrEqualTo(velocity.abs() * step * 1.01),
          reason: 'place at $time',
        );
        // the bounce brakes hardest as it starts, at about 31 times its speed
        // a second
        // and takes over no more speed than Flutter's own
        const most = BouncingScrollSimulation.maxSpringTransferVelocity;
        final capped = run.dx(time).abs() > most && place != from;
        if (!capped) {
          expect(
            (run.dx(time + step) - run.dx(time)).abs(),
            lessThan(velocity.abs() * step * 40),
            reason: 'speed at $time',
          );
        }
        time += step;
      }
      expect(furthest, inInclusiveRange(5, 130));
      expect(run.x(time), closeTo(end, 0.51));
    });
  }

  test('a drag starts and a fling counts as on Android', () {
    final physics = AppScrollBehavior.bounce;
    const android = ClampingScrollPhysics();
    expect(physics.minFlingVelocity, android.minFlingVelocity);
    expect(physics.maxFlingVelocity, android.maxFlingVelocity);
    expect(physics.dragStartDistanceMotionThreshold, isNull);
    expect(physics.carriedMomentum(3000), 0);
  });

  test('past an end it is the bounce it always was', () {
    final past = at(-80);
    for (final velocity in [0.0, -900.0, 900.0]) {
      final ours = fling(past, velocity);
      final bounce = const BouncingScrollPhysics().createBallisticSimulation(
        past,
        velocity,
      )!;
      for (var time = 0.0; time < 1; time += 0.05) {
        expect(ours.x(time), bounce.x(time));
      }
    }
    expect(
      AppScrollBehavior.bounce.applyPhysicsToUserOffset(past, 20),
      const BouncingScrollPhysics().applyPhysicsToUserOffset(past, 20),
    );
  });

  testWidgets('a pull past the top goes under 0 and comes back', (
    tester,
  ) async {
    await pumpWidget(
      tester,
      SizedBox(
        width: 300,
        height: 400,
        child: ScrollConfiguration(
          behavior: const AppScrollBehavior(),
          child: ListView.builder(
            itemCount: 50,
            itemBuilder: (_, row) => SizedBox(height: 40, child: Text('$row')),
          ),
        ),
      ),
    );
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position;
    final finger = await tester.startGesture(const Offset(100, 100));
    await finger.moveBy(const Offset(0, 120));
    await tester.pump();
    expect(position.pixels, lessThan(-20));
    await finger.up();
    await tester.pumpAndSettle();
    expect(position.pixels, 0);
  });
}
