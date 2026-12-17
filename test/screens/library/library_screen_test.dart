import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/screens/library/row_marker.dart';
import 'package:konsou/components/card_foot.dart';
import 'package:konsou/components/layer_fade.dart';
import 'package:konsou/components/mal_score_line.dart';
import 'package:konsou/screens/library/library_filter_key.dart';
import 'package:konsou/screens/library/library_sort_key.dart';
import 'package:konsou/icons/app_icon.dart';
import 'package:konsou/shell/window_config.dart';
import 'package:konsou/components/presence.dart';
import 'package:konsou/app/entry_actions.dart';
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
import 'package:konsou/design/tokens.dart';
import 'package:konsou/library/entry_edits.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/library/library_view.dart';
import 'package:konsou/screens/library/library_grid_card.dart';
import 'package:konsou/screens/library/library_list_row.dart';
import 'package:konsou/screens/library/library_screen.dart';
import 'package:konsou/screens/library/library_top.dart';
import 'package:konsou/screens/library/caption_funnel.dart';
import 'package:konsou/screens/library/grid_display_panel.dart';
import 'package:konsou/screens/library/list_display_panel.dart';
import 'package:konsou/library/filter_presets.dart';
import 'package:konsou/screens/library/filter_field_panel.dart';
import 'package:konsou/screens/library/filter_panel.dart';
import 'package:konsou/screens/library/filters_on_line.dart';
import 'package:konsou/library/library_display.dart';
import 'package:konsou/library/library_filter.dart';
import 'package:konsou/components/step_slider.dart';
import 'package:konsou/screens/library/library_list_header.dart';
import 'package:konsou/screens/library/list_columns.dart';
import 'package:konsou/screens/library/quick_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

LibraryRow row(
  String id,
  String status, {
  String? name,
  int addedAt = 0,
  int? score,
  int seasons = 1,
  bool scorePending = false,
  String type = 'tv',
  String startDate = '2023-01-01',
}) => LibraryRow(
  current: LibraryEntry(
    entryId: id,
    name: name ?? 'Title $id',
    status: EntryStatus.parse(status),
    episodesWatched: 2,
    addedAt: addedAt,
    changedAt: addedAt,
    score: score,
    malId: 1,
    hasDetails: true,
    episodes: 12,
    mediaType: type,
    startDate: startDate,
    scorePending: scorePending,
  ),
  entryIds: [for (var i = 0; i < seasons; i++) seasons == 1 ? id : '$id-$i'],
  addedAt: addedAt,
  changedAt: addedAt,
);

class FakeEdits implements EntryActions {
  final calls = <String>[];

  // the real actions reload the rows after every edit
  void Function()? reload;

  void _did(String call) {
    calls.add(call);
    reload?.call();
  }

  @override
  Future<EditResult> setStatus(String entryId, EntryStatus target) async {
    _did('status $entryId ${target.name}');
    return EditResult.done;
  }

  @override
  Future<EditResult> addEpisode(String entryId) async {
    _did('episode $entryId');
    return EditResult.done;
  }

  @override
  Future<EditResult> stepEpisodes(String entryId, int by) async {
    _did(by > 0 ? 'episode $entryId' : 'episode less $entryId');
    return EditResult.done;
  }

  @override
  Future<EditResult> setEpisodes(String entryId, int count) async {
    _did('episodes $entryId $count');
    return EditResult.done;
  }

  @override
  Future<EditResult> uncheck(String entryId) async {
    _did('uncheck $entryId');
    return EditResult.done;
  }

  @override
  Future<EditResult> rewatch(String entryId) async {
    _did('rewatch $entryId');
    return EditResult.done;
  }

  @override
  Future<void> remove(List<String> entryIds) async {
    _did('remove ${entryIds.join(',')}');
  }

  @override
  Future<void> removeWithUndo(List<String> entryIds) async {
    _did('remove later ${entryIds.join(',')}');
  }

