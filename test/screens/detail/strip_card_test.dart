import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/components/count_display.dart';
import 'package:konsou/gallery/detail_parts_section.dart';
import 'package:konsou/screens/detail/recommendations_part.dart';
import 'package:konsou/screens/detail/strip_card.dart';

import '../../support/pump_widget.dart';
import '../../support/render_png.dart';
import '../../support/test_services.dart';

Future<void> _pumpStrip(
  WidgetTester tester,
  ProviderContainer container,
) async {
  await loadAppFonts();
  await pumpInWindow(
    tester,
    container,
    const Size(1000, 900),
    RecommendationsPart(titles: sampleRecommended, onOpen: (_) {}),
  );
}

void main() {
  group('recommendations', () {
    testWidgets('on the list: its state; off it: how many recommend it', (
      tester,
    ) async {
      await _pumpStrip(
        tester,
        ProviderContainer.test(
          overrides: [coverStoreProvider.overrideWithValue(null)],
        ),
      );
      expect(find.byType(StripCard), findsNWidgets(3));
      expect(find.text('Completed'), findsOneWidget);
      expect(find.text('96 users'), findsOneWidget);
      expect(
        tester
            .widgetList<CountDisplay>(find.byType(CountDisplay))
            .map((display) => (display.done, display.total)),
        [('11', '11'), ('8', '24'), (null, '24')],
      );
      expect(find.text('8.36'), findsOneWidget);
    });

    testWidgets('the saved copy shows while the map has not read the saved '
        'entries', (tester) async {
      await _pumpStrip(tester, await openUnreadMap(tester));

      // the title on the list, as saved
      expect(find.text('Completed'), findsOneWidget);
    });
  });
}
