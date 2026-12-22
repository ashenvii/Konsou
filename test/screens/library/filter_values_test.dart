import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/toggle_chip.dart';
import 'package:konsou/screens/library/filter_values.dart';

import '../../support/pump_widget.dart';

void main() {
  testWidgets('a chip keeps its width as its count changes', (tester) async {
    Future<double> widthAt(int count) async {
      await pumpWidget(
        tester,
        SizedBox(
          width: 320,
          child: FilterValues(
            values: [(value: 'TV', count: count)],
            picked: const {},
            most: 100,
            onToggle: (_) {},
          ),
        ),
      );
      return tester.getSize(find.byType(ToggleChip)).width;
    }

    expect(await widthAt(9), await widthAt(100));
  });
}
