import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/quick_search_providers.dart';
import 'package:konsou/components/app_checkbox.dart';
import 'package:konsou/components/choice_key.dart';
import 'package:konsou/components/find_field.dart';
import 'package:konsou/components/status_chip.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_filter.dart';
import 'package:konsou/library/quick_search.dart';
import 'package:konsou/library/search_filter.dart';
import 'package:konsou/screens/library/filter_value_page.dart';
import 'package:konsou/screens/library/quick_panel.dart';
import 'package:konsou/screens/search/search_filters.dart';
import 'package:konsou/shell/search_key.dart';

import '../support/phone_app.dart';
import '../support/search_rows.dart';

void main() {
  Future<PhoneApp> openSearch(
    WidgetTester tester, {
    Size size = const Size(360, 780),
    String typed = 'to',
    double textScale = 1,
  }) async {
    final app = await pumpPhoneApp(
      tester,
      size: size,
      recent: searchRows.take(4).toList(),
      found: searchRows,
      textScale: textScale,
    );
    await app.container.read(quickSearchProvider.notifier).open();
    await tester.pumpAndSettle();
    if (typed.isNotEmpty) {
      await tester.enterText(find.byType(EditableText), typed);
      await tester.pumpAndSettle();
    }
    return app;
  }

  Finder title(String name) => find.text(name, findRichText: true);
  Finder filter(String label) => find.widgetWithText(ChoiceKey, label);

  testWidgets('your list stands before all anime', (tester) async {
    await openSearch(tester);
    double topOf(Finder finder) => tester.getTopLeft(finder).dy;
    expect(topOf(title('On your list')), lessThan(topOf(title('Toradora!'))));
    expect(topOf(title('Toradora!')), lessThan(topOf(title('All anime'))));
    expect(topOf(title('All anime')), lessThan(topOf(title('To Love Ru'))));
    // Recent is one list
    await tester.enterText(find.byType(EditableText), '');
    await tester.pumpAndSettle();
    expect(title('Recent'), findsOneWidget);
    expect(title('On your list'), findsNothing);
    expect(title('All anime'), findsNothing);
  });

  testWidgets('words handed over stand in the field', (tester) async {
    final app = await openSearch(tester, typed: '');
    final search = app.container.read(quickSearchProvider.notifier)..close();
    await tester.pumpAndSettle();
    await search.openWith('to');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FindField, 'to'), findsOneWidget);
    expect(title('Toradora!'), findsOneWidget);
  });

  testWidgets('a row has one key: an episode more while it is watched, else '
      'its status', (tester) async {
    final app = await openSearch(tester);
    expect(find.byType(AppCheckbox), findsNothing);
    // two of the eight are being watched
    final plus = find.bySemanticsLabel('One episode more');
    expect(plus, findsNWidgets(2));
    expect(
      find.byType(StatusChip, skipOffstage: false),
      findsNWidgets(searchRows.length - 2),
    );
    await tester.tap(plus.first);
    final search = app.container.read(quickSearchProvider.notifier);
    expect((search as FakeQuickSearch).added, ['Tower of God']);
    expect(app.container.read(quickSearchProvider).open, isTrue);
    expect(find.textContaining('7 / 12', findRichText: true), findsOneWidget);
  });

  testWidgets('a long name takes a second line, and every row is tall enough '
      'for a finger', (tester) async {
    await openSearch(tester);
    final short = tester.getSize(title('Toradora!')).height;
    final long = title(
      'That Time I Got Reincarnated as a Slime Season 2 Part 2',
    );
    expect(tester.getSize(long).height, short * 2);
    final gap =
        tester.getCenter(title('Tower of God')).dy -
        tester.getCenter(title('Toradora!')).dy;
    expect(gap, closeTo(Tokens.listRowHeight, 1));
    // the field is drawn a key tall and hit over a finger's height
    final field = tester.getRect(find.byType(FindField));
    expect(field.height, Tokens.touchKeyHeight);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    expect(tester.testTextInput.isVisible, isFalse);
    await tester.tapAt(field.center + const Offset(0, 22));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('a filter leaves only its titles and starts at the top', (
    tester,
  ) async {
    // too low for the six under TV
    final app = await openSearch(tester, size: const Size(360, 568));
    await tester.drag(title('Tokyo Godfathers'), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(title('Toradora!').hitTestable(), findsNothing);
    await tester.tap(filter('TV'));
    await tester.pumpAndSettle();
    expect(title('Toradora!').hitTestable(), findsOneWidget);
    await tester.tap(filter('Movie'));
    await tester.pumpAndSettle();
    expect(title('Tokyo Godfathers').hitTestable(), findsOneWidget);
    expect(title('Toradora!'), findsNothing);
    expect(title('To Love Ru'), findsNothing);
    expect(app.container.read(quickSearchProvider).rows, hasLength(2));
    await tester.ensureVisible(filter('OVA'));
    await tester.pumpAndSettle();
    await tester.tap(filter('OVA'));
    await tester.pumpAndSettle();
    expect(
      find.text('No titles match "to" under these filters.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(title('Toradora!'), findsOneWidget);
    expect(app.container.read(quickSearchProvider).filter.isEmpty, isTrue);
  });

  testWidgets('every filter opens from its key as a sheet, and narrows the '
      'search behind it', (tester) async {
    final app = await openSearch(tester, typed: '');
    QuickState state() => app.container.read(quickSearchProvider);
    await tester.tap(find.byType(SearchFilterKey));
    await tester.pumpAndSettle();
    expect(find.byType(SearchFilters), findsOneWidget);
    // no presets here, those are the Library's
    expect(find.text('Presets'), findsNothing);
    expect(find.text('Save preset...'), findsNothing);
    // the order, over the filter of that name
    await tester.tap(find.text('MAL score').first);
    await tester.tap(find.text('Not on your list'));
    await tester.pumpAndSettle();
    expect(state().order, SearchOrder.score);
    expect(state().rows.every((row) => !row.onList), isTrue);
    expect(find.text('4 found in 500 titles'), findsAtLeast(1));

    await tester.scrollUntilVisible(
      find.text('Without genre'),
      200,
      scrollable: find.descendant(
        of: find.byType(SearchFilters),
        matching: find.byWidgetPredicate(
          (widget) => widget is Scrollable && widget.axis == Axis.vertical,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Without genre'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Action'));
    await tester.pumpAndSettle();
    expect(state().rows, hasLength(3));
    await tester.tap(find.text('Done').last);
    await tester.pumpAndSettle();
    expect(find.byType(SearchFilters), findsNothing);
    // the order counts as one
    expect(find.bySemanticsLabel('Filters, 3 on'), findsOneWidget);
    await tester.tap(find.text('Look further'));
    expect(
      (app.container.read(
        quickSearchProvider.notifier,
      ) as FakeQuickSearch).looks,
      1,
    );
    await tester.tap(filter('All'));
    await tester.pumpAndSettle();
    expect(state().filter.isEmpty, isTrue);
  });

  testWidgets('a long list of your own is a few rows and a key for the rest', (
    tester,
  ) async {
    final app = await pumpPhoneApp(
      tester,
      size: const Size(360, 780),
      found: [
        for (var i = 0; i < 9; i++)
          buildListedRow('$i', 'Title $i', EntryStatus.planned),
      ],
    );
    await app.container.read(quickSearchProvider.notifier).open();
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'title');
    await tester.pumpAndSettle();
    expect(app.container.read(quickSearchProvider).rows, hasLength(6));
    // both of Your list's values are every title, and the key still leaves
    // your own
    app.container
        .read(quickSearchProvider.notifier)
        .setFilter(
          const LibraryFilter().withPicked(FilterField.list, {
            onYourList,
            notOnYourList,
          }),
        );
    await tester.pumpAndSettle();
    await tester.tap(find.text('All 9 on your list'));
    await tester.pumpAndSettle();
    expect(app.container.read(quickSearchProvider).rows, hasLength(9));
    expect(find.text('All 9 on your list'), findsNothing);
  });

  testWidgets('turned on its side it keeps the words typed', (tester) async {
    final app = await openSearch(tester);
    void expectWords() {
      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.controller.text, 'to');
      expect(app.container.read(quickSearchProvider).query, 'to');
    }

    for (final size in const [Size(780, 360), Size(360, 780)]) {
      tester.view.physicalSize = size * tester.view.devicePixelRatio;
      await tester.pumpAndSettle();
      expectWords();
    }
  });

  testWidgets('the order counts as a filter and Clear all takes it back', (
    tester,
  ) async {
    final app = await openSearch(tester, typed: '');
    final search = app.container.read(quickSearchProvider.notifier);
    search.setOrder(SearchOrder.score);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Filters, 1 on'), findsOneWidget);
    await tester.tap(find.byType(SearchFilterKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear all'));
    await tester.pumpAndSettle();
    expect(app.container.read(quickSearchProvider).order, SearchOrder.top);
    expect(app.container.read(quickSearchProvider).asking, isFalse);
  });

  testWidgets('MAL out of reach says so and can be asked again', (
    tester,
  ) async {
    final app = await openSearch(tester, typed: '');
    final search =
        app.container.read(quickSearchProvider.notifier) as FakeQuickSearch;
    search
      ..setFilter(const LibraryFilter().toggle(FilterField.genre, 'Action'))
      ..fail();
    await tester.pumpAndSettle();
    expect(find.text('Look further'), findsNothing);
    expect(find.textContaining('No title fits'), findsNothing);
    await tester.tap(find.text('Try again'));
    expect(search.looks, 1);
    await tester.tap(find.byType(SearchFilterKey));
    await tester.pumpAndSettle();
    expect(find.text('MAL could not be reached'), findsOneWidget);
  });

  testWidgets('a page of values fits on its side with the keyboard up, and '
      'finds as it is typed in', (tester) async {
    for (final size in const [Size(780, 360), Size(568, 320)]) {
      await openSearch(tester, size: size);
      await tester.tap(find.byType(SearchFilterKey));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Studio'),
        100,
        scrollable: find
            .descendant(
              of: find.byType(SearchFilters),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Studio'));
      await tester.pumpAndSettle();
      final typed = find.descendant(
        of: find.byType(FilterValuePage),
        matching: find.byType(EditableText),
      );
      await tester.showKeyboard(typed);
      tester.view.viewInsets = FakeViewPadding(
        bottom: 200 * tester.view.devicePixelRatio,
      );
      await tester.pumpAndSettle();
      await tester.enterText(typed, 'mapp');
      await tester.pumpAndSettle();
      expect(typed, findsOneWidget);
      expect(find.text('MAPPA', skipOffstage: false), findsOneWidget);
      expect(tester.takeException(), isNull);
      tester.view.resetViewInsets();
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the keys under the results fit a small phone with large text', (
    tester,
  ) async {
    for (final (size, scale) in const [
      (Size(360, 640), 2.0),
      (Size(568, 320), 1.3),
      (Size(568, 320), 2.0),
    ]) {
      final app = await pumpPhoneApp(
        tester,
        size: size,
        textScale: scale,
        found: [
          for (var i = 0; i < 1284; i++)
            buildListedRow('$i', 'Title $i', EntryStatus.planned),
        ],
      );
      final search = app.container.read(quickSearchProvider.notifier);
      await search.open();
      search.setOrder(SearchOrder.score);
      await tester.pumpAndSettle();
      if (size.width > size.height) {
        await tester.tap(find.byType(SearchFilterKey));
        await tester.pumpAndSettle();
      }
      for (final label in ['All 1,284 on your list', 'Look further']) {
        await tester.scrollUntilVisible(
          find.text(label),
          200,
          scrollable: find
              .descendant(
                of: find.byType(ListView).first,
                matching: find.byType(Scrollable),
              )
              .first,
        );
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('on its side the filters stand beside the results, and Back '
      'closes them first', (tester) async {
    final app = await openSearch(tester, size: const Size(780, 360));
    await tester.tap(find.byType(SearchFilterKey));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byType(SearchFilters)).dx,
      greaterThan(tester.getTopLeft(title('Toradora!')).dx),
    );
    expect(title('Toradora!').hitTestable(), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(SearchFilters), findsNothing);
    expect(app.container.read(quickSearchProvider).open, isTrue);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(app.container.read(quickSearchProvider).open, isFalse);
  });

  testWidgets('the keyboard has a search key, which puts it away and keeps '
      'the results, as moving through them does', (tester) async {
    await openSearch(tester);
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.textInputAction, TextInputAction.search);
    expect(field.focusNode.hasFocus, isTrue);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(field.focusNode.hasFocus, isFalse);
    expect(title('Toradora!'), findsOneWidget);

    await tester.tap(find.byType(EditableText));
    await tester.pumpAndSettle();
    expect(field.focusNode.hasFocus, isTrue);
    await tester.drag(title('Tokyo Godfathers'), const Offset(0, -60));
    await tester.pumpAndSettle();
    expect(field.focusNode.hasFocus, isFalse);
  });

  testWidgets('holding a row being watched opens its panel', (tester) async {
    await openSearch(tester);
    await tester.longPress(title('Tower of God'));
    await tester.pumpAndSettle();
    expect(find.byType(QuickPanel), findsOneWidget);
  });

  testWidgets('on its side the filters stand beside the field and two titles '
      'across, one where the text is large', (tester) async {
    double topOf(String name) => tester.getCenter(title(name)).dy;
    await openSearch(tester, size: const Size(780, 360));
    expect(
      tester.getCenter(filter('All')).dy,
      tester.getCenter(find.byType(FindField)).dy,
    );
    expect(topOf('Toradora!'), closeTo(topOf('Tower of God'), 1));
    await tester.pumpWidget(const SizedBox.shrink());
    await openSearch(tester, size: const Size(780, 360), textScale: 2);
    expect(
      tester.getTopLeft(title('Toradora!')).dx,
      tester.getTopLeft(title('Tower of God')).dx,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('on the PC the search keeps its ticks and has no filters', (
    tester,
  ) async {
    final app = await pumpPhoneApp(
      tester,
      size: const Size(1100, 700),
      touch: false,
      recent: searchRows.take(4).toList(),
    );
    await app.container.read(quickSearchProvider.notifier).open();
    await tester.pumpAndSettle();
    expect(find.byType(SearchKey), findsNothing);
    expect(find.byType(AppCheckbox), findsAtLeast(4));
    expect(filter('Movie'), findsNothing);
    expect(find.bySemanticsLabel('One episode more'), findsNothing);
  });
}
