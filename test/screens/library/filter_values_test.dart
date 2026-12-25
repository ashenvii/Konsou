import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/check_row.dart';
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

  testWidgets('a count of thousands has its comma, on a chip and in a list', (
    tester,
  ) async {
    await pumpWidget(
      tester,
      SizedBox(
        width: 320,
        child: Column(
          children: [
            FilterValues(
              values: const [(value: 'TV', count: 5000)],
              picked: const {},
              most: 5000,
              onToggle: (_) {},
            ),
            CheckRow(
              label: 'Drama',
              count: 1200,
              checked: false,
              onPressed: () {},
            ),
          ],
        ),
      ),
    );
    expect(find.text('5,000'), findsOneWidget);
    expect(find.text('1,200'), findsOneWidget);
  });
}
