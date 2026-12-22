import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/key_count.dart';
import 'package:konsou/design/tokens.dart';

import '../support/pump_widget.dart';

void main() {
  testWidgets('is 16 tall, at least 16 wide, and teal', (tester) async {
    await pumpWidget(tester, const KeyCount(5));
    final size = tester.getSize(find.byType(KeyCount));
    // Tests draw text with a fixed-width test font, so only the floor is exact.
    expect(size.width, greaterThanOrEqualTo(Tokens.keyCountSize));
    expect(size.height, Tokens.keyCountSize);
    expect(fillOf(tester, find.byType(KeyCount)), Tokens.popFill);
    expect(find.text('5'), findsOneWidget);
  });

  testWidgets('wider numbers grow sideways only', (tester) async {
    await pumpWidget(tester, const KeyCount(42));
    final size = tester.getSize(find.byType(KeyCount));
    expect(size.width, greaterThanOrEqualTo(Tokens.keyCountSize));
    expect(size.height, Tokens.keyCountSize);
  });

  testWidgets('a big count shows in full', (tester) async {
    await pumpWidget(tester, const KeyCount(6481));
    expect(find.text('6481'), findsOneWidget);
  });
}
