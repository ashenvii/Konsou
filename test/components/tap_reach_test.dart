import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/tap_reach.dart';
import 'package:konsou/components/touch_target.dart';

import '../support/pump_widget.dart';

void main() {
  tearDown(() => TouchTarget.debugForce = null);

  // a 150 by 100 card with a 20 square key 8 from the left and the foot, and
  // one 8 from the right
  Future<List<String>> tapAt(WidgetTester tester, Offset at) async {
    final hits = <String>[];
    Widget key(String name) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => hits.add(name),
      child: const SizedBox.square(dimension: 20),
    );
    await pumpWidget(
      tester,
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => hits.add('card'),
        child: TapReach(
          fromFoot: 18,
          start: 18,
          end: 18,
          child: SizedBox(
            width: 150,
            height: 100,
            child: Stack(
              children: [
                Positioned(left: 8, bottom: 8, child: key('start')),
                Positioned(right: 8, bottom: 8, child: key('end')),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tapAt(tester.getTopLeft(find.byType(TapReach)) + at);
    return hits;
  }

  testWidgets('a finger near a small key hits it', (tester) async {
    TouchTarget.debugForce = true;
    expect(await tapAt(tester, const Offset(45, 55)), ['start']);
    expect(await tapAt(tester, const Offset(104, 97)), ['end']);
  });

  testWidgets('further off it is the card', (tester) async {
    TouchTarget.debugForce = true;
    expect(await tapAt(tester, const Offset(75, 80)), ['card']);
    expect(await tapAt(tester, const Offset(20, 45)), ['card']);
  });

  testWidgets('a mouse has to be on the key', (tester) async {
    TouchTarget.debugForce = false;
    expect(await tapAt(tester, const Offset(45, 55)), ['card']);
    expect(await tapAt(tester, const Offset(18, 82)), ['start']);
  });
}
