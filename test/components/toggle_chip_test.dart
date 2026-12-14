import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/toggle_chip.dart';
import 'package:konsou/design/tokens.dart';

import '../support/pump_widget.dart';

void main() {
  testWidgets('a chip is a full control height, on or off', (tester) async {
    for (final on in [false, true]) {
      await pumpWidget(
        tester,
        ToggleChip(label: 'Year', on: on, onPressed: () {}),
      );
      expect(
        tester.getSize(find.byType(ToggleChip)).height,
        Tokens.controlHeight,
      );
    }
  });
}
