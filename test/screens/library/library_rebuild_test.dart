import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/library/library_filter.dart';
import 'package:konsou/library/library_view.dart';
import 'package:konsou/screens/library/filter_panel.dart';
import 'package:konsou/screens/library/filters_on_line.dart';
import 'package:konsou/screens/library/library_grid_card.dart';
import 'package:konsou/screens/library/library_list_row.dart';
import 'package:konsou/screens/library/library_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/library_screen_app.dart';

void main() {
  late FakeEdits edits;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    edits = FakeEdits();
  });

  bool isRow(Widget widget) =>
      widget is LibraryListRow || widget is LibraryGridCard;

  Future<ProviderContainer> pumpTwelve(
    WidgetTester tester,
    LibraryLayout layout,
  ) async {
    await pumpLibraryScreen(tester, [
      for (var i = 0; i < 12; i++)
        listedRow('$i', 'watching', name: 'Title $i'),
    ], edits);
    final container = libraryContainer(tester);
    await container.read(libraryLayoutChoiceProvider.notifier).select(layout);
    return container;
  }

  // A title's page opening and closing hands the Library's route a new screen
  // widget with a new callback, which sorted and built every row again.
  testWidgets('a new screen widget from the route builds no row again, and a '
      'click goes to its callback', (tester) async {
    final opened = <String>[];
    final screen = ValueNotifier(LibraryScreen(onOpen: (_) {}));
    addTearDown(screen.dispose);
    await pumpLibraryScreen(
      tester,
      [
        for (var i = 0; i < 12; i++)
          listedRow('$i', 'watching', name: 'Title $i'),
      ],
      edits,
      screen: ValueListenableBuilder(
        valueListenable: screen,
        builder: (context, screen, _) => screen,
      ),
    );
    expect(find.byWidgetPredicate(isRow), findsWidgets);
    var rebuilt = 0;
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      if (isRow(element.widget)) rebuilt++;
    };
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    // a row that keeps its widget is the same one after
    final before = tester.widgetList(find.byWidgetPredicate(isRow)).toList();

    screen.value = LibraryScreen(onOpen: (row) => opened.add(row.name));
    await tester.pump();

    expect(rebuilt, 0);
    expect(tester.widgetList(find.byWidgetPredicate(isRow)).toList(), [
      for (final row in before) same(row),
    ]);
    await tester.tap(find.text('Title 3'));
    expect(opened, ['Title 3']);
  });

  // The line's height went into the list's own room at its top, so each frame
  // of the slide built every row again: 180 builds for 12 rows.
  for (final layout in LibraryLayout.values) {
    testWidgets('the line of filters slides without building the rows on each '
        'frame, in $layout', (tester) async {
      final container = await pumpTwelve(tester, layout);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final rows = find.byWidgetPredicate(isRow);
      final top = tester.getTopLeft(rows.first).dy;
      var rebuilt = 0;
      debugOnRebuildDirtyWidget = (element, builtOnce) {
        if (isRow(element.widget)) rebuilt++;
      };
      addTearDown(() => debugOnRebuildDirtyWidget = null);
      container
          .read(libraryFilterChoiceProvider.notifier)
          .toggle(FilterField.type, 'TV');
      final tops = <double>[];
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        tops.add(tester.getTopLeft(rows.first).dy);
      }
      // once each, for the new filter
      expect(rebuilt, 12);
      expect(tops.last, top + FiltersOnLine.height);
      // it still slides down, not jumps
      expect(tops.toSet().length, greaterThan(5));
    });
  }

  // each value in the panel counts the rows, on every frame of the slide
  testWidgets('the filters beside the page are not built again as their line '
      'slides', (tester) async {
    final container = await pumpTwelve(tester, LibraryLayout.grid);
    container.read(libraryFilterOpenProvider.notifier).show();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    var rebuilt = 0;
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      if (element.widget is FilterPanel) rebuilt++;
    };
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    container
        .read(libraryFilterChoiceProvider.notifier)
        .toggle(FilterField.type, 'TV');
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    // once, for the new filter
    expect(rebuilt, 1);
  });

  // The probe showed every visible row built again in the first frame of the
  // quick panel opening and closing (22 rows, up to 18 ms of layout), though
  // no row had changed.
  for (final layout in LibraryLayout.values) {
    testWidgets('opening and closing the quick panel does not build the other '
        'rows again, in $layout', (tester) async {
      await pumpTwelve(tester, layout);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      var rebuilt = 0;
      debugOnRebuildDirtyWidget = (element, builtOnce) {
        if (isRow(element.widget)) rebuilt++;
      };
      addTearDown(() => debugOnRebuildDirtyWidget = null);
      final shown = find.byWidgetPredicate(isRow).evaluate().length;
      expect(shown, greaterThan(5), reason: 'the rows are on screen');

      await tester.tap(find.text('Title 0'), buttons: kSecondaryButton);
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final opening = rebuilt;
      rebuilt = 0;
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final closing = rebuilt;
      // the row the panel belongs to may build again; the others never do
      expect(opening, lessThan(shown ~/ 2));
      expect(closing, lessThan(shown ~/ 2));
    });
  }
}
