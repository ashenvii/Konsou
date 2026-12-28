import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/cover_view.dart';
import 'package:konsou/components/skeleton.dart';
import 'package:konsou/screens/library/edit_entry.dart';
import 'package:konsou/screens/library/library_row_list.dart';
import 'package:konsou/screens/library/row_marker.dart';
import 'package:konsou/components/is_typing.dart';
import 'package:konsou/components/layer_fade.dart';
import 'package:konsou/components/mal_score_line.dart';
import 'package:konsou/screens/library/library_filter_key.dart';
import 'package:konsou/screens/library/library_sort_key.dart';
import 'package:konsou/icons/app_icon.dart';
import 'package:konsou/components/presence.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/quick_search_providers.dart';
import 'package:konsou/library/quick_search.dart' show QuickState;
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/shortcuts.dart';
import 'package:konsou/components/app_checkbox.dart';
import 'package:konsou/components/app_menu.dart';
import 'package:konsou/components/app_scroll_behavior.dart';
import 'package:konsou/components/find_field.dart';
import 'package:konsou/components/heading_switcher.dart';
import 'package:konsou/components/cover_image.dart';
import 'package:konsou/components/page_dim.dart';
import 'package:konsou/components/popover_placement.dart';
import 'package:konsou/components/page_frame.dart';
import 'package:konsou/components/pressable.dart';
import 'package:konsou/components/icon_square_button.dart';
import 'package:konsou/design/text_styles.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/library/library_view.dart';
import 'package:konsou/screens/library/library_grid_card.dart';
import 'package:konsou/screens/library/library_list_row.dart';
import 'package:konsou/screens/library/library_screen.dart';
import 'package:konsou/screens/library/library_top.dart';
import 'package:konsou/screens/library/caption_funnel.dart';
import 'package:konsou/components/panel_frame.dart';
import 'package:konsou/components/panel_group.dart';
import 'package:konsou/components/text_action.dart';
import 'package:konsou/screens/library/preset_name_editor.dart';
import 'package:konsou/screens/library/display_panel.dart';
import 'package:konsou/library/filter_presets.dart';
import 'package:konsou/screens/library/filter_panel.dart';
import 'package:konsou/screens/library/filters_on_line.dart';
import 'package:konsou/library/library_display.dart';
import 'package:konsou/library/library_filter.dart';
import 'package:konsou/components/step_slider.dart';
import 'package:konsou/screens/library/library_list_header.dart';
import 'package:konsou/screens/library/filter_value_page.dart';
import 'package:konsou/components/check_row.dart';
import 'package:konsou/screens/library/library_find.dart';
import 'package:konsou/screens/library/list_columns.dart';
import 'package:konsou/screens/library/quick_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/library_rows.dart';
import '../../support/library_screen_app.dart';
import '../../support/pump_widget.dart';

// a filter below the fold is scrolled to first, as a person would
Future<void> tapInPanel(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
}

