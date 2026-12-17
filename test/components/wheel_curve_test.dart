import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/wheel_curve.dart';

void main() {
  test('a segment runs 0.2 s up to 120 px and 0.1 s from 480 px', () {
    expect(getWheelSegmentSeconds(100), closeTo(0.2, 1e-9));
    expect(getWheelSegmentSeconds(120), closeTo(0.2, 1e-9));
    expect(getWheelSegmentSeconds(300), closeTo(0.15, 1e-9));
    expect(getWheelSegmentSeconds(480), closeTo(0.1, 1e-9));
    expect(getWheelSegmentSeconds(-2000), closeTo(0.1, 1e-9));
  });

  test('it eases in and out from start to target', () {
    final curve = WheelCurve(from: 0, to: 100);
    expect(curve.valueAt(0), 0);
    expect(curve.valueAt(0.1), closeTo(50, 0.5));
    expect(curve.valueAt(0.02), lessThan(5));
    expect(curve.valueAt(0.2), 100);
    expect(curve.velocityAt(0), closeTo(0, 1e-6));
  });

  test('a retarget keeps the place and the speed it had', () {
    final curve = WheelCurve(from: 0, to: 100);
    const t = 0.08;
    final place = curve.valueAt(t);
    final speed = curve.velocityAt(t);
    curve.retarget(t, 200);
    expect(curve.valueAt(t), closeTo(place, 1e-6));
    expect(curve.velocityAt(t), closeTo(speed, speed * 0.01));
    expect(curve.target, 200);
    expect(curve.valueAt(curve.end), 200);
  });

  test('a retarget the other way turns back without a jump', () {
    final curve = WheelCurve(from: 0, to: 100);
    final place = curve.valueAt(0.1);
    curve.retarget(0.1, 0);
    expect(curve.valueAt(0.1), closeTo(place, 1e-6));
    expect(curve.valueAt(curve.end), 0);
  });

  test('a fast run that needs only a little more never passes it', () {
    final curve = WheelCurve(from: 0, to: 100);
    curve.retarget(0.15, 101);
    var last = curve.valueAt(0.15);
    for (var t = 0.15; t <= curve.end; t += 0.001) {
      final place = curve.valueAt(t);
      expect(place, greaterThanOrEqualTo(last - 1e-9));
      expect(place, lessThanOrEqualTo(101 + 1e-9));
      last = place;
    }
    expect(curve.end - 0.15, lessThan(getWheelSegmentSeconds(16)));
  });

  test('the same target again changes nothing', () {
    final curve = WheelCurve(from: 0, to: 100);
    final end = curve.end;
    curve.retarget(0.05, 100);
    expect(curve.end, end);
  });
}
