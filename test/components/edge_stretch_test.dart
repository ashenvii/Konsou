import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/edge_stretch.dart';

void main() {
  test('a push stretches a fifth as far at first, and never past a tenth of '
      'the list', () {
    expect(stretchFor(1, 600), closeTo(0.2, 0.01));
    expect(stretchFor(100000, 600), lessThanOrEqualTo(60));
    expect(stretchFor(300, 600), greaterThan(stretchFor(200, 600)));
    expect(forceFor(stretchFor(150, 600), 600), closeTo(150, 0.01));
  });

  test('each notch gives less than the last', () {
    final first = stretchFor(100, 600);
    final second = stretchFor(200, 600) - first;
    expect(second, lessThan(first));
  });

  test('a notch pushes out, then it eases back within 0.3 s', () {
    final edge = EdgeStretch(extent: 600)..push(0, 100);
    edge.settle(0.1);
    expect(edge.valueAt(0.1), greaterThan(0));
    edge.settle(0.25);
    final out = edge.valueAt(0.2);
    expect(out, closeTo(stretchFor(100, 600), 0.01));
    // it eases back all the way, a little less each frame
    var last = out;
    for (var t = 0.21; t < 0.5; t += 0.016) {
      final now = edge.valueAt(t);
      expect(now, lessThanOrEqualTo(last));
      last = now;
    }
    expect(edge.valueAt(0.35), inExclusiveRange(0, out));
    expect(edge.valueAt(0.2 + 0.3), 0);
    expect(edge.isDoneAt(0.2 + 0.3), isTrue);
  });

  test('a fast glide throws it out by the root of its speed, at most a '
      'tenth of the list', () {
    final slow = EdgeStretch(extent: 600)..throwOut(0, 100);
    slow.settle(0.2);
    expect(slow.valueAt(0.2), lessThanOrEqualTo(0));
    final fast = EdgeStretch(extent: 600)..throwOut(0, 4000);
    // the root of 4 px a millisecond, times 35, is 70: held to 60
    expect(fast.valueAt(0.15), closeTo(60, 0.01));
  });
}
