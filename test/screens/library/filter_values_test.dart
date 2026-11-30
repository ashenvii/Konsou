import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/app_menu.dart';
import 'package:konsou/library/library_filter.dart';
import 'package:konsou/screens/library/filter_values.dart';

void main() {
  testWidgets('a long list keeps most first under the picked values', (
    tester,
  ) async {
    // more than the 32 a sort can take before it stops keeping ties in order
    final values = [
      for (var i = 0; i < 40; i++) (value: 'Genre $i', count: 40 - i),
    ];
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(400, 2000)),
          child: Overlay(
            initialEntries: [
              OverlayEntry(
                builder: (context) => SingleChildScrollView(
                  child: FilterValues(
                    field: FilterField.genre,
                    values: values,
                    picked: const {'Genre 20'},
                    onToggle: (_) {},
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final shown = tester.widget<AppMenu>(find.byType(AppMenu)).entries;
    expect(shown.map((entry) => entry.label), [
      'Genre 20',
      for (var i = 0; i < 40; i++)
        if (i != 20) 'Genre $i',
    ]);
  });
}
