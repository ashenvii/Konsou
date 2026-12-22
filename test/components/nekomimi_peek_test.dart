import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/nekomimi_peek.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/icons/app_icon.dart';

import '../support/pump_widget.dart';

void main() {
  Widget peek({required bool up}) => NekomimiPeek(
    up: up,
    child: const SizedBox(key: Key('key'), width: 90, height: 36),
  );

  testWidgets('it looks over the key at its own size, in its own colours', (
    tester,
  ) async {
    await pumpWidget(tester, peek(up: true));
    final cat = find.byType(AppIcon);
    expect(tester.getSize(cat).width, Tokens.peekSize);
    expect(tester.widget<AppIcon>(cat).color, Tokens.live);
    final key = tester.getRect(find.byKey(const Key('key')));
    expect(tester.getCenter(cat).dx, closeTo(key.center.dx, 0.01));
    expect(
      tester.getTopLeft(cat).dy,
      closeTo(key.top - Tokens.peekHeight, 0.01),
    );
  });

  testWidgets('it ducks when another is chosen, and nothing runs after', (
    tester,
  ) async {
    await pumpWidget(tester, peek(up: true));
    await pumpWidget(tester, peek(up: false));
    await tester.pumpAndSettle();
    expect(find.byType(AppIcon), findsNothing);
    expect(tester.binding.transientCallbackCount, 0);
  });
}
