import 'dart:async';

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

  group('what another device changed', () {
    late StreamController<Set<String>> news;

    Future<ScrollPosition> open(WidgetTester tester) async {
      news = StreamController.broadcast();
      addTearDown(news.close);
      await pumpLibraryScreen(
        tester,
        [
          for (var i = 10; i < 99; i++)
            listedRow('$i', 'watching', name: 'Title $i', addedAt: 100 - i),
        ],
        FakeEdits(),
        news: news.stream,
      );
      await libraryContainer(tester)
          .read(libraryLayoutChoiceProvider.notifier)
          .select(LibraryLayout.list);
      await tester.pumpAndSettle();
      return Scrollable.of(tester.element(find.text('Title 10'))).position;
    }

    Future<void> tell(WidgetTester tester, Set<String> ids) async {
      news.add(ids);
      for (var i = 0; i < 4; i++) {
        await tester.pump();
      }
    }

    testWidgets('lights where it is in view, then fades', (tester) async {
      await open(tester);
      await tell(tester, {'11'});
      expect(readLight(tester, 'Title 11'), 1);
      expect(readLight(tester, 'Title 12'), isNull);
      await tester.pump(Timings.rowLitHold);
      await tester.pump();
      expect(readLight(tester, 'Title 11'), 0);
      await tester.pumpAndSettle();
    });

    testWidgets('waits out of view, moves nothing, and lights once when it is '
        'scrolled to', (tester) async {
      final page = await open(tester);
      await tell(tester, {'50'});
      await tester.pump(Timings.rowLitHold * 3);
      expect(page.pixels, 0);
      // its top edge is in the view, and it is still not seen
      final foot = tester.getRect(find.byType(Scrollable).last).bottom;
      while (find.text('Title 50').evaluate().isEmpty) {
        page.jumpTo(page.pixels + 20);
        await tester.pump();
        await tester.pump();
      }
      expect(tester.getRect(litRow('Title 50')).center.dy, greaterThan(foot));
      expect(readLight(tester, 'Title 50'), isNull);
      page.jumpTo(page.pixels + page.viewportDimension);
      await tester.pump();
      await tester.pump();
      expect(readLight(tester, 'Title 50'), 1);
      await tester.pump(Timings.rowLitHold);
      await tester.pumpAndSettle();
      page.jumpTo(0);
      await tester.pumpAndSettle();
      page.jumpTo(page.maxScrollExtent / 2);
      await tester.pump();
      await tester.pump();
      expect(readLight(tester, 'Title 50'), isNull);
    });

    testWidgets('lights nothing when a whole list came in', (tester) async {
      await open(tester);
      await tell(tester, {for (var i = 10; i < 60; i++) '$i'});
      expect(readLight(tester, 'Title 11'), isNull);
    });
  });
}