  @override
  Future<EditResult> removeEpisode(String entryId) async {
    _did('episode less $entryId');
    return EditResult.done;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FakeEdits edits;
  late List<String> opened;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    edits = FakeEdits();
    opened = [];
  });

  Future<void> pumpScreen(
    WidgetTester tester,
    List<LibraryRow>? rows, {
    Size size = const Size(1100, 800),
    List<LibraryRow> Function()? live,
    bool keys = false,
    double textScale = 1,
    List<Override> overrides = const [],
    bool appScrolling = false,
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
          entryActionsProvider.overrideWith(
            (ref) => edits..reload = () => ref.invalidate(libraryRowsProvider),
          ),
          coverSavedProvider.overrideWith((ref) => const Stream.empty()),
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
    row('a', 'watching', name: 'Alpha', addedAt: 3, score: 5),
    row('b', 'plan_to_watch', name: 'Bravo', addedAt: 2, score: 9),
    row('c', 'completed', name: 'Charlie', addedAt: 1),
    row('d', 'on_hold', name: 'Delta', addedAt: 4),
    row('e', 'not_interested', name: 'Echo', addedAt: 5),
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
    final container = ProviderScope.containerOf(
      tester.element(find.byType(LibraryScreen)),
    );
    await container
        .read(libraryLayoutChoiceProvider.notifier)
        .select(LibraryLayout.list);
    await tester.pump();
    await tester.pump();
  }

  Future<void> openDisplay(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('Display'));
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
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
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

  testWidgets('the view key switches grid and list on a tap', (tester) async {
    await pumpScreen(tester, sample);
    expect(find.byType(LibraryGridCard), findsWidgets);
    await tester.tap(find.bySemanticsLabel('Grid view, tap to switch'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(LibraryListHeader), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('List view, tap to switch'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(LibraryGridCard), findsWidgets);
  });

  testWidgets('Shift V opens Display in the grid', (tester) async {
    await pumpScreen(tester, sample, keys: true);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    await tester.pump();
    expect(find.byType(GridDisplayPanel), findsOneWidget);
    // Escape closes it
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(find.byType(GridDisplayPanel), findsNothing);
  });

  testWidgets('a tap on the view key with Display open switches the layout', (
    tester,
  ) async {
    await pumpScreen(tester, sample);
    await openDisplay(tester);
    expect(find.byType(GridDisplayPanel), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Grid view, tap to switch').last);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(LibraryListHeader), findsOneWidget);
    // Display stays open and follows the layout
    expect(find.byType(GridDisplayPanel), findsNothing);
    expect(find.byType(ListDisplayPanel), findsOneWidget);
  });

  group('list Display', () {
    Future<void> openListDisplay(
      WidgetTester tester, {
      Size size = const Size(1100, 800),
    }) async {
      await pumpScreen(tester, sample, size: size);
      await showList(tester);
      await openDisplay(tester);
      expect(find.byType(ListDisplayPanel), findsOneWidget);
    }

    Finder inHeader(String text) => find.descendant(
      of: find.byType(LibraryListHeader),
      matching: find.text(text),
    );

    Finder chip(String text) => find.descendant(
      of: find.byType(ListDisplayPanel),
      matching: find.text(text),
    );

    testWidgets('a Properties chip adds or drops its column', (tester) async {
      // wide enough for every column in the test font
      await openListDisplay(tester, size: const Size(1600, 800));
      expect(inHeader('Type'), findsNothing);
      await tester.tap(chip('Type'));
      await tester.pump();
      expect(inHeader('Type'), findsOneWidget);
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
      row('a', 'watching', name: 'Alpha', startDate: '2010-04-01'),
      row('b', 'completed', name: 'Bravo', type: 'movie'),
      row('c', 'watching', name: 'Charlie', startDate: '2020-01-01'),
    ];

    // a field's row reads its name, then what is set
    Finder dropdown(String label) => find.bySemanticsLabel(RegExp('^$label, '));
    final panel = find.byType(FilterPanel);

    Future<void> openBar(WidgetTester tester) async {
      await tester.tap(find.byType(LibraryFilterKey));
      await tester.pump();
      await tester.pump();
      expect(panel, findsOneWidget);
    }

    Future<void> closePanel(WidgetTester tester) async {
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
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
      await tester.tap(dropdown('Type'));
      await tester.pump();
      await tester.tap(find.text('Movie'));
      await tester.pump();
      expect(panel, findsOneWidget);
      expect(
        find.descendant(of: panel, matching: find.text('1 of 3')),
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
      await tester.tap(dropdown('Year'));
      await tester.pump();
      await tester.enterText(find.byType(EditableText).first, '2015');
      await tester.pump();
      await closePanel(tester);
      expect(order(tester), unorderedEquals(['Bravo', 'Charlie']));
      await openBar(tester);
      expect(
        find.bySemanticsLabel(RegExp('^Year, 2015 or more')),
        findsOneWidget,
      );
    });

    testWidgets('the panel has every filter and no More', (tester) async {
      await pumpScreen(tester, mixed);
      await openBar(tester);
      for (final field in FilterField.values) {
        expect(
          find.descendant(
            of: panel,
            matching: dropdown(formatFilterField(field)),
          ),
          findsOneWidget,
        );
      }
      expect(find.bySemanticsLabel(RegExp('^More')), findsNothing);
    });

    testWidgets('a field opens its panel under its row, one at a time, and '
        'shuts it on a second click', (tester) async {
      await pumpScreen(tester, mixed);
      await openBar(tester);
      await tester.tap(dropdown('Type'));
      await tester.pump();
      expect(find.byType(FilterFieldPanel), findsOneWidget);
      expect(
        tester.getRect(find.byType(FilterFieldPanel)).top,
        moreOrLessEquals(tester.getRect(dropdown('Type')).bottom),
      );
      await tester.tap(dropdown('Year'));
      await tester.pump();
      expect(find.byType(FilterFieldPanel), findsOneWidget);
      expect(
        tester.getRect(find.byType(FilterFieldPanel)).top,
        moreOrLessEquals(tester.getRect(dropdown('Year')).bottom),
      );
      await tester.tap(dropdown('Year'));
      await tester.pump();
      expect(find.byType(FilterFieldPanel), findsNothing);
    });

    testWidgets('the panel lies over the rows and never moves them', (
      tester,
    ) async {
      await pumpScreen(tester, mixed);
      final before = tester.getTopLeft(find.text('Alpha'));
      await openBar(tester);
      expect(tester.getTopLeft(find.text('Alpha')), before);
      await closePanel(tester);
      await showList(tester);
      final row = tester.getTopLeft(find.text('Alpha'));
      await openBar(tester);
      expect(tester.getTopLeft(find.text('Alpha')), row);
    });

    testWidgets('a click on the rows or Escape closes the panel', (
      tester,
    ) async {
      await pumpScreen(tester, mixed, keys: true);
      await openBar(tester);
      await tester.tapAt(const Offset(300, 700));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(panel, findsNothing);
      // the click only closed the panel: no title opened
      expect(opened, isEmpty);
      await openBar(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(panel, findsNothing);
    });

    testWidgets('Shift F opens the panel under the Filter key with an arrow, '
        'wherever the rows are', (tester) async {
      final many = [
        for (var i = 0; i < 60; i++) row('r$i', 'watching', name: 'Title $i'),
      ];
      await pumpScreen(tester, many, keys: true);
      await showList(tester);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(panel).dy,
        tester.getBottomLeft(find.byType(LibraryFilterKey)).dy +
            Tokens.space1 +
            Tokens.popoverArrowHeight,
      );
    });

    Future<void> pickMovie(WidgetTester tester) async {
      await openBar(tester);
      await tester.tap(dropdown('Type'));
      await tester.pump();
      await tester.tap(find.text('Movie'));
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
      final filters = ProviderScope.containerOf(
        tester.element(find.byType(LibraryScreen)),
      ).read(libraryFilterChoiceProvider.notifier);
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
      final container = ProviderScope.containerOf(
        tester.element(find.byType(LibraryScreen)),
      );
      await container
          .read(libraryListDisplayChoiceProvider.notifier)
          .toggle(TitleProperty.year);
      await showList(tester);
      final header = find.byType(LibraryListHeader);
      for (final name in ['Episodes', 'MAL', 'Your score', 'Year']) {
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
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(header));
      await tester.pump();
      final caption = tester.getRect(
        find.descendant(of: header, matching: find.text('Episodes')),
      );
      final icon = find.descendant(
        of: find.ancestor(
          of: find.bySemanticsLabel(RegExp('^Filter Episodes')),
          matching: find.byType(CaptionFunnel),
        ),
        matching: find.byType(AppIcon),
      );
      expect(tester.getSize(icon), const Size.square(Tokens.text2));
      expect(tester.getCenter(icon).dy, closeTo(caption.center.dy, 0.5));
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
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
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
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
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
      ProviderScope.containerOf(tester.element(find.byType(LibraryScreen)))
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
        'and the panel keeps it and reads the same filter', (tester) async {
      final scored = [
        row('a', 'watching', name: 'Alpha', score: 3),
        row('b', 'watching', name: 'Bravo', score: 8),
      ];
      await pumpScreen(tester, scored, size: const Size(1400, 800));
      await showList(tester);
      await openBar(tester);
      for (final field in FilterField.values) {
        final name = formatFilterField(field);
        expect(
          find.descendant(of: panel, matching: dropdown(name)),
          findsOneWidget,
          reason: name,
        );
      }
      await closePanel(tester);
      await tester.tap(find.bySemanticsLabel(RegExp('^Filter Your score')));
      await tester.pump();
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.bySemanticsLabel('Raise From'));
        await tester.pump();
      }
      await closePanel(tester);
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
      await openBar(tester);
      expect(
        find.bySemanticsLabel(RegExp('^Your score, 5 or more')),
        findsOneWidget,
      );
    });

    testWidgets('a column the window drops takes its funnel with it', (
      tester,
    ) async {
      await pumpScreen(tester, mixed, size: const Size(560, 800));
      await showList(tester);
      await openBar(tester);
      for (final name in ['MAL score', 'Your score']) {
        expect(
          find.descendant(of: panel, matching: dropdown(name)),
          findsOneWidget,
        );
      }
      // and no caption is left to filter them from
      expect(find.bySemanticsLabel(RegExp('^Filter MAL')), findsNothing);
    });

    testWidgets('Your score steps instead of taking typing', (tester) async {
      final scored = [
        row('a', 'watching', name: 'Alpha', score: 3),
        row('b', 'watching', name: 'Bravo', score: 8),
        row('c', 'watching', name: 'Charlie'),
      ];
      await pumpScreen(tester, scored);
      await openBar(tester);
      await tester.tap(dropdown('Your score'));
      await tester.pump();
      expect(find.byType(EditableText), findsNothing);
      Finder key(String label) => find.bySemanticsLabel(label);
      // 1 is the lowest, so From cannot go lower
      await tester.tap(key('Lower From'));
      await tester.pump();
      expect(dropdown('Your score'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Your score, Any')), findsOneWidget);
      for (var i = 0; i < 4; i++) {
        await tester.tap(key('Raise From'));
        await tester.pump();
      }
      expect(
        find.bySemanticsLabel(RegExp('^Your score, 5 or more')),
        findsOneWidget,
      );
      await tester.tap(find.text('Unrated only'));
      await tester.pump();
      await closePanel(tester);
      expect(order(tester), ['Charlie']);
      await openBar(tester);
      expect(
        find.bySemanticsLabel(RegExp('^Your score, Unrated')),
        findsOneWidget,
      );
    });

    testWidgets('a typed year past the list is held to it', (tester) async {
      await pumpScreen(tester, mixed);
      await openBar(tester);
      await tester.tap(dropdown('Year'));
      await tester.pump();
      // To, under the list's first year
      await tester.enterText(find.byType(EditableText).at(1), '1990');
      await tester.pump();
      await closePanel(tester);
      expect(order(tester), ['Alpha']);
      await openBar(tester);
      expect(
        find.bySemanticsLabel(RegExp('^Year, 2010 or less')),
        findsOneWidget,
      );
    });

    testWidgets('a typed From past To is held to it, and To to From', (
      tester,
    ) async {
      await pumpScreen(tester, mixed);
      await openBar(tester);
      await tester.tap(dropdown('Year'));
      await tester.pump();
      await tester.enterText(find.byType(EditableText).at(1), '2015');
      await tester.pump();
      await tester.enterText(find.byType(EditableText).at(0), '2018');
      await tester.pump();
      await closePanel(tester);
      await openBar(tester);
      expect(find.bySemanticsLabel(RegExp(r'^Year, 2015$')), findsOneWidget);
      await tester.tap(dropdown('Year'));
      await tester.pump();
      await tester.enterText(find.byType(EditableText).at(0), '2012');
      await tester.pump();
      await tester.enterText(find.byType(EditableText).at(1), '2011');
      await tester.pump();
      await closePanel(tester);
      await openBar(tester);
      expect(find.bySemanticsLabel(RegExp(r'^Year, 2012$')), findsOneWidget);
    });

    final many = [
      for (var i = 0; i < 60; i++)
        row(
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
        await tester.tap(dropdown('Type'));
        await tester.pump();
        await tester.tap(find.text('Movie'));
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
      await tester.tap(dropdown('Airing'));
      await tester.pump();
      await tester.tap(find.text('Not yet aired'));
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
      final filters = ProviderScope.containerOf(
        tester.element(find.byType(LibraryScreen)),
      ).read(libraryFilterChoiceProvider.notifier);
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

    testWidgets('on a phone the panel is a sheet across the foot, with Clear '
        'all, Filter and Done along its head', (tester) async {
      await pumpScreen(tester, mixed, size: const Size(360, 740));
      await openBar(tester);
      await tester.pumpAndSettle();
      final sheet = tester.getRect(panel);
      expect(sheet.left, 0);
      expect(sheet.width, 360);
      expect(sheet.bottom, 740);
      for (final word in ['Clear all', 'Filter', 'Done']) {
        expect(
          find.descendant(of: panel, matching: find.text(word)),
          findsOneWidget,
          reason: word,
        );
      }
      await tester.tap(find.descendant(of: panel, matching: find.text('Done')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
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
      expect(
        ProviderScope.containerOf(tester.element(find.byType(LibraryScreen)))
            .read(libraryFilterOpenProvider),
        isFalse,
      );
    });

    testWidgets('at phone width and 150% text every field slides in its '
        'panel and Back returns, in both layouts', (tester) async {
      for (final list in [false, true]) {
        await pumpScreen(
          tester,
          mixed,
          size: const Size(360, 740),
          textScale: 1.5,
        );
        if (list) await showList(tester);
        await openBar(tester);
        for (final field in FilterField.values) {
          final shown = find.descendant(
            of: panel,
            matching: dropdown(formatFilterField(field)),
          );
          await tester.ensureVisible(shown);
          await tester.pump();
          await tester.tap(shown);
          await tester.pump();
          expect(find.byType(FilterFieldPanel), findsOneWidget);
          expect(shown, findsNothing);
          await tester.tap(find.bySemanticsLabel(RegExp('^Back')));
          await tester.pump();
          expect(find.byType(FilterFieldPanel), findsNothing);
        }
        expect(tester.takeException(), isNull);
        // the next pump keeps the same providers, so the panel is shut here
        await tester.tap(find.text('Done'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
      }
    });

    testWidgets('a step from Unrated leaves it for that number', (
      tester,
    ) async {
      await pumpScreen(tester, mixed);
      await openBar(tester);
      await tester.tap(dropdown('Your score'));
      await tester.pump();
      await tester.tap(find.text('Unrated only'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Raise From'));
      await tester.pump();
      expect(
        find.bySemanticsLabel(RegExp('^Your score, 2 or more')),
        findsOneWidget,
      );
      await tester.tap(find.text('Unrated only'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Lower To'));
      await tester.pump();
      expect(
        find.bySemanticsLabel(RegExp('^Your score, 9 or less')),
        findsOneWidget,
      );
    });

    group('presets', () {
      Future<void> pickMovieInPanel(WidgetTester tester) async {
        await openBar(tester);
        await tester.tap(dropdown('Type'));
        await tester.pump();
        await tester.tap(find.text('Movie'));
        await tester.pump();
      }

      Future<void> saveMovies(WidgetTester tester, {String? name}) async {
        await pickMovieInPanel(tester);
        await tester.tap(find.text('Save preset'));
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
        expect(find.textContaining('No presets yet'), findsOneWidget);
      });

      testWidgets('Save preset is pop while it can save and muted while it '
          'cannot', (tester) async {
        Color? ink() => tester
            .widget<Text>(
              find.descendant(of: panel, matching: find.text('Save preset')),
            )
            .style
            ?.color;
        await pumpScreen(tester, mixed);
        await openBar(tester);
        expect(ink(), Tokens.inkMuted);
        ProviderScope.containerOf(tester.element(find.byType(LibraryScreen)))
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
        await tester.tap(find.text('Save preset'));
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
        ProviderScope.containerOf(tester.element(find.byType(LibraryScreen)))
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
        await tester.tap(find.text('Save preset'));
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
        await tester.tap(find.text('Save preset'));
        await tester.pump();
        expect(find.text('Save'), findsNothing);
        ProviderScope.containerOf(tester.element(find.byType(LibraryScreen)))
            .read(libraryFilterChoiceProvider.notifier)
            .toggle(FilterField.genre, 'Drama');
        await tester.pump();
        await tester.tap(find.text('Save preset'));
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
        await ProviderScope.containerOf(
              tester.element(find.byType(LibraryScreen)),
            )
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
        expect(find.byType(EditableText), findsNothing);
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
        expect(find.textContaining('No presets yet'), findsOneWidget);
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
        await tester.tap(find.text('Save preset'));
        await tester.pump();
        expect(find.text('Save'), findsOneWidget);
        ProviderScope.containerOf(tester.element(find.byType(LibraryScreen)))
            .read(libraryFilterChoiceProvider.notifier)
            .clearAll();
        await tester.pump();
        expect(find.text('Save'), findsNothing);
        expect(find.textContaining('No presets yet'), findsOneWidget);
      });

      testWidgets('on a phone a long press gives the menu, and Rename in it '
          'leaves the sheet open', (tester) async {
        await pumpScreen(tester, mixed, size: const Size(360, 740));
        await saveMovies(tester, name: 'Films');
        // back from Type to the presets
        await tester.tap(find.bySemanticsLabel(RegExp('^Back')));
        await tester.pump();
        await tester.longPress(find.text('Films'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Rename'));
        await tester.pumpAndSettle();
        expect(panel, findsOneWidget);
        expect(find.byType(EditableText), findsOneWidget);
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
        expect(find.byType(EditableText), findsOneWidget);
      });
    });
  });

  group('grid Display', () {
    testWidgets('Reset shows only once Display is changed, and puts this '
        'layout back', (tester) async {
      await pumpScreen(tester, sample);
      await openDisplay(tester);
      expect(find.text('Reset'), findsNothing);
      await tester.tap(
        find.descendant(
          of: find.byType(GridDisplayPanel),
          matching: find.text('MAL'),
        ),
      );
      await tester.pump();
      expect(find.text('Reset'), findsOneWidget);
      await tester.tap(find.text('Reset'));
      await tester.pump();
      expect(find.text('Reset'), findsNothing);
      expect(
        tester
            .widget<GridDisplayPanel>(find.byType(GridDisplayPanel))
            .display
            .isDefault,
        isTrue,
      );
    });

    testWidgets('MAL on a card puts its score in the row under the cover, '
        'so the card keeps its height', (tester) async {
      await pumpScreen(tester, sample);
      final before = tester.getSize(find.byType(LibraryGridCard).first);
      await openDisplay(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(GridDisplayPanel),
          matching: find.text('MAL'),
        ),
      );
      await tester.pump();
      final after = tester.getSize(find.byType(LibraryGridCard).first);
      expect(after.height, before.height);
      expect(
        find.descendant(
          of: find.byType(CardFoot).first,
          matching: find.byType(MalScoreLine),
        ),
        findsOneWidget,
      );
    });

    testWidgets('Card size: the first open keeps how many fit, Auto grays the '
        'slider out and it never moves with the window, turning Auto off '
        'starts there, and the slider runs from fewer to more', (tester) async {
      await pumpScreen(tester, sample, size: const Size(1100, 800));
      double cardWidth() =>
          tester.getSize(find.byType(LibraryGridCard).first).width;
      final auto = cardWidth();
      await openDisplay(tester);
      await tester.pump();
      final panel = find.byType(GridDisplayPanel);
      GridDisplay display() => tester.widget<GridDisplayPanel>(panel).display;
      final slider = find.byType(StepSlider);
      int sliderAt() => tester.widget<StepSlider>(slider).index;
      final shown = tester.widget<GridDisplayPanel>(panel).perRow;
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
      expect(tester.widget<GridDisplayPanel>(panel).perRow, greaterThan(shown));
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
      expect(display().perRow, GridDisplay.fewestPerRow);
      expect(cardWidth(), greaterThan(auto));
      await tester.tapAt(Offset(box.right - 1, box.center.dy));
      await tester.pump();
      expect(display().perRow, GridDisplay.mostPerRow);
      await tester.tap(find.text('Auto'));
      await tester.pump();
      expect(display().perRow, isNull);
      expect(display().count, GridDisplay.mostPerRow);
      expect(cardWidth(), auto);
    });

    testWidgets('a set count is kept when the window is resized; the cards '
        'grow or shrink to keep it', (tester) async {
      await pumpScreen(tester, sample, size: const Size(1100, 800));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(LibraryScreen)),
      );
      final grid = container.read(libraryGridDisplayChoiceProvider.notifier);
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
      expect(container.read(libraryGridDisplayChoiceProvider).value!.perRow, 3);
    });

    testWidgets('turning Auto off never changes the cards', (tester) async {
      await pumpScreen(tester, sample, size: const Size(600, 800));
      final width = tester.getSize(find.byType(LibraryGridCard).first).width;
      await openDisplay(tester);
      await tester.tap(find.text('Auto'));
      await tester.pump();
      expect(tester.getSize(find.byType(LibraryGridCard).first).width, width);
      expect(find.text('3 per row'), findsOneWidget);
    });
  });

  group('the top\'s panels', () {
    final many = [
      for (var i = 0; i < 60; i++)
        row('r$i', 'watching', name: 'Title $i', addedAt: i),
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
      expect(find.byType(GridDisplayPanel), findsOneWidget);
    });

    testWidgets('the wheel scrolls the rows under the open Filter panel, '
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

    testWidgets('a click on the rows closes Display and goes no further', (
      tester,
    ) async {
      await pumpScreen(tester, sample);
      await openDisplay(tester);
      await tester.tap(find.text('Alpha'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(GridDisplayPanel), findsNothing);
      expect(opened, isEmpty);
      // closed, the next click goes through
      await tester.tap(find.text('Alpha'));
      await tester.pump();
      expect(opened, ['Alpha']);
    });

    testWidgets('with Display open a click on Filter only closes Display', (
      tester,
    ) async {
      await pumpScreen(tester, sample);
      await openDisplay(tester);
      await tester.tap(find.byType(LibraryFilterKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(GridDisplayPanel), findsNothing);
      expect(find.byType(FilterPanel), findsNothing);
    });

    testWidgets('Display and the Filter panel are never open together', (
      tester,
    ) async {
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
      expect(find.byType(GridDisplayPanel), findsOneWidget);
      expect(find.byType(FilterPanel), findsNothing);
      await press(LogicalKeyboardKey.keyF);
      expect(find.byType(FilterPanel), findsOneWidget);
      expect(find.byType(GridDisplayPanel), findsNothing);
    });

    testWidgets('a click inside the Filter panel leaves it open', (
      tester,
    ) async {
      await pumpScreen(tester, sample);
      await tester.tap(find.byType(LibraryFilterKey));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.bySemanticsLabel(RegExp('^Type, ')));
      await tester.pump();
      await tester.tap(find.byType(FilterFieldPanel));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(FilterPanel), findsOneWidget);
      expect(opened, isEmpty);
    });
  });

  testWidgets('the heading shows the status and its count', (tester) async {
    await pumpScreen(tester, sample);
    final switcher = tester.widget<HeadingSwitcher>(heading);
    expect(switcher.current, 'All');
    // All leaves out Not interested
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
      ('Not interested', '1'),
    ]) {
      expect(find.descendant(of: menu, matching: find.text(name)), findsOne);
      // the count in the column on the right (All's also shows in the heading)
      expect(
        find.descendant(of: menu, matching: find.text(count)),
        findsWidgets,
      );
    }
    expect(find.text('Alt + 1 to 7 switches without opening'), findsOneWidget);
  });

  testWidgets('the heading menu opens on a click, never on a hover', (
    tester,
  ) async {
    await pumpScreen(tester, sample);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(switcherButton));
    await tester.pump(const Duration(milliseconds: 500));
    expect(menu, findsNothing);
    await tester.tap(switcherButton);
    await tester.pump();
    expect(menu, findsOneWidget);
  });

  testWidgets('in the smallest window Find opens into the room left and the '
      'keys beside it keep their size', (tester) async {
    await pumpScreen(tester, sample, size: WindowConfig.minSize);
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
    expect(field.width, lessThanOrEqualTo(Tokens.findFieldWidth));
    expect(
      field.right,
      lessThanOrEqualTo(tester.getRect(find.byType(LibrarySortKey)).left),
    );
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
    // Escape slides the field shut and the rows come back
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(Tokens.motionSlide);
    await tester.pump(Tokens.motionSlide);
    await tester.pump();
    expect(find.byType(FindField), findsNothing);
    expect(order(tester).length, 4);
  });

  testWidgets('keys 1 to 4 and + act on the row under the pointer', (
    tester,
  ) async {
    await pumpScreen(tester, sample, keys: true);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.text('Alpha')));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await tester.pump();
    expect(edits.calls, ['status a completed']);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.equal);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    expect(edits.calls.last, 'episode a');
    // with the pointer off every row, nothing is touched
    await mouse.moveTo(const Offset(5, 5));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.pump();
    expect(edits.calls.length, 2);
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
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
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
      for (var i = 0; i < 60; i++) row('r$i', 'watching', name: 'Title $i'),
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
    expect(scrim(), closeTo(0.5 * Tokens.chassisTop.a, 0.01));
    position.jumpTo(Tokens.topRamp);
    await tester.pump();
    expect(scrim(), Tokens.chassisTop.a);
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
            row('r$i', 'watching', name: 'Title $i'),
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
      for (var i = 0; i < 60; i++) row('r$i', 'watching', name: 'Title $i'),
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

  testWidgets('Not interested shows its rows when chosen', (tester) async {
    await pumpScreen(tester, sample);
    await choose(tester, 'Not interested');
    expect(find.text('Echo'), findsOneWidget);
    expect(find.byType(LibraryGridCard), findsOneWidget);
  });

  testWidgets('the list view names its columns on one bar; a caption sorts '
      'first order, then flips back and forth', (tester) async {
    await pumpScreen(tester, [
      row('a', 'watching', name: 'Alpha', addedAt: 1, score: 5),
      row('b', 'watching', name: 'Bravo', addedAt: 3, score: 9),
      row('c', 'watching', name: 'Charlie', addedAt: 2),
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
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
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

  testWidgets('a tab with nothing in it says so', (tester) async {
    await pumpScreen(tester, [row('a', 'watching')]);
    await choose(tester, 'Completed');
    expect(find.text('Nothing here.'), findsOneWidget);
    expect(find.text('Your library is empty.'), findsNothing);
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
    await pumpScreen(tester, [row('a', 'watching', name: 'Alpha')]);
    await tester.tap(find.text('Alpha'), buttons: kSecondaryButton);
    await tester.pump();
    await tester.pump();
    // the page is dimmed and the card drawn again above the dim, besides
    // the panel's own heading
    expect(find.byType(PageDim), findsOneWidget);
    expect(find.text('Alpha'), findsNWidgets(3));
    await tester.tap(statusKey('On hold'));
    await tester.pump();
    expect(edits.calls, ['status a onHold']);
    // the panel stays, so the change shows in it; Escape closes it
    expect(find.text('Open details'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Open details'), findsNothing);
    expect(find.byType(PageDim), findsNothing);
  });

  testWidgets('the dim comes in on the panel spring, the card risen above '
      'it', (tester) async {
    await pumpScreen(tester, [row('a', 'watching', name: 'Alpha')]);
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
    await pumpScreen(tester, [row('a', 'watching', name: 'Alpha')]);
    await tester.tap(find.text('Alpha'), buttons: kSecondaryButton);
    await tester.pump();
    await tester.pump();
    await tester.tapAt(const Offset(1000, 700));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Open details'), findsNothing);
    await tester.tap(find.text('Alpha'), buttons: kSecondaryButton);
    await tester.pump();
    await tester.pump();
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
      for (var i = 0; i < 40; i++) row('$i', 'watching', name: 'Title $i'),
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
    await pumpScreen(tester, [row('a', 'watching', name: 'Alpha')]);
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
    await pumpScreen(tester, [row('a', 'watching', name: 'Alpha')]);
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
    await pumpScreen(tester, [row('a', 'watching', name: 'Alpha')]);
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
      row('a', 'watching', name: 'Alpha'),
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
      row('a', 'watching', name: 'Alpha'),
      row('b', 'plan_to_watch', name: 'Bravo'),
    ];
    await pumpScreen(tester, null, live: () => rows);
    await choose(tester, 'Planned');
    await tester.pump();
    expect(find.text('Bravo'), findsOneWidget);
    // the real edit would change the record; here the next read shows it
    rows = [rows.first, row('b', 'completed', name: 'Bravo')];
    await tester.tap(find.text('Bravo'), buttons: kSecondaryButton);
    await tester.pump();
    await tester.pump();
    await tester.tap(statusKey('Completed'));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(edits.calls, ['status b completed']);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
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
      row('a', 'watching', name: 'Alpha', addedAt: 3),
      row('b', 'watching', name: 'Bravo', addedAt: 2),
      row('c', 'watching', name: 'Charlie', addedAt: 1),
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
      row('c', 'completed', name: 'Charlie', addedAt: 9),
    ];
    await tester.tap(find.text('Charlie'), buttons: kSecondaryButton);
    await tester.pump();
    await tester.pump();
    await tester.tap(statusKey('Completed'));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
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

  testWidgets('the box completes, and unticking puts it back', (tester) async {
    await pumpScreen(tester, [
      row('a', 'watching', name: 'Alpha'),
      row('b', 'completed', name: 'Bravo'),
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

  testWidgets('the three dots open the same panel, under the row', (
    tester,
  ) async {
    await pumpScreen(tester, [row('a', 'watching', name: 'Alpha')]);
    await showList(tester);
    // the three dots show only on hover
    expect(find.bySemanticsLabel('More'), findsNothing);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: tester.getCenter(find.text('Alpha')));
    addTearDown(mouse.removePointer);
    await tester.pump();
    final rowRect = tester.getRect(find.byType(LibraryListRow));
    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pump();
    // the panel grows out of the dots on a spring
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Open details'), findsOneWidget);
    final panel = tester.getRect(find.byType(QuickPanel));
    expect(panel.left, rowRect.left + const ListColumns().lead);
    expect(panel.top, rowRect.bottom + Tokens.space1);
    await tester.tap(statusKey('Completed'));
    await tester.pump();
    expect(edits.calls, ['status a completed']);
  });

  testWidgets('a right click anywhere on a list row opens its panel', (
    tester,
  ) async {
    await pumpScreen(tester, [row('a', 'watching', name: 'Alpha')]);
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
      [row('a', 'watching', name: 'Alpha')],
      overrides: [quickSearchProvider.overrideWith(_OpensWithoutReading.new)],
    );
    await showList(tester);
    await tester.tap(find.text('Alpha'), buttons: kSecondaryButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Open details'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(LibraryScreen)),
    );
    container.read(quickSearchProvider.notifier).open();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Open details'), findsNothing);
  });

  testWidgets('Remove from list removes every season with undo and closes', (
    tester,
  ) async {
    await pumpScreen(tester, [row('a', 'watching', name: 'Alpha', seasons: 2)]);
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
    await pumpScreen(tester, [row('a', 'watching', name: 'Alpha')]);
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
    await pumpScreen(tester, [row('a', 'watching', name: 'Alpha')]);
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
    await pumpScreen(tester, [row('a', 'watching', name: 'Alpha')]);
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
    await pumpScreen(tester, [row('a', 'watching', name: 'Alpha')]);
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
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.text('Alpha')));
    await tester.pump();
    await mouse.down(tester.getCenter(find.text('Alpha')));
    await mouse.up();
    await tester.tap(find.text('Alpha'), buttons: kSecondaryButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.equal);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    expect(edits.calls, isEmpty);
  });

  testWidgets('a touchpad scroll closes the panel like the wheel', (
    tester,
  ) async {
    await pumpScreen(tester, [row('a', 'watching', name: 'Alpha')]);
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
      row('a', 'watching', name: 'Alpha', scorePending: true),
      row('b', 'watching', name: 'Bravo'),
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
