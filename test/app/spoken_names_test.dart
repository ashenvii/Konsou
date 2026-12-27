import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/shell/app_rail.dart';
import 'package:konsou/app/open_support.dart';
import 'package:konsou/app/detail_providers.dart';
import 'package:konsou/app/discover_tab.dart';
import 'package:konsou/app/quick_search_providers.dart';
import 'package:konsou/app/routes.dart';
import 'package:konsou/gallery/detail_parts_section.dart';
import 'package:konsou/gallery/library_rows_section.dart';
import 'package:konsou/library/quick_search.dart';

import '../support/detail_app.dart';
import '../support/discover_rows.dart';
import '../support/phone_app.dart';

typedef _Act = Future<void> Function(WidgetTester tester, PhoneApp app);

/// Everything that can be tapped has a name for a screen reader.
void main() {
  const row = QuickRow(malId: 2, name: 'Sousou no Frieren', line: 'TV, 2023');

  Future<PhoneApp> pump(
    WidgetTester tester, {
    required bool touch,
    String layout = 'grid',
    bool empty = false,
  }) => pumpPhoneApp(
    tester,
    size: touch ? const Size(360, 780) : const Size(1280, 800),
    touch: touch,
    rows: empty ? const [] : sampleRows,
    recent: const [row],
    found: const [row],
    forYou: buildForYou(),
    lists: buildDiscoverLists(),
    titlePages: buildDetailOverrides(
      page: DetailPageData(details: frierenDetails(), entry: frierenEntry),
      order: sampleWatchOrder,
      recommended: sampleRecommended,
    ),
    saved: {'library.layout': layout},
  );

  Future<void> check(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    // what still moves or waits on the page ends with it
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  }

  for (final touch in [true, false]) {
    final where = touch ? 'a phone' : 'the PC';
    for (final layout in ['grid', 'wide', 'list']) {
      testWidgets('the Library as $layout on $where', (tester) async {
        await pump(tester, touch: touch, layout: layout);
        await check(tester);
      });
    }

    testWidgets('an empty Library on $where', (tester) async {
      await pump(tester, touch: touch, empty: true);
      await check(tester);
    });

    final screens = <String, _Act>{
      for (final tab in DiscoverTab.values)
        if (tab != DiscoverTab.search || !touch)
          'Discover, ${tab.label}': (tester, app) async {
            app.container.read(discoverTabChoiceProvider.notifier).pick(tab);
            app.router.go(discoverPath);
          },
      'Settings': (tester, app) async => app.router.go(settingsPath),
      'Support': (tester, app) async => unawaited(app.router.push(supportPath)),
      'a title': (tester, app) async =>
          unawaited(app.router.push(buildTitlePath(frierenId))),
      'Quick search': (tester, app) =>
          app.container.read(quickSearchProvider.notifier).open(),
      if (touch)
        'the menu': (tester, app) =>
            tester.tap(find.bySemanticsLabel('Menu').first),
    };
    for (final MapEntry(key: name, value: act) in screens.entries) {
      testWidgets('$name on $where', (tester) async {
        final app = await pump(tester, touch: touch);
        await act(tester, app);
        await check(tester);
      });
    }
  }

  testWidgets('a card and a row are said once, with where you are', (
    tester,
  ) async {
    for (final layout in ['grid', 'wide', 'list']) {
      await pump(tester, touch: true, layout: layout);
      expect(
        find.semantics.byLabel(
          RegExp(r'^A name that goes on .*, On hold, 6 of 24 episodes$'),
        ),
        findsOne,
        reason: layout,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
}
