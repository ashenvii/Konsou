import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/app_switch.dart';
import 'package:konsou/design/tokens.dart';

import '../support/pump_widget.dart';

void main() {
  Color track(WidgetTester tester) {
    final box = tester.widget<Container>(
      find.descendant(
        of: find.byType(AppSwitch),
        matching: find.byType(Container),
      ),
    );
    return (box.decoration! as BoxDecoration).color!;
  }

  double knob(WidgetTester tester) => tester
      .getTopLeft(
        find.byWidgetPredicate(
          (widget) => widget is SizedBox && widget.width == Tokens.switchKnob,
        ),
      )
      .dx;

  testWidgets('is live green with the knob at the far end when on', (
    tester,
  ) async {
    await pumpWidget(tester, const AppSwitch(on: false));
    expect(track(tester), Tokens.wellFill);
    final off = knob(tester);

    await pumpWidget(tester, const AppSwitch(on: true));
    await tester.pumpAndSettle();
    expect(track(tester), Tokens.live);
    expect(
      knob(tester) - off,
      moreOrLessEquals(Tokens.switchWidth - Tokens.switchKnob - 2 * off),
    );
  });
}