void main() {
  late FakeEdits edits;
  late List<String> opened;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    edits = FakeEdits();
    opened = [];
  });

  // a mouse over the middle of [over], kept for the rest of the test
  Future<TestGesture> hoverOver(WidgetTester tester, Finder over) async {
    final mouse = await hoverMouse(tester);
    await mouse.moveTo(tester.getCenter(over));
    await tester.pump();
    return mouse;
  }

  // right clicks the row named [name], opening its quick panel
  Future<void> openPanel(WidgetTester tester, String name) async {
    await tester.tap(find.text(name), buttons: kSecondaryButton);
    await tester.pump();
    await tester.pump();
  }

  Future<void> pressEscape(WidgetTester tester) async {
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> pressPlus(WidgetTester tester) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.equal);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  }

  Future<void> pumpScreen(
    WidgetTester tester,
    List<LibraryRow>? rows, {
    Size size = const Size(1100, 800),
    List<LibraryRow> Function()? live,
    bool keys = false,
    double textScale = 1,
    List<Override> overrides = const [],
    bool appScrolling = false,
    VoidCallback? onImport,
    VoidCallback? onSignIn,
    ValueChanged<String>? onSearch,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...overrides,
          libraryRowsProvider.overrideWith(
            (ref) => live != null
                ? Future.value(live())
                : rows == null
                ? Completer<List<LibraryRow>>().future
                : Future.value(rows),
          ),
          // a plain contains match stands in for the typo-tolerant search
          libraryFindMatchesProvider.overrideWith((ref) async {
            final query = ref.watch(libraryFindChoiceProvider)?.trim() ?? '';
            if (query.isEmpty) return null;
            return {
              for (final row in rows ?? const <LibraryRow>[])
                if (row.name.toLowerCase().contains(query.toLowerCase()))
                  ...row.entryIds,
            };
          }),
          ...screenOverrides(edits),
        ],
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: MediaQueryData(
              size: size,
              textScaler: TextScaler.linear(textScale),
            ),
            child: AppShortcuts(
              libraryOpen: keys,
              // the shell's own, around the page
              child: TapRegionSurface(
                child: Overlay(
                  initialEntries: [
                    OverlayEntry(
                      builder: (context) {
                        final screen = LibraryScreen(
                          onOpen: (row) => opened.add(row.name),
                          onImport: onImport,
                          onSignIn: onSignIn,
                          onSearch: onSearch,
                        );
                        // the app's own scrollbar, as main.dart sets it
                        return appScrolling
                            ? ScrollConfiguration(
                                behavior: const AppScrollBehavior(),
                                child: screen,
                              )
                            : screen;
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    // the skeleton fades out under the rows, then leaves
    if (rows != null || live != null) {
      await tester.pump(Tokens.motionFirstFade);
      await tester.pump(Tokens.motionFirstFade);
    }
  }

  final sample = [
    listedRow('a', 'watching', name: 'Alpha', addedAt: 3, score: 5),
    listedRow('b', 'plan_to_watch', name: 'Bravo', addedAt: 2, score: 9),
    listedRow('c', 'completed', name: 'Charlie', addedAt: 1),
    listedRow('d', 'on_hold', name: 'Delta', addedAt: 4),
  ];

  List<String> order(WidgetTester tester) => [
    for (final card in tester.widgetList<LibraryGridCard>(
      find.byType(LibraryGridCard),
    ))
      card.row.name,
  ];

  // the status switcher is the heading's second word
  final heading = find.byType(HeadingSwitcher);
  final switcherButton = find.descendant(
    of: heading,
    matching: find.byType(Pressable),
  );
  final menu = find.byType(AppMenu);

  // a status key in the quick panel
  Finder statusKey(String label) => find
      .byWidgetPredicate(
        (widget) => widget is Pressable && widget.label == label,
      )
      .last;

  // the view menu has its own test; the rest start in list view directly
  Future<void> showList(WidgetTester tester) async {
    final container = libraryContainer(tester);
    await container
        .read(libraryLayoutChoiceProvider.notifier)
        .select(LibraryLayout.list);
    await tester.pump();
    await tester.pump();
  }

  Future<void> openDisplay(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel(RegExp('^Display, ')));
    await tester.pump();
    await tester.pump();
  }

  // Name from the Sort key, whose menu then closes so the page takes clicks
  Future<void> pickName(WidgetTester tester, {int clicks = 1}) async {
    await tester.tap(find.bySemanticsLabel(RegExp('^Sort, ')));
    await tester.pump();
    for (var i = 0; i < clicks; i++) {
      await tester.tap(
        find.descendant(of: find.byType(AppMenu), matching: find.text('Name')),
      );
      await tester.pump();
    }
    await pressEscape(tester);
    await tester.pump();
    expect(find.byType(AppMenu), findsNothing);
  }

  Future<void> choose(WidgetTester tester, String name) async {
    await tester.tap(switcherButton);
    await tester.pump();
    await tester.tap(find.descendant(of: menu, matching: find.text(name)));
    await tester.pump();
  }

  testWidgets('the list header keys are a full control height', (tester) async {
    await pumpScreen(tester, sample);
    await showList(tester);
    final caption = find.byWidgetPredicate(
      (w) => w is Pressable && (w.label ?? '').startsWith('Anime name'),
    );
    expect(tester.getSize(caption).height, Tokens.controlHeight);
  });

  testWidgets('V goes through Cards, Wide and List', (tester) async {
    await pumpScreen(tester, sample, keys: true);
    bool wide() => tester
        .widget<LibraryGridCard>(find.byType(LibraryGridCard).first)
        .display
        .wide;
    Future<void> press() async {
      await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    expect(wide(), isFalse);
    await press();
    expect(wide(), isTrue);
    await press();
    expect(find.byType(LibraryListHeader), findsOneWidget);
    await press();
    expect(wide(), isFalse);
  });

  testWidgets('Shift V opens Display in the grid', (tester) async {
    await pumpScreen(tester, sample, keys: true);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    await tester.pump();
    expect(find.byType(DisplayPanel), findsOneWidget);
    // Escape closes it
    await pressEscape(tester);
    await tester.pump();
    expect(find.byType(DisplayPanel), findsNothing);
  });

  testWidgets('Display picks the view, and neither its size nor a part of it '
      'moves', (tester) async {
    await pumpScreen(tester, sample);
    await openDisplay(tester);
    final panel = find.byType(DisplayPanel);
    Finder inPanel(String text) =>
        find.descendant(of: panel, matching: find.text(text));
    List<Rect> places() => [
      tester.getRect(panel),
      for (final word in ['Reset', 'Cards', 'List', 'Status', 'Your score'])
        tester.getRect(inPanel(word)),
    ];
    await tester.pump(const Duration(milliseconds: 600));
    final before = places();
    for (final view in ['Wide', 'List', 'Cards']) {
      await tester.tap(inPanel(view));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(places(), before, reason: view);
      await tester.tap(inPanel('Year'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(places(), before, reason: '$view changed');
    }
    expect(find.byType(LibraryGridCard), findsWidgets);
  });

  group('list Display', () {
    Future<void> openListDisplay(
      WidgetTester tester, {
      Size size = const Size(1100, 800),
    }) async {
      await pumpScreen(tester, sample, size: size);
      await showList(tester);
      await openDisplay(tester);
      expect(find.byType(DisplayPanel), findsOneWidget);
    }

    Finder inHeader(String text) => find.descendant(
      of: find.byType(LibraryListHeader),
      matching: find.text(text),
    );

    Finder chip(String text) => find.descendant(
      of: find.byType(DisplayPanel),
      matching: find.text(text),
    );

    testWidgets('a Properties chip adds or drops its column, or its word under '
        'the name', (tester) async {
      // wide enough for every column in the test font
      await openListDisplay(tester, size: const Size(1600, 800));
      final type = find.textContaining('TV', findRichText: true);
      expect(type, findsWidgets);
      await tester.tap(chip('Type'));
      await tester.pump();
      expect(type, findsNothing);
      expect(inHeader('Type'), findsNothing);
      expect(inHeader('MAL'), findsOneWidget);
      await tester.tap(chip('MAL'));
      await tester.pump();
      expect(inHeader('MAL'), findsNothing);
    });

    testWidgets('Display holds no sort and no switch for the captions', (
      tester,
    ) async {
      await openListDisplay(tester);
      expect(chip('Ordering'), findsNothing);
      expect(chip('Show column names'), findsNothing);
      expect(find.byType(LibraryListHeader), findsOneWidget);
    });

    testWidgets('Row height sets every row and its cover', (tester) async {
      await openListDisplay(tester);
      await tester.tap(chip('Tall'));
      await tester.pump();
      final row = find.byType(LibraryListRow).first;
      expect(tester.getSize(row).height, Tokens.listRowTall);
      await tester.tap(chip('Short'));
      await tester.pump();
      expect(
        tester.getSize(find.byType(LibraryListRow).first).height,
        Tokens.listRowShort,
      );
    });
  });

  group('filters', () {
    final mixed = [
      listedRow('a', 'watching', name: 'Alpha', startDate: '2010-04-01'),
      listedRow('b', 'completed', name: 'Bravo', type: 'movie'),
      listedRow('c', 'watching', name: 'Charlie', startDate: '2020-01-01'),
    ];

    final panel = find.byType(FilterPanel);

    Future<void> openBar(WidgetTester tester) async {
      await tester.tap(find.byType(LibraryFilterKey));
      await tester.pump();
      // slid all the way in, so a tap lands
      await tester.pump(const Duration(milliseconds: 600));
      expect(panel, findsOneWidget);
    }

    Finder fieldGroup(String title) => find.byWidgetPredicate(
      (widget) => widget is PanelGroup && widget.title == title,
    );

    Future<void> closePanel(WidgetTester tester) async {
      await tester.tap(find.byType(LibraryFilterKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(panel, findsNothing);
    }

    // the line under the heading says what is set
    Future<void> expectOn(WidgetTester tester, String words) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(words), findsOneWidget);
    }

    testWidgets('the Filter key and Shift F open and close the panel', (
      tester,
    ) async {
      await pumpScreen(tester, mixed, keys: true);
      expect(panel, findsNothing);
      await openBar(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(panel, findsNothing);
    });

    testWidgets('a picked type narrows the rows and the counts, the panel '
        'stays open and counts the matches, and its Clear all brings them '
        'back', (tester) async {
      await pumpScreen(tester, mixed);
      await openBar(tester);
      await tapInPanel(tester, find.text('Movie'));
      await tester.pump();
      expect(panel, findsOneWidget);
      expect(
        find.descendant(of: panel, matching: find.text('1 of 3 titles')),
        findsOneWidget,
      );
      await closePanel(tester);
      expect(order(tester), ['Bravo']);
      expect(tester.widget<HeadingSwitcher>(heading).count, '1');
      // the key counts the filters with the panel shut
      expect(find.bySemanticsLabel(RegExp('^Filter, 1 on')), findsOneWidget);
      await openBar(tester);
      await tester.tap(
        find.descendant(of: panel, matching: find.text('Clear all')),
      );
      await tester.pump();
      expect(order(tester), hasLength(3));
      expect(panel, findsOneWidget);
    });

    testWidgets('Clear all in the panel is off while no filter is on', (
      tester,
    ) async {
      await pumpScreen(tester, mixed);
      await openBar(tester);
      final clear = find.ancestor(
        of: find.descendant(of: panel, matching: find.text('Clear all')),
        matching: find.byType(Pressable),
      );
      expect(tester.widget<Pressable>(clear.first).onPressed, isNull);
    });

    testWidgets('a From year keeps the titles from then on', (tester) async {
      await pumpScreen(tester, mixed);
      await openBar(tester);
      await tester.enterText(find.byType(EditableText).first, '2015');
      await tester.pump();
      await closePanel(tester);
      expect(order(tester), unorderedEquals(['Bravo', 'Charlie']));
      await expectOn(tester, 'Year: 2015 or more');
    });

    testWidgets('a filter has its own Clear once it is set', (tester) async {
      await pumpScreen(tester, mixed);
      await openBar(tester);
      expect(find.bySemanticsLabel(RegExp('^Clear (?!all)')), findsNothing);
      expect(find.text('Clear').hitTestable(), findsNothing);
      await tapInPanel(tester, find.text('Movie'));
      await tester.pump();
      expect(order(tester), hasLength(1));
      await tapInPanel(tester, find.bySemanticsLabel('Clear Type'));
      await tester.pump();
      expect(order(tester), hasLength(3));
      expect(find.semantics.byLabel('Clear Type'), findsNothing);
    });

    group('Genre has a page of its own', () {
      final genred = [
        buildRow('a', name: 'Alpha', malId: 1, genres: ['Action', 'Drama']),
        buildRow('b', name: 'Bravo', malId: 2, genres: ['Drama']),
        for (var i = 0; i < 60; i++)
          buildRow('$i', name: 'Title $i', malId: i + 3, genres: ['Genre $i']),
      ];
      final page = find.byType(FilterValuePage);

      Future<void> settle(WidgetTester tester) async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump();
      }

      Future<void> openGenre(WidgetTester tester) async {
        await openBar(tester);
        await tapInPanel(tester, find.bySemanticsLabel(RegExp('^Genre, ')));
        await settle(tester);
        expect(page, findsOneWidget);
      }

      testWidgets(
        'it is searched, set and left, and its row says what is set',
        (tester) async {
          await pumpScreen(tester, genred, keys: true);
          await openGenre(tester);
          // of many values only the rows in view are built, in one scroll
          expect(find.byType(CheckRow).evaluate().length, lessThan(40));
          expect(
            find.descendant(of: page, matching: find.byType(Scrollable)),
            findsNWidgets(2), // the list, and the find box's own text
          );
          await tester.enterText(
            find.descendant(of: page, matching: find.byType(EditableText)),
            'dra',
          );
          await tester.pump();
          await tester.tap(find.bySemanticsLabel('Drama, 2'));
          await tester.pump();
          expect(order(tester), unorderedEquals(['Alpha', 'Bravo']));
          await tester.tap(find.bySemanticsLabel('Back to all filters'));
          await settle(tester);
          expect(page, findsNothing);
          expect(find.bySemanticsLabel('Genre, Drama'), findsOneWidget);
        },
      );

      testWidgets('Escape leaves the page, then closes the filters', (
        tester,
      ) async {
        await pumpScreen(tester, genred, keys: true);
        // its find box has the keyboard at once
        await openGenre(tester);
        expect(isTyping(), isTrue);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await settle(tester);
        expect(page, findsNothing);
        expect(panel, findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await settle(tester);
        expect(panel, findsNothing);
      });
    });

    testWidgets('nothing in the panel moves as filters are set', (
      tester,
    ) async {
      await pumpScreen(tester, mixed);
      await openBar(tester);
      await tester.pump(const Duration(milliseconds: 400));
      List<Rect> places() => [
        for (final field in filterGroups.expand((group) => group.fields))
          if (!hasManyValues(field))
            tester.getRect(fieldGroup(formatFilterField(field))),
        // the chip after the one picked, which lands like a stamp
        tester.getRect(find.text('TV')),
        tester.getRect(find.text('Save preset...')),
      ];
      await tester.ensureVisible(find.text('Movie'));
      await tester.pump();
      final before = places();
      await tester.tap(find.text('Movie'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(places(), before);
      await tester.tap(find.text('Save preset...'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Save'), findsOneWidget);
      expect(places(), before);
    });

    testWidgets('the panel stands beside the page, which narrows for it', (
      tester,
    ) async {
      await pumpScreen(tester, mixed);
      await openBar(tester);
      await tester.pump(const Duration(milliseconds: 400));
      final place = tester.getRect(panel);
      final window = tester.view.physicalSize;
      expect(place.right, window.width);
      expect(
        place.width,
        moreOrLessEquals(Tokens.filterPanelWidth, epsilon: 2),
      );
      expect(place.bottom, window.height);
      // its keys are level with the page's
      expect(place.top, Tokens.space1);
      for (final part in [
        find.byType(LibraryFilterKey),
        find.byType(LibraryGridCard).last,
      ]) {
        expect(tester.getRect(part).right, lessThanOrEqualTo(place.left));
      }
    });

    testWidgets('a click on a title leaves the panel open; Escape closes it', (
      tester,
    ) async {
      await pumpScreen(tester, mixed, keys: true);
      await openBar(tester);
      await tester.tap(find.text('Alpha'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(panel, findsOneWidget);
      expect(opened, ['Alpha']);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(panel, findsNothing);
    });

    testWidgets('Escape with a menu open over the page closes the menu, not '
        'the filters', (tester) async {
      await pumpScreen(tester, mixed, keys: true);
      await openBar(tester);
      await tester.tap(find.bySemanticsLabel(RegExp('^Sort, ')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(AppMenu), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(AppMenu), findsNothing);
      expect(panel, findsOneWidget);
    });

    testWidgets('a window made narrow closes the filters beside it', (
      tester,
    ) async {
      await pumpScreen(tester, mixed);
      await openBar(tester);
      await pumpScreen(tester, mixed, size: const Size(500, 800));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(panel, findsNothing);
      await openBar(tester);
      expect(tester.getSize(panel).width, 500);
    });

    Future<void> pickMovie(WidgetTester tester) async {
      await openBar(tester);
      await tapInPanel(tester, find.text('Movie'));
      await tester.pump();
      await closePanel(tester);
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('the filters that are on show on a line under the heading, '
        'each with its X', (tester) async {
      await pumpScreen(tester, mixed);
      final firstCard = tester.getTopLeft(find.byType(LibraryGridCard).first);
      await pickMovie(tester);
      expect(find.text('Type: Movie'), findsOneWidget);
      // the line takes its room, and the rows slid down by it
      expect(
        tester.getTopLeft(find.byType(LibraryGridCard).first).dy,
        firstCard.dy + FiltersOnLine.height,
      );
      expect(find.bySemanticsLabel('Clear all filters'), findsNothing);
      await tester.tap(find.bySemanticsLabel('Remove Type'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(order(tester), hasLength(3));
      expect(find.byType(FiltersOnLine), findsNothing);
    });

    testWidgets('a line too long for its room scrolls sideways, Clear all '
        'stays in place, and the Filter key has no X', (tester) async {
      await pumpScreen(tester, mixed, size: const Size(420, 800));
      final filters = libraryContainer(tester)
          .read(libraryFilterChoiceProvider.notifier);
      filters.toggle(FilterField.type, 'Movie');
      filters.setRange(FilterField.year, const FilterRange(from: 2015));
      filters.setRange(FilterField.yourScore, const FilterRange(from: 3));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final line = find.byType(FiltersOnLine);
      expect(line, findsOneWidget);
      expect(find.bySemanticsLabel('Clear all filters'), findsNothing);
      final room = tester.getRect(line);
      final clear = tester.getRect(
        find.descendant(of: line, matching: find.text('Clear all')),
      );
      expect(clear.right, lessThanOrEqualTo(room.right));
      // the last chip starts past the room, and a drag brings it in
      final last = find.bySemanticsLabel('Remove Your score');
      expect(tester.getRect(last).right, greaterThan(clear.left));
      await tester.drag(
        find.descendant(of: line, matching: find.byType(Scrollable)),
        const Offset(-1000, 0),
      );
      await tester.pump();
      expect(tester.getRect(last).right, lessThanOrEqualTo(clear.left));
      await tester.tap(last);
      await tester.pump();
      expect(find.text('Year: 2015 or more'), findsOneWidget);
      await tester.tap(
        find.descendant(of: line, matching: find.text('Clear all')),
      );
      await tester.pump();
      expect(order(tester), hasLength(3));
    });

    testWidgets('a caption\'s funnel sits right after its name', (
      tester,
    ) async {
      await pumpScreen(tester, sample, size: const Size(1400, 800));
      await showList(tester);
      final header = find.byType(LibraryListHeader);
      for (final name in ['Episodes', 'MAL', 'Your score']) {
        final caption = tester.getRect(
          find.descendant(of: header, matching: find.text(name)),
        );
        final funnel = tester.getRect(
          find.ancestor(
            of: find.bySemanticsLabel(RegExp('^Filter $name')),
            matching: find.byType(CaptionFunnel),
          ),
        );
        // the funnel's own room starts where the name ends
        expect(funnel.left, closeTo(caption.right, 0.5), reason: name);
      }
    });

    testWidgets('a funnel is a step bigger than the caption and sits on its '
        'centre line', (tester) async {
      await pumpScreen(tester, sample, size: const Size(1400, 800));
      await showList(tester);
      final header = find.byType(LibraryListHeader);
      // the funnels show while the pointer is over the captions
      final mouse = await hoverMouse(tester);
      await mouse.moveTo(tester.getCenter(header));
      await tester.pump();
      final caption = tester.getRect(
        lineOf(find.descendant(of: header, matching: find.text('Episodes'))),
      );
      final icon = find.descendant(
        of: find.ancestor(
          of: find.bySemanticsLabel(RegExp('^Filter Episodes')),
          matching: find.byType(CaptionFunnel),
        ),
        matching: find.byType(AppIcon),
      );
      expect(tester.getSize(icon), const Size.square(Tokens.text2));
      // the line is moved down so that its capitals are in the middle
      final capitals =
          caption.center.dy -
          AppText.capDrop(ListColumns.captionStyle(Tokens.ink));
      expect(tester.getCenter(icon).dy, closeTo(capitals, 0.5));
    });

    // how strongly a caption's funnel shows: its icon's alpha
    double funnelAlpha(WidgetTester tester, String name) => tester
        .widget<AppIcon>(
          find.descendant(
            of: find.ancestor(
              of: find.bySemanticsLabel(RegExp('^Filter $name')),
              matching: find.byType(CaptionFunnel),
            ),
            matching: find.byType(AppIcon),
          ),
        )
        .color
        .a;

    const funneled = ['Episodes', 'MAL', 'Your score'];

    testWidgets('only the caption under the pointer shows its funnel', (
      tester,
    ) async {
      await pumpScreen(tester, sample, size: const Size(1400, 800));
      await showList(tester);
      final header = find.byType(LibraryListHeader);
      for (final name in funneled) {
        expect(funnelAlpha(tester, name), 0, reason: 'at rest: $name');
      }
      final mouse = await hoverMouse(tester);
      for (final over in funneled) {
        await mouse.moveTo(
          tester.getCenter(
            find.descendant(of: header, matching: find.text(over)),
          ),
        );
        await tester.pumpAndSettle();
        for (final name in funneled) {
          expect(
            funnelAlpha(tester, name),
            name == over ? greaterThan(0) : 0,
            reason: 'over $over: $name',
          );
        }
      }
      // off the captions, none shows
      await mouse.moveTo(tester.getCenter(find.byType(LibraryListRow).first));
      await tester.pumpAndSettle();
      for (final name in funneled) {
        expect(funnelAlpha(tester, name), 0, reason: 'off: $name');
      }
    });

    testWidgets('a funnel fades in quickly and out slowly', (tester) async {
      await pumpScreen(tester, sample, size: const Size(1400, 800));
      await showList(tester);
      final caption = find.descendant(
        of: find.byType(LibraryListHeader),
        matching: find.text('MAL'),
      );
      final mouse = await hoverMouse(tester);
      await mouse.moveTo(tester.getCenter(caption));
      await tester.pump();
      await tester.pump(Tokens.motionHoverIn ~/ 2);
      final halfIn = funnelAlpha(tester, 'MAL');
      expect(halfIn, inExclusiveRange(0, 1));
      await tester.pump(Tokens.motionHoverIn ~/ 2);
      final full = funnelAlpha(tester, 'MAL');
      expect(full, greaterThan(halfIn));
      await mouse.moveTo(tester.getCenter(find.byType(LibraryListRow).first));
      await tester.pump();
      // as long after leaving, more of it is left than came in
      await tester.pump(Tokens.motionHoverIn ~/ 2);
      expect(funnelAlpha(tester, 'MAL'), greaterThan(full - halfIn));
      await tester.pump(Tokens.motionHoverOut);
      expect(funnelAlpha(tester, 'MAL'), 0);
    });

    testWidgets('a funnel whose filter is on shows in pop without the '
        'pointer', (tester) async {
      await pumpScreen(tester, sample, size: const Size(1400, 800));
      await showList(tester);
      libraryContainer(tester)
          .read(libraryFilterChoiceProvider.notifier)
          .setRange(FilterField.yourScore, const FilterRange(from: 5));
      await tester.pumpAndSettle();
      expect(funnelAlpha(tester, 'Your score, on'), 1);
      expect(
        tester
            .widget<AppIcon>(
              find.descendant(
                of: find.ancestor(
                  of: find.bySemanticsLabel(RegExp('^Filter Your score, on')),
                  matching: find.byType(CaptionFunnel),
                ),
                matching: find.byType(AppIcon),
              ),
            )
            .color,
        Tokens.pop,
      );
      expect(funnelAlpha(tester, 'MAL'), 0);
    });

    testWidgets('list rows have a gap under each, outside the hover mark', (
      tester,
    ) async {
      await pumpScreen(tester, sample);
      await showList(tester);
      final rows = find.byType(LibraryListRow);
      final first = tester.getRect(rows.at(0));
      final second = tester.getRect(rows.at(1));
      expect(first.height, Tokens.listRowHeight);
      expect(second.top - first.bottom, ListColumns.rowGap);
    });

    testWidgets('in list view a shown column is filtered from its caption, '
        'and the line under the heading reads it', (tester) async {
      final scored = [
        listedRow('a', 'watching', name: 'Alpha', score: 3),
        listedRow('b', 'watching', name: 'Bravo', score: 8),
      ];
      await pumpScreen(tester, scored, size: const Size(1400, 800));
      await showList(tester);
      await tester.tap(find.bySemanticsLabel(RegExp('^Filter Your score')));
      await tester.pump();
      await tester.enterText(find.byType(EditableText).first, '5');
      await tester.pump();
      await pressEscape(tester);
      expect(
        find.bySemanticsLabel(RegExp('^Filter Your score, on')),
        findsOneWidget,
      );
      expect(
        [
          for (final r in tester.widgetList<LibraryListRow>(
            find.byType(LibraryListRow),
          ))
            r.row.name,
        ],
        ['Bravo'],
      );
      await expectOn(tester, 'Your score: 5 or more');
    });

    testWidgets('a column the window drops takes its funnel with it', (
      tester,
    ) async {
      await pumpScreen(tester, mixed, size: const Size(560, 800));
      await showList(tester);
      await openBar(tester);
      for (final name in ['MAL score', 'Your score']) {
        expect(
          find.descendant(of: panel, matching: find.text(name)),
          findsOneWidget,
        );
      }
      // and no caption is left to filter them from
      expect(find.bySemanticsLabel(RegExp('^Filter MAL')), findsNothing);
    });

    testWidgets('Your score is a range of 1 to 10, or only what is unrated', (
      tester,
    ) async {
      final scored = [
        listedRow('a', 'watching', name: 'Alpha', score: 3),
        listedRow('b', 'watching', name: 'Bravo', score: 8),
        listedRow('c', 'watching', name: 'Charlie'),
      ];
      await pumpScreen(tester, scored);
      await openBar(tester);
      final from = find.descendant(
        of: fieldGroup('Your score'),
        matching: find.byType(EditableText),
      );
      await tester.ensureVisible(find.text('Unrated only'));
      await tester.pump();
      await tester.enterText(from.first, '5');
      await expectOn(tester, 'Your score: 5 or more');
      expect(order(tester), ['Bravo']);
      await tester.tap(find.text('Unrated only'));
      await expectOn(tester, 'Your score: Unrated');
      expect(order(tester), ['Charlie']);
      // a number leaves it
      await tester.enterText(from.first, '2');
      await expectOn(tester, 'Your score: 2 or more');
      await tester.tap(find.text('Unrated only'));
      await tester.pump();
      await tester.tap(find.text('Unrated only'));
      await tester.pump();
      expect(order(tester), hasLength(3));
    });

    testWidgets('a year half typed waits: the rows stay until it is whole or '
        'left', (tester) async {
      await pumpScreen(tester, mixed);
      await openBar(tester);
      final to = find.byType(EditableText).at(1);
      for (final part in ['2', '20', '201']) {
        await tester.enterText(to, part);
        await tester.pump();
        expect(order(tester), hasLength(3), reason: part);
      }
      await tester.enterText(to, '2015');
      await expectOn(tester, 'Year: 2015 or less');
    });

    testWidgets('the arrow keys step a typed number', (tester) async {
      await pumpScreen(tester, mixed);
      await openBar(tester);
      final from = find.byType(EditableText).first;
      await tester.enterText(from, '2015');
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await expectOn(tester, 'Year: 2016 or more');
      expect(tester.widget<EditableText>(from).controller.text, '2016');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await expectOn(tester, 'Year: 2014 or more');
    });

    testWidgets('a value no title would show for is off, unless it is on', (
      tester,
    ) async {
      await pumpScreen(tester, mixed);
      await openBar(tester);
      Pressable chip(String value) => tester.widget(
        find
            .ancestor(of: find.text(value), matching: find.byType(Pressable))
            .first,
      );
      expect(chip('Winter').onPressed, isNull);
      expect(chip('Movie').onPressed, isNotNull);
      libraryContainer(tester)
          .read(libraryFilterChoiceProvider.notifier)
          .toggle(FilterField.season, 'Winter');
      await tester.pump();
      expect(chip('Winter').onPressed, isNotNull);
    });

    testWidgets('a click on a filter that is on opens it where it is set', (
      tester,
    ) async {
      await pumpScreen(tester, mixed);
      final choice = libraryContainer(tester)
          .read(libraryFilterChoiceProvider.notifier);
      choice.setRange(FilterField.yourScore, const FilterRange(from: 1, to: 9));
      choice.toggle(FilterField.genre, 'Drama');
      Future<void> settle() async {
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 300));
        }
      }

      await settle();
      await tester.tap(find.bySemanticsLabel(RegExp('^Change Your score')));
      await settle();
      expect(panel, findsOneWidget);
      expect(fieldGroup('Your score').hitTestable(), findsOneWidget);
      // open already, it goes to the one pressed
      await tester.tap(find.bySemanticsLabel(RegExp('^Change Genre')));
      await settle();
      expect(find.byType(FilterValuePage), findsOneWidget);
      // the next opening starts at the top, not there again
      await closePanel(tester);
      await settle();
      await openBar(tester);
      await settle();
      expect(find.byType(FilterValuePage), findsNothing);
      expect(fieldGroup('Airing').hitTestable(), findsOneWidget);
    });

    testWidgets('a typed year past the list is held to it', (tester) async {
      await pumpScreen(tester, mixed);
      await openBar(tester);
      // To, under the list's first year
      await tester.enterText(find.byType(EditableText).at(1), '1990');
      await tester.pump();
      await closePanel(tester);
      expect(order(tester), ['Alpha']);
      await expectOn(tester, 'Year: 2010 or less');
    });

    testWidgets('a typed From past To is held to it, and To to From', (
      tester,
    ) async {
      await pumpScreen(tester, mixed);
      await openBar(tester);
      await tester.enterText(find.byType(EditableText).at(1), '2015');
      await tester.pump();
      await tester.enterText(find.byType(EditableText).at(0), '2018');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await expectOn(tester, 'Year: 2015');
      await tester.enterText(find.byType(EditableText).at(0), '2012');
      await tester.pump();
      await tester.enterText(find.byType(EditableText).at(1), '2011');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await expectOn(tester, 'Year: 2012');
    });

    final many = [
      for (var i = 0; i < 60; i++)
        listedRow(
          'r$i',
          'watching',
          name: 'Title $i',
          type: i.isEven ? 'movie' : 'tv',
        ),
    ];
    ScrollPosition rowsPosition(WidgetTester tester) =>
        tester.state<ScrollableState>(find.byType(Scrollable).first).position;

    testWidgets('opening the panel keeps the same rows where they are', (
      tester,
    ) async {
      await pumpScreen(tester, many);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
      await tester.pump();
      final before = rowsPosition(tester);
      final at = before.pixels;
      expect(at, greaterThan(0));
      await openBar(tester);
      expect(identical(rowsPosition(tester), before), isTrue);
      expect(rowsPosition(tester).pixels, at);
    });

    testWidgets(
      'a picked filter starts at the top without new rows or a fade',
      (tester) async {
        await pumpScreen(tester, many);
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
        await tester.pump();
        final before = rowsPosition(tester);
        State fade() => tester.state(
          find
              .ancestor(
                of: find.byType(Scrollable).first,
                matching: find.byType(Presence),
              )
              .first,
        );
        final fadeBefore = fade();
        await openBar(tester);
        await tapInPanel(tester, find.text('Movie'));
        await tester.pump();
        await tester.pump();
        expect(identical(rowsPosition(tester), before), isTrue);
        expect(rowsPosition(tester).pixels, 0);
        expect(identical(fade(), fadeBefore), isTrue);
      },
    );

    testWidgets('nothing left says so and offers to clear', (tester) async {
      await pumpScreen(tester, mixed);
      await openBar(tester);
      libraryContainer(tester)
          .read(libraryFilterChoiceProvider.notifier)
          .toggle(FilterField.airing, 'Not yet aired');
      await tester.pump();
      await closePanel(tester);
      expect(find.text('Nothing here matches.'), findsOneWidget);
      await tester.tap(find.text('Clear filters'));
      await tester.pump();
      await tester.pump();
      expect(order(tester), hasLength(3));
    });

    testWidgets('the line stays inside its room at any width and a larger '
        'text size', (tester) async {
      await pumpScreen(
        tester,
        mixed,
        size: const Size(1120, 800),
        textScale: 1.25,
      );
      final filters = libraryContainer(tester)
          .read(libraryFilterChoiceProvider.notifier);
      filters.toggle(FilterField.type, 'Movie');
      filters.setRange(FilterField.year, const FilterRange(from: 2015));
      filters.setRange(
        FilterField.yourScore,
        const FilterRange(from: 3, to: 9),
      );
      for (final width in [1120.0, 600.0, 300.0]) {
        tester.view.physicalSize = Size(width, 800);
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 60));
        }
        final line = find.byType(FiltersOnLine);
        expect(line, findsOneWidget, reason: 'at $width');
        expect(
          tester.getSize(line).width,
          lessThanOrEqualTo(width - PageFrame.content.horizontal),
          reason: 'at $width',
        );
      }
    });

    testWidgets('on a phone the panel is a sheet across the foot, with '
        'Filters, Clear all and Done along its head', (tester) async {
      await pumpScreen(tester, mixed, size: const Size(360, 740));
      await openBar(tester);
      await tester.pumpAndSettle();
      final sheet = tester.getRect(find.byType(PanelFrame));
      expect(sheet.left, 0);
      expect(sheet.width, 360);
      expect(sheet.bottom, 740);
      for (final word in ['Filters', 'Clear all', 'Done']) {
        expect(
          find.descendant(of: panel, matching: find.text(word)),
          findsOneWidget,
          reason: word,
        );
      }
      await tester.tap(find.descendant(of: panel, matching: find.text('Done')));
      await tester.pumpAndSettle();
      expect(panel, findsNothing);
    });

    testWidgets('on a phone the sheet dims the page and hides it from a '
        'screen reader', (tester) async {
      await pumpScreen(tester, mixed, size: const Size(360, 740));
      await openBar(tester);
      await tester.pumpAndSettle();
      final dim = tester.widget<PageDim>(find.byType(PageDim));
      expect(dim.blocksSemantics, isTrue);
      // a tap on the dim closes it and opens nothing
      await tester.tapAt(const Offset(180, 20));
      await tester.pumpAndSettle();
      expect(panel, findsNothing);
      expect(opened, isEmpty);
    });

    testWidgets('a keyboard coming up leaves the sheet open', (tester) async {
      await pumpScreen(tester, mixed, size: const Size(360, 740));
      await openBar(tester);
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(panel, findsOneWidget);
    });

    testWidgets('Shift F while the rows load opens nothing and is not held '
        'as open', (tester) async {
      await pumpScreen(tester, null, keys: true);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();
      expect(panel, findsNothing);
      expect(libraryContainer(tester).read(libraryFilterOpenProvider), isFalse);
    });

    group('presets', () {
      Future<void> pickMovieInPanel(WidgetTester tester) async {
        await openBar(tester);
        await tapInPanel(tester, find.text('Movie'));
        await tester.ensureVisible(find.text('Presets'));
        await tester.pump();
      }

      Future<void> saveMovies(WidgetTester tester, {String? name}) async {
        await pickMovieInPanel(tester);
        await tester.tap(find.text('Save preset...'));
        await tester.pump();
        if (name != null) {
          await tester.enterText(find.byType(EditableText).last, name);
        }
        await tester.tap(find.text('Save'));
        await tester.pump();
        await tester.pump();
      }

      testWidgets('with none saved, the panel says how to save one', (
        tester,
      ) async {
        await pumpScreen(tester, mixed);
        await openBar(tester);
        expect(find.textContaining('None yet'), findsOneWidget);
      });

      testWidgets('Save preset is pop while it can save and muted while it '
          'cannot', (tester) async {
        Color? ink() => tester
            .widget<Text>(
              find.descendant(of: panel, matching: find.text('Save preset...')),
            )
            .style
            ?.color;
        await pumpScreen(tester, mixed);
        await openBar(tester);
        expect(ink(), Tokens.inkMuted);
        libraryContainer(tester)
            .read(libraryFilterChoiceProvider.notifier)
            .toggle(FilterField.type, 'Movie');
        await tester.pump();
        expect(ink(), Tokens.pop);
      });

      testWidgets('Save preset works only while a filter is on', (
        tester,
      ) async {
        await pumpScreen(tester, mixed);
        await openBar(tester);
        await tester.tap(find.text('Save preset...'));
        await tester.pump();
        expect(find.text('Save'), findsNothing);
      });

      testWidgets('a saved preset is named for its filters and ticked while '
          'they are on', (tester) async {
        await pumpScreen(tester, mixed);
        await saveMovies(tester);
        expect(find.bySemanticsLabel(RegExp('^Movie, on')), findsOneWidget);
        await tester.tap(
          find.descendant(of: panel, matching: find.text('Clear all')),
        );
        await tester.pump();
        expect(find.bySemanticsLabel(RegExp('^Movie, on')), findsNothing);
      });

      testWidgets('a preset takes the place of the filters that are on, and '
          'comes off when clicked again', (tester) async {
        await pumpScreen(tester, mixed);
        await saveMovies(tester, name: 'Films');
        await tester.tap(
          find.descendant(of: panel, matching: find.text('Clear all')),
        );
        await tester.pump();
        // another filter on first; the preset replaces it
        libraryContainer(tester)
            .read(libraryFilterChoiceProvider.notifier)
            .toggle(FilterField.genre, 'Drama');
        await tester.pump();
        await tester.tap(find.text('Films'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(order(tester), ['Bravo']);
        expect(find.text('Type: Movie'), findsOneWidget);
        expect(find.text('Genre: Drama'), findsNothing);
        await tester.tap(find.text('Films'));
        await tester.pump();
        await tester.pump();
        expect(order(tester), hasLength(3));
      });

      testWidgets('the name shows what is left of its 40 characters as it is '
          'typed', (tester) async {
        await pumpScreen(tester, mixed);
        await pickMovieInPanel(tester);
        await tester.tap(find.text('Save preset...'));
        await tester.pump();
        expect(find.text('35 characters left'), findsOneWidget);
        await tester.enterText(find.byType(EditableText).last, 'A');
        await tester.pump();
        expect(find.text('39 characters left'), findsOneWidget);
        await tester.enterText(find.byType(EditableText).last, 'A' * 41);
        await tester.pump();
        expect(find.text('0 characters left'), findsOneWidget);
      });

      testWidgets('a name another preset has is refused, and the same filters '
          'cannot be saved twice', (tester) async {
        await pumpScreen(tester, mixed);
        await saveMovies(tester, name: 'Films');
        // these filters are a preset now
        await tester.tap(find.text('Save preset...'));
        await tester.pump();
        expect(find.text('Save'), findsNothing);
        libraryContainer(tester)
            .read(libraryFilterChoiceProvider.notifier)
            .toggle(FilterField.genre, 'Drama');
        await tester.pump();
        await tester.tap(find.text('Save preset...'));
        await tester.pump();
        await tester.enterText(find.byType(EditableText).last, 'films');
        await tester.tap(find.text('Save'));
        await tester.pump();
        expect(find.text('Another preset has this name.'), findsOneWidget);
        await tester.enterText(find.byType(EditableText).last, 'Dramas');
        await tester.pump();
        expect(find.text('Another preset has this name.'), findsNothing);
      });

      testWidgets('a name too long for a phone still shows, cut short', (
        tester,
      ) async {
        await pumpScreen(tester, mixed, size: const Size(360, 800));
        final longest = 'L' * presetNameMax;
        await libraryContainer(tester)
            .read(libraryPresetsProvider.notifier)
            .add(longest, const LibraryFilter().toggle(FilterField.type, 'TV'));
        await openBar(tester);
        expect(find.text(longest), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('the pencil renames a preset; the X asks, then deletes it '
          'and leaves the filters on', (tester) async {
        await pumpScreen(tester, mixed);
        await saveMovies(tester, name: 'Films');
        // the name takes the focus, so Escape cancels it and not the panel
        await tester.tap(find.bySemanticsLabel('Rename Films'));
        await tester.pump();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        expect(find.byType(PresetNameEditor), findsNothing);
        expect(panel, findsOneWidget);
        await tester.tap(find.bySemanticsLabel('Rename Films'));
        await tester.pump();
        await tester.enterText(find.byType(EditableText).last, 'Movies');
        await tester.tap(find.text('Rename'));
        await tester.pump();
        expect(find.text('Movies'), findsWidgets);
        await tester.tap(find.bySemanticsLabel('Delete Movies'));
        await tester.pump();
        expect(find.textContaining('Delete “Movies”?'), findsOneWidget);
        await tester.tap(find.text('Delete'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.textContaining('None yet'), findsOneWidget);
        expect(find.text('Type: Movie'), findsOneWidget);
      });

      testWidgets('a right click on a preset gives Rename, then Delete in red '
          'last, and the panel stays open', (tester) async {
        await pumpScreen(tester, mixed);
        await saveMovies(tester, name: 'Films');
        await tester.tapAt(
          tester.getCenter(find.text('Films')),
          buttons: kSecondaryMouseButton,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pump();
        await tester.pump();
        final rename = find.text('Rename');
        final delete = find.text('Delete');
        expect(
          tester.getTopLeft(delete).dy,
          greaterThan(tester.getTopLeft(rename).dy),
        );
        expect(tester.widget<Text>(delete).style?.color, Tokens.red);
        await tester.tap(delete);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(panel, findsOneWidget);
        expect(find.textContaining('Delete “Films”?'), findsOneWidget);
      });

      testWidgets('a name being saved goes once the filters are cleared from '
          'outside', (tester) async {
        await pumpScreen(tester, mixed);
        await pickMovieInPanel(tester);
        await tester.tap(find.text('Save preset...'));
        await tester.pump();
        expect(find.text('Save'), findsOneWidget);
        libraryContainer(tester)
            .read(libraryFilterChoiceProvider.notifier)
            .clearAll();
        await tester.pump();
        expect(find.text('Save'), findsNothing);
        expect(find.textContaining('None yet'), findsOneWidget);
      });

      testWidgets('on a phone a long press gives the menu, and Rename in it '
          'leaves the sheet open', (tester) async {
        await pumpScreen(tester, mixed, size: const Size(360, 740));
        await saveMovies(tester, name: 'Films');
        await tester.longPress(find.text('Films'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Rename'));
        await tester.pumpAndSettle();
        expect(panel, findsOneWidget);
        expect(find.byType(PresetNameEditor), findsOneWidget);
      });

      testWidgets('a long press on a preset gives the same menu', (
        tester,
      ) async {
        await pumpScreen(tester, mixed);
        await saveMovies(tester, name: 'Films');
        await tester.longPress(find.text('Films'));
        await tester.pump();
        await tester.pump();
        await tester.tap(find.text('Rename'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Rename'), findsOneWidget);
        expect(find.byType(PresetNameEditor), findsOneWidget);
      });
    });
  });

  group('grid Display', () {
    testWidgets('Reset is dimmed until Display is changed, and puts this '
        'view back', (tester) async {
      await pumpScreen(tester, sample);
      await openDisplay(tester);
      VoidCallback? reset() => tester
          .widget<TextAction>(find.widgetWithText(TextAction, 'Reset'))
          .onPressed;
      expect(reset(), isNull);
      await tester.tap(
        find.descendant(
          of: find.byType(DisplayPanel),
          matching: find.text('MAL'),
        ),
      );
      await tester.pump();
      expect(reset(), isNotNull);
      await tester.tap(find.text('Reset'));
      await tester.pump();
      expect(reset(), isNull);
      expect(
        tester.widget<DisplayPanel>(find.byType(DisplayPanel)).shown,
        const GridDisplay().shown,
      );
    });

    testWidgets('MAL on a card is on the small line under its name', (
      tester,
    ) async {
      await pumpScreen(tester, sample);
      expect(find.byType(MalScoreLine), findsNothing);
      await openDisplay(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(DisplayPanel),
          matching: find.text('MAL'),
        ),
      );
      await tester.pump();
      expect(
        find.descendant(
          of: find.byType(LibraryGridCard),
          matching: find.byType(MalScoreLine),
        ),
        findsWidgets,
      );
    });

    testWidgets('Across: the first open keeps how many fit, Auto grays the '
        'slider out and it never moves with the window, turning Auto off '
        'starts there, and the slider runs from fewer to more', (tester) async {
      await pumpScreen(tester, sample, size: const Size(1100, 800));
      double cardWidth() =>
          tester.getSize(find.byType(LibraryGridCard).first).width;
      final auto = cardWidth();
      await openDisplay(tester);
      await tester.pump();
      final panel = find.byType(DisplayPanel);
      AcrossGroup across() =>
          tester.widget<AcrossGroup>(find.byType(AcrossGroup));
      GridDisplay display() => across().display;
      final slider = find.byType(StepSlider);
      int sliderAt() => tester.widget<StepSlider>(slider).index;
      final shown = across().perRow;
      expect(display().count, shown);
      expect(tester.widget<StepSlider>(slider).onChanged, isNull);
      final kept = sliderAt();
      // a wider window: Auto fits more, the grayed slider stays put. A
      // resize closes the panel, so it is opened again each time
      Future<void> resizeTo(Size size) async {
        tester.view.physicalSize = size;
        await tester.pump();
        await tester.pump();
        if (panel.evaluate().isEmpty) await openDisplay(tester);
        await tester.pump();
      }

      await resizeTo(const Size(1800, 800));
      expect(across().perRow, greaterThan(shown));
      expect(sliderAt(), kept);
      await resizeTo(const Size(1100, 800));
      // a tap on the grayed-out slider changes nothing
      var box = tester.getRect(slider);
      await tester.tapAt(Offset(box.left + 1, box.center.dy));
      await tester.pump();
      expect(display().perRow, isNull);
      await tester.tap(find.text('Auto'));
      await tester.pump();
      expect(display().perRow, shown);
      expect(cardWidth(), auto);
      // the far left is the fewest cards, so the widest
      box = tester.getRect(slider);
      await tester.tapAt(Offset(box.left + 1, box.center.dy));
      await tester.pump();
      expect(display().perRow, display().fewestPerRow);
      expect(cardWidth(), greaterThan(auto));
      await tester.tapAt(Offset(box.right - 1, box.center.dy));
      await tester.pump();
      expect(display().perRow, display().mostPerRow);
      await tester.tap(find.text('Auto'));
      await tester.pump();
      expect(display().perRow, isNull);
      expect(display().count, display().mostPerRow);
      expect(cardWidth(), auto);
    });

    testWidgets('a set count is kept when the window is resized; the cards '
        'grow or shrink to keep it', (tester) async {
      await pumpScreen(tester, sample, size: const Size(1100, 800));
      final container = libraryContainer(tester);
      final grid = container.read(
        libraryGridDisplayChoiceProvider(wide: false).notifier,
      );
      await grid.setCount(3);
      await grid.setAuto(false);
      await tester.pump();
      double cardWidth() =>
          tester.getSize(find.byType(LibraryGridCard).first).width;
      double across() =>
          tester.getRect(find.byType(LibraryGridCard).at(2)).top -
          tester.getRect(find.byType(LibraryGridCard).first).top;
      final narrow = cardWidth();
      // the third card is still on the first line, the fourth is not
      expect(across(), 0);
      // tall enough that the bigger cards' second line is still built
      tester.view.physicalSize = const Size(1600, 2400);
      await tester.pump();
      await tester.pump();
      expect(cardWidth(), greaterThan(narrow));
      expect(across(), 0);
      expect(
        tester.getRect(find.byType(LibraryGridCard).at(3)).top,
        greaterThan(tester.getRect(find.byType(LibraryGridCard).first).top),
      );
      expect(
        container
            .read(libraryGridDisplayChoiceProvider(wide: false))
            .value!
            .perRow,
        3,
      );
    });

    testWidgets('turning Auto off never changes the cards', (tester) async {
      await pumpScreen(tester, sample, size: const Size(600, 800));
      final width = tester.getSize(find.byType(LibraryGridCard).first).width;
      await openDisplay(tester);
      await tester.tap(find.text('Auto'));
      await tester.pump();
      expect(tester.getSize(find.byType(LibraryGridCard).first).width, width);
      expect(tester.widget<AcrossGroup>(find.byType(AcrossGroup)).perRow, 3);
    });
  });

  group('the top\'s panels', () {
    final many = [
      for (var i = 0; i < 60; i++)
        listedRow('r$i', 'watching', name: 'Title $i', addedAt: i),
    ];

    Future<void> wheel(WidgetTester tester, Offset at) async {
      final mouse = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(mouse.hover(at));
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, 400)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
    }

    double firstCardTop(WidgetTester tester) =>
        tester.getRect(find.byType(LibraryGridCard).first).top;

    testWidgets('the wheel scrolls the rows under an open Display, which '
        'stays open', (tester) async {
      await pumpScreen(tester, many);
      final before = firstCardTop(tester);
      await openDisplay(tester);
      await wheel(tester, const Offset(550, 600));
      expect(firstCardTop(tester), lessThan(before));
      expect(find.byType(DisplayPanel), findsOneWidget);
    });

    testWidgets('the wheel scrolls the rows beside the open Filter panel, '
        'which stays open', (tester) async {
      await pumpScreen(tester, many);
      await tester.tap(find.byType(LibraryFilterKey));
      await tester.pump();
      await tester.pump();
      final before = firstCardTop(tester);
      await wheel(tester, const Offset(300, 700));
      expect(firstCardTop(tester), lessThan(before));
      expect(find.byType(FilterPanel), findsOneWidget);
    });

    testWidgets('a click on a title only closes Display, the next opens it', (
      tester,
    ) async {
      await pumpScreen(tester, sample);
      await openDisplay(tester);
      await tester.tap(find.text('Alpha'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(DisplayPanel), findsNothing);
      expect(opened, isEmpty);
      await tester.tap(find.text('Alpha'));
      await tester.pump();
      expect(opened, ['Alpha']);
    });

    testWidgets('with Display open a tick on a row only closes Display', (
      tester,
    ) async {
      await pumpScreen(tester, sample);
      await showList(tester);
      await openDisplay(tester);
      await tester.tap(find.byType(AppCheckbox).last, warnIfMissed: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(DisplayPanel), findsNothing);
      expect(edits.calls, isEmpty);
      expect(opened, isEmpty);
    });

    testWidgets('with Display open one click on Filter opens Filter', (
      tester,
    ) async {
      await pumpScreen(tester, sample);
      await openDisplay(tester);
      await tester.tap(find.byType(LibraryFilterKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(DisplayPanel), findsNothing);
      expect(find.byType(FilterPanel), findsOneWidget);
    });

    testWidgets('in a window with sheets Shift F takes the place of an open '
        'Display, and Quick search closes it', (tester) async {
      await pumpScreen(
        tester,
        sample,
        keys: true,
        size: const Size(520, 800),
        overrides: [quickSearchProvider.overrideWith(_OpensWithoutReading.new)],
      );
      Future<void> settle() async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump(const Duration(milliseconds: 600));
      }

      Future<void> shiftWith(LogicalKeyboardKey key) async {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyEvent(key);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await settle();
      }

      await shiftWith(LogicalKeyboardKey.keyV);
      expect(find.byType(DisplayPanel), findsOneWidget);
      await shiftWith(LogicalKeyboardKey.keyF);
      expect(find.byType(DisplayPanel), findsNothing);
      expect(find.byType(FilterPanel), findsOneWidget);
      await shiftWith(LogicalKeyboardKey.keyF);
      expect(find.byType(FilterPanel), findsNothing);

      await shiftWith(LogicalKeyboardKey.keyV);
      libraryContainer(tester).read(quickSearchProvider.notifier).open();
      await settle();
      expect(find.byType(DisplayPanel), findsNothing);
    });

    testWidgets('Display opens with the filters beside the page, and shuts as '
        'they come or go', (tester) async {
      await pumpScreen(tester, sample, keys: true);
      Future<void> press(LogicalKeyboardKey key) async {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyEvent(key);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();
      }

      await press(LogicalKeyboardKey.keyF);
      expect(find.byType(FilterPanel), findsOneWidget);
      await press(LogicalKeyboardKey.keyV);
      expect(find.byType(DisplayPanel), findsOneWidget);
      expect(find.byType(FilterPanel), findsOneWidget);
      await press(LogicalKeyboardKey.keyF);
      expect(find.byType(FilterPanel), findsNothing);
      expect(find.byType(DisplayPanel), findsNothing);
    });
  });

  testWidgets('the heading shows the status and its count', (tester) async {
    await pumpScreen(tester, sample);
    final switcher = tester.widget<HeadingSwitcher>(heading);
    expect(switcher.current, 'All');
    expect(switcher.count, '4');
  });

  testWidgets('the menu lists every status with its count', (tester) async {
    await pumpScreen(tester, sample);
    await tester.tap(switcherButton);
    await tester.pump();
    for (final (name, count) in [
      ('All', '4'),
      ('Watching', '1'),
      ('Planned', '1'),
      ('Completed', '1'),
      ('On hold', '1'),
      ('Dropped', '0'),
    ]) {
      expect(find.descendant(of: menu, matching: find.text(name)), findsOne);
      // the count in the column on the right (All's also shows in the heading)
      expect(
        find.descendant(of: menu, matching: find.text(count)),
        findsWidgets,
      );
    }
    expect(find.text('Alt + 1 to 6 switches without opening'), findsOneWidget);
  });

  testWidgets('the heading menu opens on a click, never on a hover', (
    tester,
  ) async {
    await pumpScreen(tester, sample);
    final mouse = await hoverMouse(tester);
    await mouse.moveTo(tester.getCenter(switcherButton));
    await tester.pump(const Duration(milliseconds: 500));
    expect(menu, findsNothing);
    await tester.tap(switcherButton);
    await tester.pump();
    expect(menu, findsOneWidget);
  });

  testWidgets('in a small window Find opens into the room left and the keys '
      'beside it keep their size', (tester) async {
    await pumpScreen(tester, sample, size: const Size(960, 600));
    Size key() => tester.getSize(find.byType(LibrarySortKey));
    final before = key();
    final filterBefore = tester.getSize(find.byType(LibraryFilterKey));
    await tester.tap(find.bySemanticsLabel('Find'));
    await tester.pump();
    await tester.pump(Tokens.motionSlide);
    await tester.pump(Tokens.motionSlide);
    expect(key(), before);
    expect(tester.getSize(find.byType(LibraryFilterKey)), filterBefore);
    final field = tester.getRect(find.byType(FindField));
    expect(field.width, lessThanOrEqualTo(Tokens.findFieldWidth + 0.01));
    expect(
      field.right,
      lessThanOrEqualTo(tester.getRect(find.byType(LibrarySortKey)).left),
    );
  });

  testWidgets('on a phone the magnifier is whole, and Find takes the row while '
      'it is open', (tester) async {
    await pumpScreen(tester, sample, size: const Size(380, 760));
    final field = find.byType(LibraryFind);
    expect(tester.getSize(field), const Size.square(Tokens.controlHeight));
    final sort = tester.getSize(find.byType(LibrarySortKey));
    await tester.tap(find.bySemanticsLabel('Find'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.getSize(field).width, greaterThan(300));
    // it has the keyboard, whatever had it before
    expect(tester.testTextInput.hasAnyClients, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.getSize(field), const Size.square(Tokens.controlHeight));
    expect(tester.getSize(find.byType(LibrarySortKey)), sort);
  });

  testWidgets('words the status has nothing for are looked for in the others, '
      'then in all anime', (tester) async {
    final asked = <String>[];
    await pumpScreen(tester, [
      listedRow('a', 'watching', name: 'Alpha'),
      listedRow('b', 'completed', name: 'Bravo'),
    ], onSearch: asked.add);
    await choose(tester, 'Watching');
    await tester.tap(find.bySemanticsLabel('Find'));
    await tester.pump();
    await tester.enterText(find.byType(EditableText), 'bra');
    await tester.pump();
    await tester.pump();
    expect(find.text('Nothing in Watching matches.'), findsOneWidget);
    expect(find.text('Search all anime'), findsNothing);
    await tester.tap(find.text('Show all 1'));
    await tester.pumpAndSettle();
    expect(order(tester), ['Bravo']);
    await tester.enterText(find.byType(EditableText), 'zzz');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search all anime'));
    expect(asked, ['zzz']);
  });

  testWidgets('Find narrows the rows and the counts follow it', (tester) async {
    await pumpScreen(tester, sample);
    expect(find.byType(FindField), findsNothing);
    await tester.tap(find.bySemanticsLabel('Find'));
    await tester.pump();
    expect(find.byType(FindField), findsOneWidget);
    expect(find.text('Search your library'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'bra');
    await tester.pump();
    await tester.pump();
    expect(order(tester), ['Bravo']);
    expect(tester.widget<HeadingSwitcher>(heading).count, '1');
    await tester.enterText(find.byType(EditableText), 'zzz');
    await tester.pump();
    await tester.pump();
    expect(find.text('Nothing matches that.'), findsOneWidget);
    Future<void> escape() async {
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      await tester.pump(Tokens.motionSlide);
      await tester.pump(Tokens.motionSlide);
      await tester.pump();
    }

    // the first Escape empties the field, which stays open with the keyboard
    // in it, and the rows come back
    await escape();
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.controller.text, '');
    expect(field.focusNode.hasFocus, isTrue);
    expect(order(tester).length, 4);
    // the second slides it shut
    await escape();
    expect(find.byType(FindField), findsNothing);
    expect(order(tester).length, 4);
  });

  testWidgets('keys 1 to 4 and + act on the row under the pointer', (
    tester,
  ) async {
    await pumpScreen(tester, sample, keys: true);
    final mouse = await hoverOver(tester, find.text('Alpha'));
    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await tester.pump();
    expect(edits.calls, ['status a completed']);
    await pressPlus(tester);
    await tester.pump();
    expect(edits.calls.last, 'episode a');
    // with the pointer off every row, nothing is touched
    await mouse.moveTo(const Offset(5, 5));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.pump();
    expect(edits.calls.length, 2);
  });

  testWidgets('a row that went from under a still pointer takes no key', (
    tester,
  ) async {
    await pumpScreen(tester, [
      listedRow('a', 'watching', name: 'Alpha', addedAt: 2),
      listedRow('b', 'plan_to_watch', name: 'Bravo', addedAt: 1),
    ], keys: true);
    await hoverOver(tester, find.text('Alpha'));
    final container = libraryContainer(tester);
    expect(container.read(libraryHoveredRowProvider), 'a');
    container
        .read(libraryTabChoiceProvider.notifier)
        .select(LibraryTab.dropped);
    await tester.pump();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await tester.pump();
    expect(edits.calls, isEmpty);
    // the same row drawn anew under it does
    container.read(libraryTabChoiceProvider.notifier).select(LibraryTab.all);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(container.read(libraryHoveredRowProvider), 'a');
    container
        .read(libraryTabChoiceProvider.notifier)
        .select(LibraryTab.watching);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(container.read(libraryHoveredRowProvider), 'a');
  });

  testWidgets('typing digits into Find does not set a status', (tester) async {
    await pumpScreen(tester, sample, keys: true);
    await tester.tap(find.bySemanticsLabel('Find'));
    await tester.pump();
    await tester.enterText(find.byType(EditableText), '2');
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.pump();
    expect(edits.calls, isEmpty);
  });

  testWidgets('Find opens on a click, never on a hover', (tester) async {
    await pumpScreen(tester, sample);
    final mouse = await hoverMouse(tester);
    await mouse.moveTo(tester.getCenter(find.bySemanticsLabel('Find')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(FindField), findsNothing);
    await tester.tap(find.bySemanticsLabel('Find'));
    await tester.pump();
    expect(find.byType(FindField), findsOneWidget);
  });

  testWidgets('the top stays where it is as either layout scrolls', (
    tester,
  ) async {
    final many = [
      for (var i = 0; i < 60; i++)
        listedRow('r$i', 'watching', name: 'Title $i'),
    ];
    await pumpScreen(tester, many);
    await showList(tester);
    final bar = find.byType(LibraryListHeader);
    final top = find.byType(LibraryTop);
    // the scrollbar's track runs the page's full height, under the top
    double trackTop() =>
        MediaQuery.paddingOf(tester.element(find.byType(Scrollable).first)).top;
    final height = LibraryTop.height(list: true);
    expect(tester.getTopLeft(bar).dy, LibraryTop.headingHeight);
    expect(tester.getSize(top).height, height);
    expect(trackTop(), 0);
    // the scrim's solid colour as drawn, its alpha the share it is in
    double scrim() =>
        ((tester
                        .widget<DecoratedBox>(
                          find
                              .descendant(
                                of: top,
                                matching: find.byType(DecoratedBox),
                              )
                              .first,
                        )
                        .decoration
                    as BoxDecoration)
                .gradient!
                .colors
                .first)
            .a;
    expect(tester.widget<LibraryTop>(top).lift.value, 0);
    expect(scrim(), 0);
    // it comes in with the first pixels under it, whole by Tokens.topRamp
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    position.jumpTo(Tokens.topRamp / 2);
    await tester.pump();
    expect(scrim(), closeTo(0.5 * Tokens.ground.a, 0.01));
    position.jumpTo(Tokens.topRamp);
    await tester.pump();
    expect(scrim(), Tokens.ground.a);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
    await tester.pump();
    expect(tester.getTopLeft(bar).dy, LibraryTop.headingHeight);
    expect(tester.getSize(top).height, height);
    expect(trackTop(), 0);
    expect(tester.widget<LibraryTop>(top).lift.value, 1);
  });

  for (final layout in ['grid', 'list']) {
    testWidgets(
      'in $layout view the scrollbar runs the full height, and its thumb '
      'follows the pointer at one rate',
      (tester) async {
        final many = [
          for (var i = 0; i < 300; i++)
            listedRow('r$i', 'watching', name: 'Title $i'),
        ];
        await pumpScreen(tester, many, appScrolling: true);
        if (layout == 'list') await showList(tester);
        final position = tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position;
        // the thumb rests in the middle of the track when half way down, wherever
        // the track starts, so it can be taken there, clear of the top
        position.jumpTo(position.maxScrollExtent / 2);
        // the scrollbar fades in once it has the list's length
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        final middle = tester.getSize(find.byType(LibraryScreen)).height / 2;
        final drag = await tester.startGesture(
          Offset(1100 - Tokens.scrollbarWidth / 2, middle),
          kind: PointerDeviceKind.mouse,
        );
        await tester.pump();
        final start = position.pixels;
        await drag.moveBy(const Offset(0, 1));
        await tester.pump();
        final perPixel = position.pixels - start;
        await drag.moveBy(const Offset(0, 40));
        await tester.pump();
        final after = (position.pixels - start - perPixel) / 40;
        await drag.up();
        await tester.pump();
        // the thumb follows the pointer at one rate, so it never jumps off
        // it; a click on the track would page once
        expect(perPixel, greaterThan(0));
        expect(after, closeTo(perPixel, perPixel * 0.02));
      },
      variant: TargetPlatformVariant.only(TargetPlatform.windows),
    );
  }

  testWidgets('a new status starts the list at the top', (tester) async {
    final many = [
      for (var i = 0; i < 60; i++)
        listedRow('r$i', 'watching', name: 'Title $i'),
    ];
    await pumpScreen(tester, many);
    await showList(tester);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
    await tester.pump();
    expect(find.text('Title 0'), findsNothing);
    await tester.tap(
      find.descendant(
        of: find.byType(HeadingSwitcher),
        matching: find.byType(Pressable),
      ),
    );
    await tester.pump();
    await tester.tap(
      find.descendant(of: menu, matching: find.text('Watching')),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Title 0'), findsOneWidget);
  });

  testWidgets('a grid card fits its two lines of text at 150%', (tester) async {
    for (final width in [400.0, 1100.0]) {
      await pumpScreen(tester, sample, size: Size(width, 800), textScale: 1.5);
      // past the fade in, so the cards are painted and an overflow reported
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(LibraryGridCard), findsWidgets);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('a status keeps only its own rows', (tester) async {
    await pumpScreen(tester, sample);
    expect(find.byType(LibraryGridCard), findsNWidgets(4));
    await choose(tester, 'Planned');
    expect(find.byType(LibraryGridCard), findsOneWidget);
    expect(find.text('Bravo'), findsOneWidget);
    expect(tester.widget<HeadingSwitcher>(heading).current, 'Planned');
  });

  testWidgets('the list view names its columns on one bar; a caption sorts '
      'first order, then flips back and forth', (tester) async {
    await pumpScreen(tester, [
      listedRow('a', 'watching', name: 'Alpha', addedAt: 1, score: 5),
      listedRow('b', 'watching', name: 'Bravo', addedAt: 3, score: 9),
      listedRow('c', 'watching', name: 'Charlie', addedAt: 2),
    ]);
    await showList(tester);
    expect(find.byType(LibraryListHeader), findsOneWidget);
    List<String> names() => [
      for (final r in tester.widgetList<LibraryListRow>(
        find.byType(LibraryListRow),
      ))
        r.row.name,
    ];
    // Recent
    expect(names(), ['Bravo', 'Charlie', 'Alpha']);
    Future<void> click(String caption) async {
      await tester.tap(
        find.descendant(
          of: find.byType(LibraryListHeader),
          matching: find.text(caption),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    await click('Your score');
    // highest first, and not scored goes last either way
    expect(names(), ['Bravo', 'Alpha', 'Charlie']);
    await click('Your score');
    expect(names(), ['Alpha', 'Bravo', 'Charlie']);
    await click('Your score');
    expect(names(), ['Bravo', 'Alpha', 'Charlie']);
  });

  testWidgets('the Sort key sorts both layouts; a row flips the sort in use, '
      'and the two orders set its direction', (tester) async {
    // tall, so every group of the Name view is built
    await pumpScreen(tester, sample, size: const Size(1100, 3000));
    // Recent: the newest change first
    expect(order(tester).first, 'Delta');
    final sortKey = find.bySemanticsLabel(RegExp('^Sort, '));
    expect(
      find.bySemanticsLabel(RegExp('^Sort, Recent, Newest first')),
      findsOneWidget,
    );
    await tester.tap(sortKey);
    await tester.pump();
    final panel = find.byType(AppMenu);
    await tester.tap(find.descendant(of: panel, matching: find.text('Name')));
    await tester.pump();
    expect(order(tester), ['Alpha', 'Bravo', 'Charlie', 'Delta']);
    expect(find.text('A to Z'), findsOneWidget);
    await tester.tap(find.text('Z to A'));
    await tester.pump();
    expect(order(tester), ['Delta', 'Charlie', 'Bravo', 'Alpha']);
    await tester.tap(find.descendant(of: panel, matching: find.text('Name')));
    await tester.pump();
    expect(order(tester), ['Alpha', 'Bravo', 'Charlie', 'Delta']);
    await pressEscape(tester);
    // the list's captions read and set the same sort
    await showList(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(LibraryListHeader),
        matching: find.text('Episodes'),
      ),
    );
    await tester.pump();
    expect(
      find.bySemanticsLabel(RegExp('^Sort, Episodes, Most first')),
      findsOneWidget,
    );
  });

  testWidgets('A to Z has a heading and a strip letter for each initial', (
    tester,
  ) async {
    await pumpScreen(tester, sample, size: const Size(1100, 700));
    await pickName(tester);
    // heading and strip both carry the letter
    expect(find.text('A'), findsNWidgets(2));
    expect(find.text('Z'), findsOneWidget); // strip only: muted, no titles
    // a click on a letter in the strip scrolls its group into view
    expect(find.text('Delta'), findsNothing);
    await tester.tap(find.text('D').last);
    await tester.pump();
    await tester.pump();
    expect(find.text('Delta'), findsOneWidget);
    // so does typing the letter
    await tester.tap(find.text('A').last);
    await tester.pump();
    await tester.pump();
    expect(find.text('Alpha'), findsOneWidget);
  });

  testWidgets('each letter over the rows is a heading to a screen reader', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpScreen(tester, sample, size: const Size(1100, 700));
    await pickName(tester);
    expect(
      tester.getSemantics(find.text('A').first),
      isSemantics(isHeader: true, label: 'A'),
    );
    handle.dispose();
  });

  testWidgets('dragging along the strip scrubs, with a bubble on the letter', (
    tester,
  ) async {
    await pumpScreen(tester, sample, size: const Size(1100, 700));
    await pickName(tester);
    final drag = await tester.startGesture(
      tester.getCenter(find.text('A').last),
    );
    await tester.pump();
    expect(find.text('Alpha'), findsOneWidget);
    await drag.moveTo(tester.getCenter(find.text('D').last));
    await tester.pump();
    await tester.pump();
    // the page followed the pointer to D
    expect(find.text('Delta'), findsOneWidget);
    // and the bubble shows the letter: the strip, the heading and the bubble
    expect(find.text('D'), findsNWidgets(3));
    await drag.up();
    await tester.pump();
    expect(find.text('D'), findsNWidgets(2));
  });

  testWidgets('the list switch shows rows and is remembered', (tester) async {
    await pumpScreen(tester, sample);
    expect(find.byType(LibraryListRow), findsNothing);
    await showList(tester);
    expect(find.byType(LibraryListRow), findsNWidgets(4));
    final saved = (await SharedPreferences.getInstance()).getString(
      'library.layout',
    );
    expect(saved, 'list');
  });

  testWidgets('an empty library says so', (tester) async {
    await pumpScreen(tester, const []);
    expect(find.text('Your library is empty.'), findsOneWidget);
    expect(find.text('Go to Discover'), findsNothing);
  });

  testWidgets('an empty library offers every way to a first title', (
    tester,
  ) async {
    final asked = <String>[];
    await pumpScreen(
      tester,
      const [],
      onImport: () => asked.add('import'),
      onSignIn: () => asked.add('sign in'),
    );
    await tester.tap(find.text('Import a list'));
    await tester.tap(find.text('Sign in to Google Drive'));
    expect(asked, ['import', 'sign in']);
    expect(find.text('Search for a title'), findsOneWidget);
    expect(find.textContaining('No account is needed.'), findsOneWidget);
  });

  testWidgets('a tab with nothing in it says so', (tester) async {
    await pumpScreen(tester, [listedRow('a', 'watching')]);
    await choose(tester, 'Completed');
    expect(find.text('Nothing in Completed.'), findsOneWidget);
    expect(find.text('Your library is empty.'), findsNothing);
    await tester.tap(find.text('Show all 1'));
    await tester.pumpAndSettle();
    expect(order(tester), ['Title a']);
  });

  testWidgets('an empty tab does not blame the filters', (tester) async {
    await pumpScreen(tester, sample);
    final container = libraryContainer(tester);
    container
        .read(libraryFilterChoiceProvider.notifier)
        .toggle(FilterField.type, 'Movie');
    await tester.pump();
    expect(find.text('Clear filters'), findsOneWidget);
    container
        .read(libraryTabChoiceProvider.notifier)
        .select(LibraryTab.dropped);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Clear filters'), findsNothing);
    // no movie in any status
    expect(find.text('Nothing here.'), findsOneWidget);
  });

  testWidgets('by name a list loads with its first row where it will be', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'library.sort': 'name',
      'library.layout': 'list',
    });
    final loading = Completer<List<LibraryRow>>();
    await pumpLibraryShot(tester, rows: loading.future);
    await tester.pump(const Duration(seconds: 1));
    final cover = find.byWidgetPredicate(
      (widget) => widget is Skeleton && widget.width == Tokens.listCoverWidth,
    );
    final before = tester.getTopLeft(cover.first);
    loading.complete(sample);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.getTopLeft(find.byType(CoverView).first), before);
  });

  testWidgets('text at twice its size fits a short row', (tester) async {
    SharedPreferences.setMockInitialValues({
      'library.layout': 'list',
      'library.list.rowHeight': 'short',
    });
    await pumpScreen(tester, sample, textScale: 2);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LibraryListRow), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('while loading it shows neither rows nor a message', (
    tester,
  ) async {
    await pumpScreen(tester, null);
    expect(find.byType(LibraryGridCard), findsNothing);
    expect(find.text('Nothing here.'), findsNothing);
    expect(find.text('Your library is empty.'), findsNothing);
    expect(find.text('Library'), findsOneWidget);
  });

  testWidgets('right click opens the menu and a status is applied', (
    tester,
  ) async {
    await pumpScreen(tester, [listedRow('a', 'watching', name: 'Alpha')]);
    await openPanel(tester, 'Alpha');
    // the page is dimmed and the card drawn again above the dim, besides
    // the panel's own heading
    expect(find.byType(PageDim), findsOneWidget);
    expect(find.text('Alpha'), findsNWidgets(3));
    await tester.tap(statusKey('On hold'));
    await tester.pump();
    expect(edits.calls, ['status a onHold']);
    // the panel stays, so the change shows in it; Escape closes it
    expect(find.text('Open details'), findsOneWidget);
    await pressEscape(tester);
    expect(find.text('Open details'), findsNothing);
    expect(find.byType(PageDim), findsNothing);
  });

  testWidgets('the dim comes in on the panel spring, the card risen above '
      'it', (tester) async {
    await pumpScreen(tester, [listedRow('a', 'watching', name: 'Alpha')]);
    await tester.tap(find.text('Alpha'), buttons: kSecondaryButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 48));
    double dim() => tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: find.byType(PageDim),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;
    expect(dim(), inExclusiveRange(0, 1));
    await tester.pump(const Duration(milliseconds: 600));
    expect(dim(), 1);
    final risen = tester.widget<ScaleTransition>(
      find
          .ancestor(
            of: find.text('Alpha').at(1),
            matching: find.byType(ScaleTransition),
          )
          .first,
    );
    expect(risen.scale.value, greaterThan(1));
  });

  testWidgets('a click on the dim or a turn of the wheel closes the panel', (
    tester,
  ) async {
    await pumpScreen(tester, [listedRow('a', 'watching', name: 'Alpha')]);
    await openPanel(tester, 'Alpha');
    await tester.tapAt(const Offset(1000, 700));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Open details'), findsNothing);
    await openPanel(tester, 'Alpha');
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(mouse.hover(const Offset(1000, 700)));
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, 120)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Open details'), findsNothing);
  });

  testWidgets('the card copy stays on its card while the page scrolls under '
      'the closing panel', (tester) async {
    await pumpScreen(tester, [
      for (var i = 0; i < 40; i++)
        listedRow('$i', 'watching', name: 'Title $i'),
    ]);
    final card = find.text('Title 0');
    await tester.tap(card, buttons: kSecondaryButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(QuickPanel), findsOneWidget);
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(mouse.hover(const Offset(1000, 700)));
    // the first turn closes the panel, the next ones reach the page
    for (var i = 0; i < 3; i++) {
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, 120)));
      await tester.pump(const Duration(milliseconds: 16));
    }
    // the wheel glides the page
    await tester.pump(const Duration(milliseconds: 100));
    // the original card, the copy above the dim, the panel's heading
    final shown = card.evaluate().length;
    expect(shown, greaterThan(1), reason: 'still closing');
    final under = tester.getTopLeft(card.first);
    final copy = tester.getTopLeft(card.at(1));
    expect(under.dy, lessThan(200), reason: 'the page scrolled');
    expect((copy - under).distance, lessThan(Tokens.panelRiseMax));
  });

  testWidgets('the card under the dim fades out as its copy rises and back '
      'as it settles', (tester) async {
    await pumpScreen(tester, [listedRow('a', 'watching', name: 'Alpha')]);
    // the card's own fade, not one in the panel's layer
    double underDim() => tester
        .widget<LayerFade>(
          find
              .ancestor(
                of: find.byType(RowMarker),
                matching: find.byType(LayerFade),
              )
              .first,
        )
        .opacity
        .value;
    expect(underDim(), 1);
    await tester.tap(find.text('Alpha'), buttons: kSecondaryButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Open details'), findsOneWidget);
    expect(underDim(), closeTo(0, 0.05));

    await tester.tapAt(const Offset(1000, 700));
    await tester.pumpAndSettle();
    expect(find.text('Open details'), findsNothing);
    expect(underDim(), 1);
  });

  testWidgets('the card stays lit until its copy has settled back', (
    tester,
  ) async {
    await pumpScreen(tester, [listedRow('a', 'watching', name: 'Alpha')]);
    Iterable<bool> held() => tester
        .widgetList<LibraryGridCard>(find.byType(LibraryGridCard))
        .map((card) => card.held);
    await tester.tap(find.text('Alpha'), buttons: kSecondaryButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // closing: the card and its copy keep the ring while the copy settles
    await tester.tapAt(const Offset(1000, 700));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.byType(LibraryGridCard), findsNWidgets(2));
    expect(held(), everyElement(isTrue));

    // settled, with the pointer off the card, it lets go
    await tester.pumpAndSettle();
    expect(held(), [false]);
  });

  testWidgets('the panel opens beside the cover, 20% down it, wherever the '
      'click was', (tester) async {
    await pumpScreen(tester, [listedRow('a', 'watching', name: 'Alpha')]);
    final cover = tester.getRect(find.byType(CoverImage));
    await tester.tapAt(
      cover.bottomRight - const Offset(10, 10),
      buttons: kSecondaryButton,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final panel = tester.getRect(find.byType(QuickPanel));
    expect(panel.left, cover.right + Tokens.besideGap);
    expect(panel.top, closeTo(cover.top + cover.height * coverDrop, 0.5));
  });

  testWidgets('on a phone the panel is a sheet along the foot, full width', (
    tester,
  ) async {
    await pumpScreen(tester, [
      listedRow('a', 'watching', name: 'Alpha'),
    ], size: const Size(390, 800));
    await tester.tapAt(
      tester.getCenter(find.byType(CoverImage)),
      buttons: kSecondaryButton,
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final panel = tester.getRect(find.byType(QuickPanel));
    expect(panel.left, 0);
    expect(panel.width, 390);
    expect(panel.bottom, 800);
  });

  testWidgets('an edited row stays in its tab until the tab changes', (
    tester,
  ) async {
    var rows = [
      listedRow('a', 'watching', name: 'Alpha'),
      listedRow('b', 'plan_to_watch', name: 'Bravo'),
    ];
    await pumpScreen(tester, null, live: () => rows);
    await choose(tester, 'Planned');
    await tester.pump();
    expect(find.text('Bravo'), findsOneWidget);
    // the real edit would change the record; here the next read shows it
    rows = [rows.first, listedRow('b', 'completed', name: 'Bravo')];
    await openPanel(tester, 'Bravo');
    await tester.tap(statusKey('Completed'));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(edits.calls, ['status b completed']);
    await pressEscape(tester);
    expect(find.text('Bravo'), findsOneWidget);
    // leaving the tab lets it go
    await choose(tester, 'Watching');
    await choose(tester, 'Planned');
    expect(find.text('Bravo'), findsNothing);
  });

  testWidgets('an edited row keeps its place until the view changes', (
    tester,
  ) async {
    var rows = [
      listedRow('a', 'watching', name: 'Alpha', addedAt: 3),
      listedRow('b', 'watching', name: 'Bravo', addedAt: 2),
      listedRow('c', 'watching', name: 'Charlie', addedAt: 1),
    ];
    await pumpScreen(tester, null, live: () => rows);
    await showList(tester);
    double top(String name) => tester.getTopLeft(find.text(name)).dy;
    expect(
      top('Alpha') < top('Bravo') && top('Bravo') < top('Charlie'),
      isTrue,
    );
    // the save makes Charlie the newest change, which sorts it first
    rows = [
      rows[0],
      rows[1],
      listedRow('c', 'completed', name: 'Charlie', addedAt: 9),
    ];
    await openPanel(tester, 'Charlie');
    await tester.tap(statusKey('Completed'));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    await pressEscape(tester);
    expect(
      top('Alpha') < top('Bravo') && top('Bravo') < top('Charlie'),
      isTrue,
    );
    // leaving the tab lets it go to its place, the newest change first
    await choose(tester, 'Completed');
    await choose(tester, 'All');
    await tester.pump(const Duration(milliseconds: 300));
    expect(top('Charlie') < top('Alpha'), isTrue);
  });

  testWidgets('an edited row stays though a filter no longer takes it, until '
      'the filter changes', (tester) async {
    var rows = [
      listedRow('a', 'watching', name: 'Alpha'),
      listedRow('b', 'watching', name: 'Bravo'),
    ];
    await pumpScreen(tester, null, live: () => rows);
    final container = libraryContainer(tester);
    final filters = container.read(libraryFilterChoiceProvider.notifier);
    filters.setRange(FilterField.yourScore, const FilterRange(unrated: true));
    await tester.pump(const Duration(seconds: 1));
    expect(order(tester), hasLength(2));

    rows = [rows.first, listedRow('b', 'watching', name: 'Bravo', score: 8)];
    await editEntry(container.read, 'b', (actions) => actions.addEpisode('b'));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(find.text('Bravo'), findsOneWidget);
    // the count goes by the filter
    expect(
      find.descendant(of: heading, matching: find.text('1')),
      findsOneWidget,
    );

    filters.toggle(FilterField.type, 'TV');
    await tester.pump();
    expect(find.text('Bravo'), findsNothing);
    expect(find.text('Alpha'), findsOneWidget);
  });

  testWidgets('a row edited after a switch from far down a list leaves only a '
      'screen away', (tester) async {
    await pumpScreen(tester, [
      for (var i = 0; i < 60; i++)
        listedRow('r$i', 'watching', name: 'Title $i', addedAt: 60 - i),
    ]);
    await showList(tester);
    Future<void> scroll(double by) async {
      await tester.drag(find.byType(LibraryRowList), Offset(0, -by));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    await scroll(2000);
    final container = libraryContainer(tester);
    container
        .read(libraryTabChoiceProvider.notifier)
        .select(LibraryTab.watching);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await editEntry(
      container.read,
      'r0',
      (actions) => actions.addEpisode('r0'),
    );
    await tester.pump();
    await tester.pump();
    await scroll(60);
    expect(container.read(libraryKeptProvider), {'r0'});
    await scroll(900);
    expect(container.read(libraryKeptProvider), isEmpty);
  });

  testWidgets('the box completes, and unticking puts it back', (tester) async {
    await pumpScreen(tester, [
      listedRow('a', 'watching', name: 'Alpha'),
      listedRow('b', 'completed', name: 'Bravo'),
    ]);
    await showList(tester);
    final boxes = find.byType(AppCheckbox);
    expect(boxes, findsNWidgets(2));
    // both were changed at 0, so the order falls back to the title
    await tester.tap(boxes.at(0));
    await tester.pump();
    await tester.tap(boxes.at(1));
    await tester.pump();
    expect(edits.calls, ['status a completed', 'uncheck b']);
  });

  testWidgets('the three dots open the same panel, under themselves', (
    tester,
  ) async {
    await pumpScreen(tester, [listedRow('a', 'watching', name: 'Alpha')]);
    await showList(tester);
    // the three dots show only on hover
    expect(find.bySemanticsLabel('More'), findsNothing);
    await hoverMouse(tester, location: tester.getCenter(find.text('Alpha')));
    await tester.pump();
    final rowRect = tester.getRect(find.byType(LibraryListRow));
    final dots = tester.getRect(
      find.descendant(
        of: find.byType(LibraryListRow),
        matching: find.byType(IconSquareButton),
      ),
    );
    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pump();
    // the panel grows out of the dots on a spring
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Open details'), findsOneWidget);
    final panel = tester.getRect(find.byType(QuickPanel));
    // under the dots, not across the row at the name
    expect(panel.right, dots.right);
    expect(panel.top, rowRect.bottom + Tokens.space1);
    await tester.tap(statusKey('Completed'));
    await tester.pump();
    expect(edits.calls, ['status a completed']);
  });

  testWidgets('a right click anywhere on a list row opens its panel', (
    tester,
  ) async {
    await pumpScreen(tester, [listedRow('a', 'watching', name: 'Alpha')]);
    await showList(tester);
    final rowRect = tester.getRect(find.byType(LibraryListRow));
    // the bare end of the row, past the last column
    await tester.tapAt(
      Offset(rowRect.right - 4, rowRect.center.dy),
      buttons: kSecondaryButton,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Open details'), findsOneWidget);
  });

  testWidgets('opening Quick search closes the Library panel under it', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      [listedRow('a', 'watching', name: 'Alpha')],
      overrides: [quickSearchProvider.overrideWith(_OpensWithoutReading.new)],
    );
    await showList(tester);
    await tester.tap(find.text('Alpha'), buttons: kSecondaryButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Open details'), findsOneWidget);
    final container = libraryContainer(tester);
    container.read(quickSearchProvider.notifier).open();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Open details'), findsNothing);
  });

  testWidgets('Remove from list removes every season with undo and closes', (
    tester,
  ) async {
    await pumpScreen(tester, [
      listedRow('a', 'watching', name: 'Alpha', seasons: 2),
    ]);
    await tester.tap(find.text('Alpha'), buttons: kSecondaryButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Remove from list'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(edits.calls, ['remove later a-0,a-1']);
    expect(find.byType(QuickPanel), findsNothing);
  });

  testWidgets('Delete removes and Enter opens from the panel', (tester) async {
    await pumpScreen(tester, [listedRow('a', 'watching', name: 'Alpha')]);
    await tester.tap(find.text('Alpha'), buttons: kSecondaryButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(opened, ['Alpha']);
    await tester.tap(find.text('Alpha').first, buttons: kSecondaryButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(edits.calls, ['remove later a']);
  });

  testWidgets('the episode keys step the count back and on', (tester) async {
    await pumpScreen(tester, [listedRow('a', 'watching', name: 'Alpha')]);
    await tester.tap(find.text('Alpha'), buttons: kSecondaryButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.bySemanticsLabel('One episode more'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('One episode less'));
    await tester.pump();
    expect(edits.calls.first, 'episode a');
    expect(edits.calls.last, 'episode less a');
    expect(find.byType(QuickPanel), findsOneWidget);
  });

  testWidgets('focus stays inside the open panel, never on the card copy', (
    tester,
  ) async {
    await pumpScreen(tester, [listedRow('a', 'watching', name: 'Alpha')]);
    await showList(tester);
    await tester.tap(find.text('Alpha'), buttons: kSecondaryButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final outside = <String>[];
    for (var i = 0; i < 14; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final focus = FocusManager.instance.primaryFocus?.context;
      if (focus == null) {
        outside.add('none at step $i');
        continue;
      }
      var inside = false;
      focus.visitAncestorElements((e) {
        if (e.widget is QuickPanel) inside = true;
        return !inside;
      });
      if (!inside) outside.add('${focus.widget.runtimeType} at step $i');
    }
    expect(outside, isEmpty);
  });

  testWidgets('a window resize closes the open panel', (tester) async {
    await pumpScreen(tester, [listedRow('a', 'watching', name: 'Alpha')]);
    await tester.tap(find.text('Alpha'), buttons: kSecondaryButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(QuickPanel), findsOneWidget);
    tester.view.physicalSize = const Size(900, 700);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(QuickPanel), findsNothing);
  });

  testWidgets('+ leaves the row alone while the panel is open', (tester) async {
    await pumpScreen(tester, sample, keys: true);
    final mouse = await hoverOver(tester, find.text('Alpha'));
    await mouse.down(tester.getCenter(find.text('Alpha')));
    await mouse.up();
    await tester.tap(find.text('Alpha'), buttons: kSecondaryButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await pressPlus(tester);
    await tester.pump();
    expect(edits.calls, isEmpty);
  });

  testWidgets('a touchpad scroll closes the panel like the wheel', (
    tester,
  ) async {
    await pumpScreen(tester, [listedRow('a', 'watching', name: 'Alpha')]);
    await tester.tap(find.text('Alpha'), buttons: kSecondaryButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final pad = TestPointer(2, PointerDeviceKind.trackpad);
    await tester.sendEventToBinding(pad.panZoomStart(const Offset(1000, 700)));
    await tester.sendEventToBinding(
      pad.panZoomUpdate(const Offset(1000, 700), pan: const Offset(0, -80)),
    );
    await tester.sendEventToBinding(pad.panZoomEnd());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(QuickPanel), findsNothing);
  });

  testWidgets('a list row whose MAL score is pending asks for its title while '
      'it is on screen, a grid card does not', (tester) async {
    final asked = <int>[];
    final fill = detailOnScreenProvider(1, lane: Lane.screen).overrideWith((
      ref,
    ) async {
      asked.add(1);
    });
    final rows = [
      listedRow('a', 'watching', name: 'Alpha', scorePending: true),
      listedRow('b', 'watching', name: 'Bravo'),
    ];
    await pumpScreen(tester, rows, overrides: [fill]);
    expect(asked, isEmpty);
    await showList(tester);
    // both rows are malId 1; only the pending one watches
    expect(asked, [1]);
  });
}

/// Quick search that opens without reading the list, which the Library's
/// tests have no services for.
class _OpensWithoutReading extends QuickSearch {
  @override
  Future<void> open() async => state = const QuickState(open: true);
}
