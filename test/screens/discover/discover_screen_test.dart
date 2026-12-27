import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/shell/app_rail.dart';
import 'package:konsou/app/open_support.dart';
import 'package:konsou/app/quick_search_providers.dart';
import 'package:konsou/components/find_field.dart';
import 'package:konsou/library/quick_search.dart';
import 'package:konsou/screens/discover/discover_screen.dart';
import 'package:konsou/shell/search_key.dart';

import '../../support/phone_app.dart';

void main() {
  const wide = Size(1280, 800);
  final found = [
    for (var i = 10; i < 30; i++)
      QuickRow(malId: i, name: 'Title $i', line: 'TV, 2023'),
  ];

  Future<PhoneApp> pump(
    WidgetTester tester,
    Size size, {
    double textScale = 1,
  }) => pumpPhoneApp(
    tester,
    size: size,
    touch: size.shortestSide < 400,
    textScale: textScale,
    found: found,
  );

  for (final (size, across) in const [
    (Size(360, 780), 1),
    (Size(780, 360), 2),
    (Size(500, 500), 1),
    (wide, 2),
    (Size(1920, 1080), 3),
  ]) {
    testWidgets('$across across at ${size.width.round()} wide', (tester) async {
      final app = await pump(tester, size);
      app.router.go(discoverPath);
      await tester.pumpAndSettle();
      final top = tester.getTopLeft(find.text('Title 10')).dy;
      final beside = [
        for (final row in found)
          if (find.text(row.name).evaluate().isNotEmpty)
            if ((tester.getTopLeft(find.text(row.name)).dy - top).abs() < 1)
              row.name,
      ];
      expect(beside, hasLength(across));
      expect(tester.takeException(), isNull);
    });

    testWidgets('large text fits at ${size.width.round()} wide', (
      tester,
    ) async {
      final app = await pump(tester, size, textScale: 2);
      app.router.go(discoverPath);
      await tester.pumpAndSettle();
      expect(find.byType(DiscoverScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a phone has the search key in place of the field', (
    tester,
  ) async {
    final app = await pump(tester, const Size(360, 780));
    app.router.go(discoverPath);
    await tester.pumpAndSettle();
    expect(find.byType(FindField), findsNothing);
    await tester.tap(find.byType(SearchKey));
    await tester.pumpAndSettle();
    expect(app.container.read(quickSearchProvider).open, isTrue);
  });

  testWidgets('the last row of Quick search leads there with the words', (
    tester,
  ) async {
    final app = await pump(tester, wide);
    final search = app.container.read(quickSearchProvider.notifier);
    await search.open();
    search.setQuery('title');
    await tester.pumpAndSettle();
    final more = find.text('More in Discover');
    await tester.scrollUntilVisible(
      more,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(find.byType(DiscoverScreen), findsOneWidget);
    expect(app.container.read(quickSearchProvider).open, isFalse);
    expect(app.container.read(discoverSearchProvider).query, 'title');
    expect(
      find.descendant(
        of: find.byType(DiscoverScreen),
        matching: find.text('title'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Escape goes back from Support on the PC', (tester) async {
    final app = await pump(tester, wide);
    app.router.go(discoverPath);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Support').first);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    String place() => app.router.state.matchedLocation;
    expect(place(), supportPath);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(place(), discoverPath);
  });
}
