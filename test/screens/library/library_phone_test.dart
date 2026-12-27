import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/components/find_field.dart';
import 'package:konsou/components/page_dim.dart';
import 'package:konsou/components/page_frame.dart';
import 'package:konsou/components/panel_frame.dart';
import 'package:konsou/components/panel_head.dart';
import 'package:konsou/components/skeleton.dart';
import 'package:konsou/components/text_action.dart';
import 'package:konsou/components/touch_target.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/library/library_display.dart';
import 'package:konsou/library/library_filter.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/screens/library/filters_on_line.dart';
import 'package:konsou/screens/library/grid_layout.dart';
import 'package:konsou/screens/library/library_display_key.dart';
import 'package:konsou/screens/library/library_filter_key.dart';
import 'package:konsou/screens/library/library_filters.dart';
import 'package:konsou/screens/library/library_grid_card.dart';
import 'package:konsou/screens/library/library_list_row.dart';
import 'package:konsou/screens/library/library_captions.dart';
import 'package:konsou/screens/library/library_sort_key.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/library_screen_app.dart';

const _up = Size(360, 740);
const _side = Size(740, 330);

void main() {
  setUp(() => TouchTarget.debugForce = true);
  tearDown(() => TouchTarget.debugForce = null);

  final rows = [
    listedRow('one', 'watching', score: 8),
    listedRow('two', 'completed', score: 10),
    listedRow('three', 'plan_to_watch'),
  ];

  Future<void> pump(
    WidgetTester tester,
    Size size, {
    String layout = 'grid',
    Map<String, Object> saved = const {},
    List<LibraryRow>? of,
  }) async {
    SharedPreferences.setMockInitialValues({
      'library.layout': layout,
      ...saved,
    });
    await pumpLibraryShot(tester, rows: Future.value(of ?? rows), size: size);
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
  }

  for (final (name, type) in [
    ('Sort', LibrarySortKey),
    ('Display', LibraryDisplayKey),
  ]) {
    testWidgets('$name is a sheet along the foot of an upright phone', (
      tester,
    ) async {
      await pump(tester, _up);
      await tester.tap(find.byType(type));
      await settle(tester);
      final sheet = tester.getRect(find.byType(PanelFrame));
      expect(sheet.left, 0);
      expect(sheet.right, _up.width);
      expect(sheet.bottom, _up.height);
      // a tap on the dimmed page closes it
      expect(find.byType(PageDim), findsOneWidget);
      await tester.tapAt(const Offset(180, 90));
      await settle(tester);
      expect(find.byType(PanelFrame), findsNothing);
    });
  }

  testWidgets('a pick in the Display sheet shows in it at once', (
    tester,
  ) async {
    await pump(tester, _up);
    await tester.tap(find.byType(LibraryDisplayKey));
    await settle(tester);
    await tester.tap(find.text('List'));
    await settle(tester);
    expect(find.text('Row height'), findsOneWidget);
    expect(find.byType(LibraryListRow), findsNWidgets(3));
  });

  testWidgets('on its side the filters stand beside the page', (tester) async {
    await pump(tester, _side);
    await tester.tap(find.byType(LibraryFilterKey));
    await settle(tester);
    expect(find.byType(PageDim), findsNothing);
    final filters = tester.getRect(find.byType(LibraryFilters));
    expect(filters.right, _side.width);
    expect(filters.left, closeTo(_side.width - Tokens.filterPanelWidth, 2));
  });

  testWidgets('a row on what you watch ends in plus, the rest in the dots', (
    tester,
  ) async {
    await pump(tester, _up, layout: 'list');
    expect(find.bySemanticsLabel('One episode more'), findsOneWidget);
    expect(find.bySemanticsLabel('More'), findsNWidgets(2));
    expect(find.byType(LibraryCaptions), findsNothing);
  });

  testWidgets('a row keeps the count and your score, and leaves out whole '
      'what has no room', (tester) async {
    await pump(tester, const Size(320, 740), layout: 'list');
    final row = find.ancestor(
      of: find.text('Title two'),
      matching: find.byType(LibraryListRow),
    );
    Rect part(String text) => tester.getRect(
      find.descendant(
        of: row,
        matching: find.textContaining(text, findRichText: true),
      ),
    );
    final words = part('Completed');
    final yours = part('10');
    final type = part('TV');
    expect(yours.left, greaterThanOrEqualTo(words.right));
    expect(yours.top, closeTo(words.top, 2));
    expect(type.top, greaterThan(words.top + Tokens.text1));
  });

  testWidgets('no width across breaks a card', (tester) async {
    for (final across in [2, 3, 4, 8]) {
      await pump(
        tester,
        _up,
        saved: {'library.grid.perRow': across, 'library.grid.auto': false},
        of: [listedRow('s', 'watching', score: 10, seasons: 3), ...rows],
      );
      expect(tester.takeException(), isNull, reason: '$across across');
      expect(
        tester.getSize(find.byType(LibraryGridCard).first).width,
        greaterThanOrEqualTo(Tokens.cardFewestWidth),
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('each way of holding the phone keeps its own count', (
    tester,
  ) async {
    await pump(
      tester,
      _side,
      saved: {'library.grid.perRow': 2, 'library.grid.auto': false},
    );
    final container = libraryContainer(tester);
    final upright = libraryGridDisplayChoiceProvider(wide: false);
    final side = libraryGridDisplayChoiceProvider(wide: false, onSide: true);
    expect((await container.read(side.future)).perRow, isNull);
    expect((await container.read(upright.future)).perRow, 2);
    // what a card shows is one choice for both
    await container.read(side.notifier).toggle(TitleProperty.year);
    final after = await container.read(upright.future);
    expect(after.shows(TitleProperty.year), isTrue);
    expect(after.perRow, 2);
  });

  testWidgets('cards that are only covers load without breaking', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'library.layout': 'grid',
      'library.grid.perRow': 4,
      'library.grid.auto': false,
    });
    await pumpLibraryShot(
      tester,
      rows: Completer<List<LibraryRow>>().future,
      size: _up,
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(Skeleton), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the heading\'s keys keep their size under a finger', (
    tester,
  ) async {
    await pump(tester, _up);
    for (final key in [LibrarySortKey, LibraryFilterKey, LibraryDisplayKey]) {
      final hit = tester.getRect(find.byType(key));
      expect(hit.height, greaterThanOrEqualTo(Tokens.touchTarget - 1));
      expect(hit.width, greaterThanOrEqualTo(Tokens.touchTarget - 1));
    }
  });

  testWidgets('a filter that is on comes off under a finger', (tester) async {
    await pump(tester, _up);
    final first = find.byType(LibraryGridCard).first;
    final top = tester.getTopLeft(first).dy;
    final filters = libraryContainer(tester)
        .read(libraryFilterChoiceProvider.notifier);
    for (final away in const [Offset(0, -3), Offset(0, 3)]) {
      filters.setRange(FilterField.yourScore, const FilterRange(from: 3));
      await settle(tester);
      expect(tester.getTopLeft(first).dy, top + FiltersOnLine.height);
      final cross = find.bySemanticsLabel('Remove Your score');
      final room = tester.getRect(cross);
      expect(room.size, const Size(Tokens.touchTarget, Tokens.chipTouchHeight));
      // just over and just under what is drawn
      await tester.tapAt(
        (away.dy < 0 ? room.topCenter : room.bottomCenter) + away,
      );
      await settle(tester);
      expect(find.byType(FiltersOnLine), findsNothing);
    }
  });

  testWidgets('Find ends on the edge of the cards', (tester) async {
    await pump(tester, _up);
    libraryContainer(tester).read(libraryFindChoiceProvider.notifier).open();
    await settle(tester);
    final field = tester.getRect(find.byType(FindField));
    expect(field.left, closeTo(PageFrame.edge, 0.5));
    expect(field.right, closeTo(_up.width - PageFrame.edge, 0.5));
  });

  testWidgets(
    'on its side the keys of the filters are level with the page\'s',
    (tester) async {
      await pump(tester, _side);
      final page = tester.getCenter(find.byType(LibraryFilterKey)).dy;
      await tester.tap(find.byType(LibraryFilterKey));
      await settle(tester);
      final keys = find.descendant(
        of: find.byType(PanelHead),
        matching: find.byType(TextAction),
      );
      expect(tester.getCenter(keys.first).dy, page);
    },
  );

  testWidgets('a name being typed stands over the keyboard on its side', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(
              size: _side,
              viewInsets: EdgeInsets.only(bottom: 150),
            ),
            child: Overlay(
              initialEntries: [
                OverlayEntry(
                  builder: (_) => SideFilters(
                    open: true,
                    child: LibraryFilters(rows: const [], onDone: () {}),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    final page = tester.getRect(find.byType(SideFilters));
    final filters = tester.getRect(find.byType(LibraryFilters));
    expect(filters.bottom, page.bottom - 150);
  });

  test('by name a small phone still shows two cards across', () {
    final layout = GridLayout.forWidth(
      360 - 32 - 32,
      textScaler: TextScaler.noScaling,
      windowWidth: 360,
      phone: true,
    );
    expect(layout.columns, 2);
  });

  test('on its side Auto adds cards until a whole one fits', () {
    GridLayout at(double? roomDown) => GridLayout.forWidth(
      788,
      textScaler: TextScaler.noScaling,
      windowWidth: 900,
      phone: true,
      roomDown: roomDown,
    );
    expect(at(null).cardHeight, greaterThan(328));
    expect(at(328).cardHeight, lessThanOrEqualTo(328));
    // but never so many that a card loses its words
    expect(at(100).cardWidth, greaterThanOrEqualTo(Tokens.cardCoverOnlyWidth));
  });
}
