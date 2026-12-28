import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/lamp.dart';
import 'package:konsou/design/tokens.dart';

import '../support/pump_widget.dart';

class _Counter extends CustomPainter {
  const _Counter(this.onPaint);

  final VoidCallback onPaint;

  @override
  void paint(Canvas canvas, Size size) => onPaint();

  @override
  bool shouldRepaint(_Counter old) => false;
}

void main() {
  testWidgets('a pulsing lamp keeps a ring going out of it', (tester) async {
    await pumpWidget(tester, Lamp(lit: Tokens.live, pulse: true));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(DecoratedBox), findsOneWidget);
    expect(tester.renderObject(find.byType(Lamp)), paints..circle());
    expect(tester.hasRunningAnimations, isTrue);
  });

  // the page under it was laid out and painted on every frame
  testWidgets('the ring draws nothing but itself', (tester) async {
    var painted = 0;
    await pumpWidget(
      tester,
      CustomPaint(
        painter: _Counter(() => painted++),
        child: Lamp(lit: Tokens.live, pulse: true),
      ),
    );
    final before = painted;
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(painted, before);
  });

  testWidgets('with less motion asked for it stays lit and still', (
    tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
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
