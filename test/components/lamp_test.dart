import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/lamp.dart';
import 'package:konsou/design/tokens.dart';

import '../support/pump_widget.dart';

void main() {
  testWidgets('a pulsing lamp keeps a ring going out of it', (tester) async {
    await pumpWidget(tester, const Lamp(lit: Tokens.live, pulse: true));
    await tester.pump(const Duration(milliseconds: 300));
    // the ring and the lamp
    expect(find.byType(DecoratedBox), findsNWidgets(2));
    expect(tester.hasRunningAnimations, isTrue);
  });

  testWidgets('with less motion asked for it stays lit and still', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Lamp(lit: Tokens.live, pulse: true),
        ),
      ),
    );
    expect(find.byType(DecoratedBox), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a lamp that is off never pulses', (tester) async {
    await pumpWidget(tester, const Lamp(pulse: true));
    expect(tester.hasRunningAnimations, isFalse);
  });
}
