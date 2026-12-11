import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/components/count_display.dart';
import 'package:konsou/gallery/detail_parts_section.dart';
import 'package:konsou/screens/detail/recommendations_part.dart';
import 'package:konsou/screens/detail/strip_card.dart';

import '../../support/render_png.dart';

const _width = 168.0;

Future<void> pump(WidgetTester tester, Widget child) async {
  await loadAppFonts();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [coverStoreProvider.overrideWithValue(null)],
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(1000, 900)),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: _width, child: child),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('recommendations', () {
    testWidgets('on the list: its state; off it: how many recommend it', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1000, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await loadAppFonts();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [coverStoreProvider.overrideWithValue(null)],
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: MediaQuery(
              data: const MediaQueryData(size: Size(1000, 900)),
              child: RecommendationsPart(
                titles: sampleRecommended,
                onOpen: (_) {},
              ),
            ),
          ),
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
  });
}
