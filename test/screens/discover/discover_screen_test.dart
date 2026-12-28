import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/discover_providers.dart';
import 'package:konsou/app/discover_tab.dart';
import 'package:konsou/app/open_support.dart';
import 'package:konsou/app/quick_search_providers.dart';
import 'package:konsou/app/routes.dart';
import 'package:konsou/components/find_field.dart';
import 'package:konsou/components/solid_icon_button.dart';
import 'package:konsou/components/tab_key.dart';
import 'package:konsou/icons/app_icon.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/quick_search.dart';
import 'package:konsou/library/search_filter.dart';
import 'package:konsou/screens/discover/card_rows.dart';
import 'package:konsou/screens/discover/discover_screen.dart';
import 'package:konsou/screens/discover/for_you_tab.dart';
import 'package:konsou/screens/discover/found_card.dart';
import 'package:konsou/screens/discover/lead_title.dart';
import 'package:konsou/screens/discover/rank_row.dart';
import 'package:konsou/screens/discover/season_tab.dart';
import 'package:konsou/screens/discover/top_tab.dart';
import 'package:konsou/shell/app_rail.dart';
import 'package:konsou/shell/search_key.dart';

import '../../support/discover_rows.dart';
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

  // the page at [tab], its rows from [buildDiscoverLists] and [buildForYou]
  Future<PhoneApp> openTab(
    WidgetTester tester,
    DiscoverTab tab, {
    Size size = wide,
    double textScale = 1,
    ForYouState? forYou,
    Map<SearchSource, MalListState>? lists,
  }) async {
    final app = await pumpPhoneApp(
      tester,
      size: size,
      touch: size.shortestSide < 400,
      textScale: textScale,
      forYou: forYou ?? buildForYou(),
      lists: lists ?? buildDiscoverLists(),
    );
    app.container.read(discoverTabChoiceProvider.notifier).pick(tab);
    app.router.go(discoverPath);
    await tester.pumpAndSettle();
    return app;
  }

  testWidgets('the PC has four tabs and a phone three', (tester) async {
    for (final (size, count) in const [(wide, 4), (Size(360, 780), 3)]) {
      await openTab(tester, DiscoverTab.forYou, size: size);
      expect(find.byType(TabKey), findsNWidgets(count));
      // a phone's have an icon each
      expect(
        find.descendant(
          of: find.byType(TabKey),
          matching: find.byType(AppIcon),
        ),
        findsNWidgets(size == wide ? 0 : count),
      );
      expect(find.byType(ForYouTab), findsOneWidget);
      await tester.tap(find.text('Top 10'));
      await tester.pumpAndSettle();
      expect(find.byType(TopTab), findsOneWidget);
      expect(find.byType(RankRow), findsWidgets);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  for (final tab in DiscoverTab.values) {
    if (tab == DiscoverTab.search) continue;
    testWidgets('${tab.label} fits every size, with large text too', (
      tester,
    ) async {
      for (final size in const [
        Size(320, 568),
        Size(360, 780),
        Size(780, 360),
        Size(500, 500),
        wide,
        Size(1920, 1080),
      ]) {
        for (final scale in [1.0, 2.0]) {
          await openTab(tester, tab, size: size, textScale: scale);
          expect(tester.takeException(), isNull, reason: '$size at $scale');
          await tester.pumpWidget(const SizedBox.shrink());
        }
      }
    });
  }

  testWidgets('the chosen tab is in view with large text, opened on and '
      'picked', (tester) async {
    await openTab(
      tester,
      DiscoverTab.top,
      size: const Size(360, 780),
      textScale: 2,
    );
    Rect name(String label) =>
        tester.getRect(find.widgetWithText(TabKey, label));
    expect(name('Top 10').right, lessThanOrEqualTo(360));
    // cut off at the left
    expect(name('This season').left, lessThan(0));
    await tester.tapAt(name('This season').centerRight - const Offset(20, 0));
    await tester.pumpAndSettle();
    expect(find.byType(SeasonTab), findsOneWidget);
    expect(name('This season').left, greaterThanOrEqualTo(0));
  });

  testWidgets('three cards stand across a phone, seven across a window', (
    tester,
  ) async {
    for (final (size, across) in const [(Size(360, 780), 3), (wide, 7)]) {
      await openTab(tester, DiscoverTab.season, size: size);
      expect(
        find.descendant(
          of: find.byType(CardLine).first,
          matching: find.byType(FoundCard),
        ),
        findsNWidgets(across),
      );
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('the plus on a card puts the title on the list as Planned', (
    tester,
  ) async {
    final app = await openTab(tester, DiscoverTab.season);
    await tester.tap(
      find
          .descendant(
            of: find.byType(FoundCard).at(1),
            matching: find.byType(SolidIconButton),
          )
          .first,
    );
    await tester.pump();
    final titles =
        app.container.read(foundTitlesProvider.notifier) as FakeFoundTitles;
    expect(titles.added, [(firstDiscoverId + 1, EntryStatus.planned)]);
  });

  testWidgets('a title opens its page', (tester) async {
    final app = await openTab(tester, DiscoverTab.top);
    await tester.tap(find.text('Kino no Tabi: The Beautiful World'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      app.router.state.matchedLocation,
      buildTitlePath(firstDiscoverId + 1),
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Top 10 has ten rows, in two columns in a wide window', (
    tester,
  ) async {
    await openTab(tester, DiscoverTab.top, size: const Size(1280, 1000));
    expect(find.byType(RankRow), findsNWidgets(10));
    final first = tester.getTopLeft(find.byType(RankRow).first);
    final sixth = find.ancestor(
      of: find.text('6'),
      matching: find.byType(RankRow),
    );
    expect(tester.getTopLeft(sixth).dy, first.dy);
    expect(tester.getTopLeft(sixth).dx, greaterThan(first.dx));
  });

  testWidgets('Surprise me shows another title and moves nothing under it', (
    tester,
  ) async {
    // few enough that a repeat would come up
    final [after, ...] = buildForYou().shelves;
    final app = await openTab(
      tester,
      DiscoverTab.forYou,
      forYou: ForYouState(
        asking: false,
        knowsYou: true,
        shelves: [after.withRows(after.rows.take(2).toList())],
      ),
    );
    LeadTitle lead() => tester.widget(find.byType(LeadTitle));
    final height = tester.getSize(find.byType(LeadTitle)).height;
    for (var i = 0; i < 12; i++) {
      final before = lead().row!.malId;
      await tester.tap(find.text('Surprise me'));
      await tester.pumpAndSettle();
      expect(lead().row!.malId, isNot(before));
      expect(tester.getSize(find.byType(LeadTitle)).height, height);
    }
    final forYou = app.container.read(forYouProvider.notifier) as FakeForYou;
    expect(forYou.opened, 1);
  });

  testWidgets('a list that says nothing yet says what to do', (tester) async {
    await openTab(
      tester,
      DiscoverTab.forYou,
      forYou: ForYouState(asking: false, shelves: [buildForYou().shelves.last]),
    );
    expect(find.text('Nothing to go on yet'), findsOneWidget);
    expect(find.byType(LeadTitle), findsOneWidget);
  });

  testWidgets('with MAL out of reach each tab says so once', (tester) async {
    for (final tab in [
      DiscoverTab.forYou,
      DiscoverTab.season,
      DiscoverTab.top,
    ]) {
      await openTab(
        tester,
        tab,
        forYou: buildForYou(failed: true),
        lists: buildDiscoverLists(failed: true),
      );
      expect(find.text('Try again'), findsOneWidget, reason: tab.label);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  for (final (size, across) in const [
    (Size(500, 500), 1),
    (wide, 2),
    (Size(1920, 1080), 3),
  ]) {
    testWidgets('Search has $across across at ${size.width.round()} wide', (
      tester,
    ) async {
      final app = await pump(tester, size);
      app.container
          .read(discoverTabChoiceProvider.notifier)
          .pick(DiscoverTab.search);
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

    testWidgets('Search fits large text at ${size.width.round()} wide', (
      tester,
    ) async {
      final app = await pump(tester, size, textScale: 2);
      app.container
          .read(discoverTabChoiceProvider.notifier)
          .pick(DiscoverTab.search);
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
