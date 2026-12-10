import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/arrive_in.dart';
import 'package:konsou/design/tokens.dart';

Widget host({required bool still, required Widget child}) => Directionality(
  textDirection: TextDirection.ltr,
  child: MediaQuery(
    data: MediaQueryData(disableAnimations: still),
    child: Center(child: child),
  ),
);

double opacity(WidgetTester tester) => tester
    .widget<FadeTransition>(
      find.descendant(
        of: find.byType(ArriveIn),
        matching: find.byType(FadeTransition),
      ),
    )
    .opacity
    .value;

void main() {
  testWidgets('a row that did not replace a skeleton just shows', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        still: false,
        child: const ArriveIn(arrive: false, order: 0, child: Text('row')),
      ),
    );
    expect(opacity(tester), 1);
  });

  testWidgets('an arriving row starts hidden and low, then lands', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        still: false,
        child: const ArriveIn(arrive: true, order: 2, child: Text('row')),
      ),
    );
    expect(opacity(tester), 0);
    final low = tester.getTopLeft(find.text('row')).dy;
    // the later rows wait their turn
    await tester.pump(Tokens.arriveStagger);
    expect(opacity(tester), 0);
    await tester.pump(Tokens.arriveStagger);
    await tester.pump(const Duration(seconds: 1));
    expect(opacity(tester), 1);
    expect(tester.getTopLeft(find.text('row')).dy, low - Tokens.arriveRise);
  });

  testWidgets('with animations off an arriving row just shows', (tester) async {
    await tester.pumpWidget(
      host(
        still: true,
        child: const ArriveIn(arrive: true, order: 0, child: Text('row')),
      ),
    );
    expect(opacity(tester), 1);
  });
}
