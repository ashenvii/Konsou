import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/components/open_layer.dart';
import 'package:konsou/design/timings.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/library/library_view.dart';
import 'package:konsou/screens/library/library_top.dart';
import 'package:konsou/screens/library/lit_row.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/library_screen_app.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Finder litRow(String name) =>
      find.ancestor(of: find.text(name), matching: find.byType(LitRow));

  // null for a row whose light was never built
  double? readLight(WidgetTester tester, String name) {
    final light = find.descendant(
      of: litRow(name),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is AnimatedOpacity && widget.duration == Tokens.litFade ||
            widget is AnimatedOpacity && widget.duration == Duration.zero,
      ),
    );
    return light.evaluate().isEmpty
        ? null
        : tester.widget<AnimatedOpacity>(light.first).opacity;
  }

  for (final layout in LibraryLayout.values) {
    for (final by in [SortBy.name, SortBy.recent]) {
      testWidgets('a changed title far down is scrolled to and lit, then '
          'fades, in $layout by $by', (tester) async {
        await pumpLibraryScreen(tester, [
          for (var i = 10; i < 99; i++)
            listedRow('$i', 'watching', name: 'Title $i', addedAt: 100 - i),
        ], FakeEdits());
        final container = libraryContainer(tester);
        await container
            .read(libraryLayoutChoiceProvider.notifier)
            .select(layout);
        // the list starts by Recent, and picking it again would flip it
        if (by != SortBy.recent) {
          await container.read(librarySortChoiceProvider.notifier).pickSort(by);
        }
        await tester.pumpAndSettle();
        expect(find.text('Title 80'), findsNothing);

        container.read(libraryLitProvider.notifier).light(['80']);
        await tester.pump();
        await tester.pump();
        await tester.pump(Tokens.motionSlide);
        await tester.pump();

        final place = tester.getRect(litRow('Title 80'));
        expect(place.top, greaterThan(LibraryTop.height(list: false, line: 0)));
        expect(place.bottom, lessThanOrEqualTo(800));
        expect(readLight(tester, 'Title 80'), 1);
        expect(readLight(tester, 'Title 81'), isNull);

        await tester.pump(Timings.rowLitHold);
        await tester.pump();
        expect(readLight(tester, 'Title 80'), 0);
        await tester.pumpAndSettle();
      });
    }
  }

  testWidgets('a title no row holds moves nothing', (tester) async {
    await pumpLibraryScreen(tester, [
      for (var i = 10; i < 99; i++)
        listedRow('$i', 'watching', name: 'Title $i', addedAt: 100 - i),
    ], FakeEdits());
    libraryContainer(tester).read(libraryLitProvider.notifier).light(['gone']);
    await tester.pump();
    await tester.pump(Tokens.motionSlide);
    expect(find.text('Title 10'), findsOneWidget);
    await tester.pump(Timings.rowLitHold);
  });

  testWidgets('with something open over the page the row is lit where it is', (
    tester,
  ) async {
    await pumpLibraryScreen(tester, [
      for (var i = 10; i < 99; i++)
        listedRow('$i', 'watching', name: 'Title $i', addedAt: 100 - i),
    ], FakeEdits());
    final open = OverlayEntry(
      builder: (_) => const OpenLayer(child: SizedBox.shrink()),
    );
    Overlay.of(tester.element(find.text('Title 10'))).insert(open);
    await tester.pump();
    libraryContainer(tester).read(libraryLitProvider.notifier).light(['80']);
    await tester.pump();
    await tester.pump(Tokens.motionSlide);
    expect(find.text('Title 10'), findsOneWidget);
    await tester.pump(Timings.rowLitHold);
    open.remove();
    await tester.pump();
  });
}
