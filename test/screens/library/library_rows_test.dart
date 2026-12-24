import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/status_chip.dart';
import 'package:konsou/screens/library/card_details.dart';
import 'package:konsou/components/hover_mark.dart';
import 'package:konsou/components/progress_bar.dart';
import 'package:konsou/components/mal_score_line.dart';
import 'package:konsou/components/app_checkbox.dart';
import 'package:konsou/components/cover_image.dart';
import 'package:konsou/components/count_display.dart';
import 'package:konsou/components/season_tag.dart';
import 'package:konsou/components/skeleton.dart';
import 'package:konsou/components/status_mark.dart';
import 'package:konsou/components/skeleton_lines.dart';
import 'package:konsou/components/row_small_line.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/icons/app_icon.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_display.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/library/library_view.dart';
import 'package:konsou/screens/library/library_grid_card.dart';
import 'package:konsou/screens/library/library_list_row.dart';
import 'package:konsou/screens/library/list_columns.dart';
import 'package:konsou/screens/library/library_list_header.dart';
import 'package:konsou/screens/library/title_progress.dart';

import '../../support/pump_widget.dart';
import '../../support/render_png.dart';

LibraryRow row({
  String name = 'Frieren',
  String status = 'watching',
  int watched = 4,
  int? episodes = 12,
  int? score = 9,
  int? malId,
  bool hasDetails = true,
  int? seasonsDone,
  int? seasonsTotal,
  int? seasonNumber,
  double? malScore,
  String? mediaType = 'tv',
  String? startDate = '2023-09-29',
  bool isNotAired = false,
}) {
  return LibraryRow(
    current: LibraryEntry(
      entryId: 'a',
      name: name,
      status: EntryStatus.parse(status),
      episodesWatched: watched,
      addedAt: 0,
      changedAt: 0,
      score: score,
      malScore: malScore,
      malId: malId,
      hasDetails: hasDetails,
      episodes: episodes,
      mediaType: mediaType,
      startDate: startDate,
      isNotAired: isNotAired,
    ),
    entryIds: const ['a'],
    addedAt: 0,
    changedAt: 0,
    seasonsDone: seasonsDone,
    seasonsTotal: seasonsTotal,
    seasonNumber: seasonNumber,
  );
}

Future<void> pump(
  WidgetTester tester,
  Widget child, {
  // wide enough for every default column, Your score's funnel included
  double width = 900,
  bool still = false,
}) async {
  // the real fonts: the columns are sized to their captions
  await loadAppFonts();
  if (child is LibraryListRow) child = SizedBox(width: width, child: child);
  // the test window is as wide as the row, so the row is not cut to it
  tester.view.physicalSize = Size(width, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    ProviderScope(
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData(
            size: Size(width, 600),
            disableAnimations: still,
          ),
          child: Align(alignment: Alignment.topLeft, child: child),
        ),
      ),
    ),
  );
}

// how far you are, as it reads: "4 / 12"
String countOf(WidgetTester tester) => tester
    .widget<RichText>(
      find
          .descendant(
            of: find.byType(TitleProgress),
            matching: find.textContaining(' / ', findRichText: true),
          )
          .first,
    )
    .text
    .toPlainText();

void main() {
  group('list row', () {
    Widget listRow(
      LibraryRow row, {
      VoidCallback? onOpen,
      ValueChanged<bool>? onCheck,
      ValueChanged<Offset>? onContextMenu,
    }) => LibraryListRow(
      row: row,
      onOpen: onOpen ?? () {},
      onCheck: onCheck ?? (_) {},
      onContextMenu: onContextMenu ?? (_) {},
      menu: const SizedBox(key: Key('menu'), width: 36, height: 36),
    );

    testWidgets('has the fixed row height and a cover of the token width', (
      tester,
    ) async {
      await pump(tester, listRow(row()));
      expect(
        tester.getSize(find.byType(LibraryListRow)).height,
        Tokens.listRowHeight,
      );
      expect(
        tester.getSize(find.byType(CoverImage)).width,
        Tokens.listCoverWidth,
      );
    });

    testWidgets('the name over its type, then the columns, no labels', (
      tester,
    ) async {
      await pump(tester, listRow(row(malId: 1, malScore: 9.29)));
      expect(find.text('Frieren'), findsOneWidget);
      expect(find.text('TV'), findsOneWidget);
      expect(find.text('Watching'), findsOneWidget);
      expect(find.byType(StatusMark), findsNothing);
      expect(countOf(tester), '4 / 12');
      expect(find.text('9.29'), findsOneWidget);
      expect(find.text('MAL'), findsNothing);
      expect(find.text('Your score'), findsNothing);
      expect(find.byKey(const Key('menu')), findsOneWidget);
    });

    testWidgets('your score sits in its own display', (tester) async {
      await pump(tester, listRow(row(malId: 1, malScore: 9.29)));
      final display = tester.widget<CountDisplay>(find.byType(CountDisplay));
      expect(display.total, '9');
      expect(display.done, isNull);
      expect(tester.widget<Text>(find.text('9.29')).style?.color, Tokens.ink);
    });

    testWidgets('no score of yours leaves its place empty', (tester) async {
      await pump(tester, listRow(row(malId: 1, score: null)));
      expect(find.byType(CountDisplay), findsNothing);
    });

    testWidgets('no score from MAL is a question mark', (tester) async {
      await pump(tester, listRow(row(malId: 1)));
      expect(find.text('?'), findsOneWidget);
    });

    testWidgets('a narrow row: the status and MAL join the small line, no '
        'Your score', (tester) async {
      await pump(tester, listRow(row(malId: 1, malScore: 9.29)), width: 500);
      expect(find.text('Watching'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(RowSmallLine),
          matching: find.textContaining('Watching', findRichText: true),
        ),
        findsOneWidget,
      );
      expect(find.text('9.29'), findsNothing);
      expect(find.byType(TitleProgress), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(RowSmallLine),
          matching: find.textContaining('9.29', findRichText: true),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('the narrowest row gives Episodes to the small line too', (
      tester,
    ) async {
      await pump(tester, listRow(row(malId: 1, malScore: 9.29)), width: 360);
      expect(find.byType(TitleProgress), findsNothing);
      expect(
        find.descendant(
          of: find.byType(RowSmallLine),
          matching: find.textContaining(' / ', findRichText: true),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a narrow row cuts its words, never the scores after them', (
      tester,
    ) async {
      await pump(
        tester,
        listRow(row(malId: 1, malScore: 9.29, score: 10)),
        width: 360,
      );
      final scores = find.descendant(
        of: find.byType(RowSmallLine),
        matching: find.textContaining('9.29', findRichText: true),
      );
      final text = tester.renderObject<RenderParagraph>(scores);
      expect(text.didExceedMaxLines, isFalse);
      expect(text.text.toPlainText(), contains('10'));
      expect(text.text.toPlainText(), isNot(contains('Watching')));
    });

    testWidgets('a bar shows only for a title you are partway through', (
      tester,
    ) async {
      Future<void> pumpRow(LibraryRow row) => pump(tester, listRow(row));
      await pumpRow(row(malId: 1, watched: 3, episodes: 12));
      expect(tester.widget<ProgressBar>(find.byType(ProgressBar)).share, 0.25);
      await pumpRow(row(malId: 1, episodes: null));
      expect(find.byType(ProgressBar), findsNothing);
      await pumpRow(row(malId: 1, status: 'completed', watched: 12));
      expect(find.byType(ProgressBar), findsNothing);
      expect(find.text('12 episodes'), findsOneWidget);
    });

    testWidgets('a franchise counts the episodes of its season, the cap in '
        'front', (tester) async {
      await pump(
        tester,
        listRow(
          row(malId: 1, seasonsDone: 1, seasonsTotal: 2, seasonNumber: 2),
        ),
      );
      expect(countOf(tester), '4 / 12');
      expect(find.text('S2'), findsOneWidget);
      expect(
        tester.getRect(find.byType(SeasonTag)).right,
        lessThan(tester.getRect(find.byType(ProgressBar)).left),
      );
    });

    testWidgets('no year on the row, aired or not', (tester) async {
      await pump(
        tester,
        listRow(row(malId: 1, startDate: '2027-01-12', isNotAired: true)),
      );
      expect(find.text('TV'), findsOneWidget);
      expect(find.textContaining('2027'), findsNothing);
    });

    testWidgets('the box is checked for Completed, and ticking asks to '
        'complete', (tester) async {
      final ticks = <bool>[];
      await pump(tester, listRow(row(status: 'completed'), onCheck: ticks.add));
      expect(
        tester.widget<AppCheckbox>(find.byType(AppCheckbox)).value,
        CheckValue.checked,
      );
      await tester.tap(find.byType(AppCheckbox));
      expect(ticks, [false]);

      await pump(tester, listRow(row(), onCheck: ticks.add));
      expect(
        tester.widget<AppCheckbox>(find.byType(AppCheckbox)).value,
        CheckValue.empty,
      );
      await tester.tap(find.byType(AppCheckbox));
      expect(ticks, [false, true]);
    });

    testWidgets('a tap opens, the box does not', (tester) async {
      var opened = 0;
      await pump(tester, listRow(row(), onOpen: () => opened++));
      await tester.tap(find.text('Frieren'));
      expect(opened, 1);
      await tester.tap(find.byType(AppCheckbox));
      expect(opened, 1);
    });

    testWidgets('a right click asks for the menu at the pointer', (
      tester,
    ) async {
      final asked = <Offset>[];
      await pump(tester, listRow(row(), onContextMenu: asked.add));
      await tester.tap(find.text('Frieren'), buttons: kSecondaryButton);
      expect(asked, hasLength(1));
    });

    testWidgets('loading details: skeletons for the name and MAL, the count '
        'stays', (tester) async {
      await pump(
        tester,
        listRow(row(name: '', malId: 1, hasDetails: false, episodes: null)),
      );
      expect(find.byType(SkeletonLines), findsOneWidget);
      expect(find.byType(Skeleton), findsWidgets);
      expect(countOf(tester), '4 / ?');
    });

    testWidgets('not linked: the saved name, "Not linked", no MAL score', (
      tester,
    ) async {
      await pump(tester, listRow(row(name: 'Saved name')));
      expect(find.text('Saved name'), findsOneWidget);
      expect(find.text('Not linked'), findsOneWidget);
      expect(find.text('?'), findsNothing);
    });

    testWidgets('a long title ends in an ellipsis, not an overflow', (
      tester,
    ) async {
      await pump(
        tester,
        listRow(row(name: 'A very long title ' * 12)),
        width: 360,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('list header bar', () {
    Future<void> pumpList(
      WidgetTester tester, {
      double width = 900,
      LibrarySort shown = recentFirst,
      ValueChanged<SortBy>? onPick,
    }) async {
      await loadAppFonts();
      await pump(
        tester,
        SizedBox(
          width: width,
          child: Column(
            children: [
              LibraryListHeader(shown: shown, onPick: onPick ?? (_) {}),
              LibraryListRow(
                row: row(malId: 1, malScore: 9.29),
                onOpen: () {},
                onCheck: (_) {},
                onContextMenu: (_) {},
                menu: const SizedBox(width: 36, height: 36),
              ),
            ],
          ),
        ),
        width: width,
      );
    }

    testWidgets('a tab of one status has no Status column', (tester) async {
      await loadAppFonts();
      await pump(
        tester,
        SizedBox(
          width: 800,
          child: Column(
            children: [
              LibraryListHeader(
                shown: recentFirst,
                onPick: (_) {},
                showStatus: false,
              ),
              LibraryListRow(
                row: row(malId: 1, malScore: 9.29),
                showStatus: false,
                onOpen: () {},
                onCheck: (_) {},
                onContextMenu: (_) {},
                menu: const SizedBox(width: 36, height: 36),
              ),
            ],
          ),
        ),
      );
      expect(find.text('Status'), findsNothing);
      expect(find.text('Watching'), findsNothing);
      expect(
        tester.getCenter(find.text('Episodes')).dx,
        moreOrLessEquals(
          tester.getCenter(find.byType(TitleProgress).first).dx,
          epsilon: 1,
        ),
      );
    });

    for (final width in [900.0, 1600.0]) {
      testWidgets('names each column once, over its values, at $width', (
        tester,
      ) async {
        await pumpList(tester, width: width);
        for (final caption in [
          'Anime name',
          'Status',
          'Episodes',
          'MAL',
          'Your score',
        ]) {
          expect(find.text(caption), findsOneWidget);
        }
        double left(Finder finder) => tester.getTopLeft(finder).dx;
        expect(left(find.text('Anime name')), left(find.text('Frieren')));
        // every other caption sits on its values' middle line
        void centred(String caption, Finder values) => expect(
          tester.getCenter(find.text(caption)).dx,
          moreOrLessEquals(tester.getCenter(values).dx, epsilon: 1),
          reason: caption,
        );
        // the status chip at rest, at its column's end
        centred('Status', find.byType(StatusChip).first);
        centred('Episodes', find.byType(TitleProgress).first);
        centred('MAL', find.byType(MalScoreLine));
        centred('Your score', find.byType(CountDisplay).last);
      });
    }

    testWidgets('a very wide list spreads its columns, not the name', (
      tester,
    ) async {
      await pumpList(tester, width: 1600);
      double middle(String caption) => tester.getCenter(find.text(caption)).dx;
      final name = tester.getTopLeft(find.text('Anime name')).dx;
      expect(middle('Status') - name, lessThan(ListColumns.nameWidest * 1.6));
      expect(middle('Your score') - middle('MAL'), greaterThan(140));
    });

    testWidgets('narrow: Status, MAL and Your score go first, Episodes stays', (
      tester,
    ) async {
      await pumpList(tester, width: 500);
      expect(find.text('Status'), findsNothing);
      expect(find.text('MAL'), findsNothing);
      expect(find.text('Your score'), findsNothing);
      expect(
        tester.getCenter(find.text('Episodes')).dx,
        moreOrLessEquals(
          tester.getCenter(find.byType(TitleProgress).first).dx,
          epsilon: 1,
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a click on a caption picks its column; Status is no sort', (
      tester,
    ) async {
      final picked = <SortBy>[];
      await pumpList(tester, onPick: picked.add);
      await tester.tap(find.text('MAL'));
      await tester.tap(find.text('Anime name'));
      await tester.tap(find.text('Status'));
      expect(picked, [SortBy.malScore, SortBy.name]);
    });

    testWidgets('the sorted column is ink with a pop chevron', (tester) async {
      await pumpList(tester, shown: (by: SortBy.episodes, descending: true));
      expect(
        tester.widget<Text>(find.text('Episodes')).style?.color,
        Tokens.ink,
      );
      expect(
        tester.widget<Text>(find.text('MAL')).style?.color,
        Tokens.inkMuted,
      );
      final chevrons = tester
          .widgetList<AppIcon>(find.byType(AppIcon))
          .where((icon) => icon.color == Tokens.pop);
      expect(chevrons, hasLength(1));
    });
  });

  group('card', () {
    final wide = GridDisplay.start(wide: true);

    Widget card(
      LibraryRow row, {
      GridDisplay display = const GridDisplay(),
      double? width,
      bool showStatus = false,
      bool held = false,
      VoidCallback? onOpen,
      ValueChanged<bool>? onCheck,
      VoidCallback? onPlus,
      ValueChanged<Offset>? onContextMenu,
    }) {
      final across =
          width ??
          (display.wide ? Tokens.wideCardMinWidth : Tokens.gridCardMinWidth);
      return SizedBox(
        width: across,
        height: display.wide
            ? LibraryGridCard.heightFor(across, TextScaler.noScaling, display)
            : null,
        child: LibraryGridCard(
          row: row,
          display: display,
          showStatus: showStatus,
          held: held,
          onOpen: onOpen ?? () {},
          onCheck: onCheck ?? (_) {},
          onPlus: onPlus ?? () {},
          onContextMenu: onContextMenu ?? (_) {},
        ),
      );
    }

    // the real fonts, so the lines measure what fits as the window does
    Future<void> pumpCard(WidgetTester tester, Widget card) async {
      await loadAppFonts();
      await pump(tester, card);
    }

    Future<TestGesture> hover(WidgetTester tester) async {
      final mouse = await hoverMouse(tester);
      await mouse.moveTo(tester.getCenter(find.byType(CoverImage)));
      await tester.pumpAndSettle();
      return mouse;
    }

    double height(WidgetTester tester) =>
        tester.getSize(find.byType(LibraryGridCard)).height;

    Finder plus() => find.bySemanticsLabel('One episode more');

    testWidgets('nothing lies on the picture, in either view', (tester) async {
      for (final display in [const GridDisplay(), wide]) {
        await pumpCard(
          tester,
          card(row(malId: 1, malScore: 9.29, score: 8), display: display),
        );
        final cover = tester.getRect(find.byType(CoverImage));
        for (final part in [
          find.byType(AppCheckbox),
          find.text('Watching'),
          find.text('Frieren'),
          find.byType(TitleProgress),
        ]) {
          expect(cover.overlaps(tester.getRect(part)), isFalse);
        }
      }
    });

    testWidgets('the checkbox stands beside the status in both views', (
      tester,
    ) async {
      for (final display in [const GridDisplay(), wide]) {
        await pumpCard(tester, card(row(malId: 1), display: display));
        final box = tester.getRect(find.byType(AppCheckbox));
        final word = tester.getRect(find.text('Watching'));
        // the gap beside the box takes its tap too
        expect(word.left, box.right);
        expect(
          word.left - box.left,
          moreOrLessEquals(Tokens.checkboxSize + Tokens.besideGap),
        );
        expect(box.width, greaterThanOrEqualTo(24));
        expect(word.center.dy, closeTo(box.center.dy, 3));
      }
    });

    testWidgets('a tick asks to complete it, a second takes it back, and '
        'neither opens the title nor presses the card', (tester) async {
      final checks = <bool>[];
      var opened = 0;
      Future<void> show(String status) => pumpCard(
        tester,
        card(
          row(malId: 1, status: status),
          onCheck: checks.add,
          onOpen: () => opened++,
        ),
      );
      await show('watching');
      final rest = tester.getSize(find.byType(CoverImage)).width;
      final press = await tester.startGesture(
        tester.getCenter(find.byType(AppCheckbox)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.getRect(find.byType(CoverImage)).width, rest);
      await press.up();
      await tester.pump();
      await show('completed');
      await tester.tap(find.byType(AppCheckbox));
      await tester.pump();
      expect(checks, [true, false]);
      expect(opened, 0);
    });

    testWidgets('the plus takes your score\'s place under the pointer, only '
        'on what you watch, and moves nothing', (tester) async {
      var added = 0;
      await pumpCard(
        tester,
        card(row(malId: 1, score: 8), onPlus: () => added++),
      );
      final word = tester.getRect(find.text('Watching'));
      final tall = height(tester);
      final score = find
          .ancestor(of: find.text('8'), matching: find.byType(Visibility))
          .first;
      expect(plus(), findsNothing);
      expect(tester.widget<Visibility>(score).visible, isTrue);
      await hover(tester);
      expect(plus(), findsOneWidget);
      expect(tester.widget<Visibility>(score).visible, isFalse);
      expect(tester.getRect(find.text('Watching')), word);
      expect(height(tester), tall);
      await tester.tap(plus());
      expect(added, 1);
      await pumpCard(tester, card(row(malId: 1, status: 'plan_to_watch')));
      await tester.pumpAndSettle();
      expect(plus(), findsNothing);
    });

    testWidgets('a bar only for a title in progress, garnet when watching; '
        'the rest say their length', (tester) async {
      await pumpCard(tester, card(row(malId: 1, watched: 3, episodes: 12)));
      ProgressBar bar() => tester.widget(find.byType(ProgressBar));
      expect(bar().share, 0.25);
      expect(bar().quiet, isFalse);
      await pumpCard(tester, card(row(malId: 1, status: 'on_hold')));
      expect(bar().quiet, isTrue);
      for (final status in ['completed', 'plan_to_watch']) {
        await pumpCard(
          tester,
          card(row(malId: 1, status: status, episodes: 12)),
        );
        expect(find.byType(ProgressBar), findsNothing, reason: status);
        expect(find.text('12 episodes'), findsOneWidget, reason: status);
      }
    });

    testWidgets('it takes exactly the height the grid sets aside, whatever '
        'it shows', (tester) async {
      for (final display in [
        const GridDisplay(),
        const GridDisplay(shown: {}),
        const GridDisplay(shown: {TitleProperty.yourScore}),
        const GridDisplay(shown: {TitleProperty.episodes}),
        const GridDisplay(shown: {TitleProperty.year, TitleProperty.malScore}),
        GridDisplay(shown: TitleProperty.values.toSet()),
        GridDisplay(shown: TitleProperty.values.toSet()).withoutStatus(),
      ]) {
        final aside = LibraryGridCard.heightFor(
          Tokens.gridCardMinWidth,
          TextScaler.noScaling,
          display,
        );
        for (final each in [
          row(malId: 1, malScore: 9.29, score: 10),
          row(malId: 1, name: 'Frieren: Beyond Journeys End, a long name'),
          row(name: 'Saved name'),
          row(name: '', malId: 1, hasDetails: false, episodes: null),
          row(malId: 1, seasonsDone: 1, seasonsTotal: 2, seasonNumber: 2),
        ]) {
          await pumpCard(tester, card(each, display: display));
          expect(height(tester), closeTo(aside, 0.01));
        }
      }
    });

    testWidgets('it never overflows, however narrow the count makes it', (
      tester,
    ) async {
      final long = row(
        malId: 1,
        malScore: 9.29,
        score: 10,
        watched: 1071,
        episodes: 1100,
        seasonsDone: 1,
        seasonsTotal: 12,
        seasonNumber: 11,
        name: 'Frieren: Beyond Journeys End, a very long name',
      );
      for (final (width, display) in [
        (41.0, GridDisplay(shown: TitleProperty.values.toSet())),
        (90.0, GridDisplay(shown: TitleProperty.values.toSet())),
        (45.0, wide),
        (110.0, wide),
        (240.0, wide),
        (240.0, wide.withoutStatus()),
        (90.0, const GridDisplay().withoutStatus()),
      ]) {
        await pumpCard(tester, card(long, display: display, width: width));
        expect(tester.takeException(), isNull, reason: '$width');
        // the numbers shrink where they must, and are never cut
        final count = tester.renderObject<RenderBox>(
          find.textContaining(' / ', findRichText: true).first,
        );
        expect(
          count.size.width,
          greaterThanOrEqualTo(
            count.getMaxIntrinsicWidth(double.infinity).floorToDouble(),
          ),
          reason: '$width',
        );
      }
    });

    testWidgets('a long status and a score of 10 keep their size on Auto\'s '
        'narrowest cards', (tester) async {
      for (final (width, status, word) in [
        (Tokens.gridCardNarrowMinWidth, 'completed', 'Completed'),
        (Tokens.gridCardMinWidth, 'rewatching', 'Rewatching'),
      ]) {
        await pumpCard(
          tester,
          card(row(malId: 1, status: status, score: 10), width: width),
        );
        // drawn at the size it was laid out at, not shrunk to fit
        expect(
          tester.getRect(find.text(word)).width,
          moreOrLessEquals(tester.getSize(find.text(word)).width),
          reason: word,
        );
      }
    });

    testWidgets('a tab of one status names it, so the card does not', (
      tester,
    ) async {
      await pumpCard(
        tester,
        card(row(malId: 1), display: const GridDisplay().withoutStatus()),
      );
      expect(find.text('Watching'), findsNothing);
      expect(find.byType(AppCheckbox), findsOneWidget);
    });

    testWidgets('what is left moves up beside the checkbox, and the card gets '
        'shorter by the line', (tester) async {
      const all = GridDisplay(
        shown: {
          TitleProperty.status,
          TitleProperty.episodes,
          TitleProperty.year,
        },
      );
      GridDisplay without(GridDisplay display, TitleProperty property) =>
          display.copyWith(shown: toggleProperty(display.shown, property));
      final noStatus = all.withoutStatus();
      final noEpisodes = without(noStatus, TitleProperty.episodes);
      final bare = without(noEpisodes, TitleProperty.year);
      final heights = <double>[];
      for (final (display, beside) in [
        (all, find.text('Watching')),
        (noStatus, find.byType(TitleProgress)),
        (noEpisodes, find.text('Frieren')),
        (bare, find.text('Frieren')),
      ]) {
        await pumpCard(
          tester,
          card(row(malId: 1, startDate: '2023'), display: display),
        );
        final box = tester.getRect(find.byType(AppCheckbox));
        final next = tester.getRect(beside);
        expect(next.left, box.right);
        expect(next.overlaps(box.inflate(1)), isTrue);
        heights.add(height(tester));
      }
      for (var i = 1; i < heights.length; i++) {
        expect(heights[i], lessThan(heights[i - 1]));
      }
    });

    testWidgets(
      'with no status a card\'s bar runs under its numbers, from edge '
      'to edge',
      (tester) async {
        await pumpCard(
          tester,
          card(row(malId: 1), display: const GridDisplay().withoutStatus()),
        );
        final bar = tester.getRect(find.byType(ProgressBar));
        final box = tester.getRect(find.byType(AppCheckbox));
        final whole = tester.getRect(find.byType(LibraryGridCard));
        expect(bar.left, box.left);
        expect(whole.right - bar.right, bar.left - whole.left);
        expect(bar.top, greaterThan(box.bottom));
      },
    );

    testWidgets('a title that just left the tab\'s status says its new one in '
        'the same room', (tester) async {
      final display = const GridDisplay().withoutStatus();
      final title = row(malId: 1, status: 'completed');
      await pumpCard(tester, card(title, display: display));
      final before = height(tester);
      expect(find.text('Completed'), findsNothing);
      await pumpCard(tester, card(title, display: display, showStatus: true));
      expect(find.text('Completed'), findsOneWidget);
      expect(height(tester), before);
    });

    testWidgets('a short name keeps the year and score right under it', (
      tester,
    ) async {
      double gap() =>
          tester.getTopLeft(find.byType(MalScoreLine)).dy -
          tester.getBottomLeft(find.byType(CoverImage)).dy;
      const display = GridDisplay(
        shown: {TitleProperty.status, TitleProperty.malScore},
      );
      await pumpCard(tester, card(row(malId: 1), display: display));
      final short = gap();
      await pumpCard(
        tester,
        card(
          row(malId: 1, name: 'Frieren: Beyond Journeys End, a long name'),
          display: display,
        ),
      );
      expect(gap(), greaterThan(short + Tokens.space3));
    });

    testWidgets('a wide card\'s cover is whole at its height, whatever shows', (
      tester,
    ) async {
      for (final display in [
        wide,
        wide.withoutStatus(),
        wide.copyWith(shown: const {}),
      ]) {
        await pumpCard(tester, card(row(malId: 1), display: display));
        final cover = tester.getSize(find.byType(CoverImage));
        expect(cover.height, closeTo(height(tester), 0.01));
        expect(cover.width, closeTo(cover.height * 2 / 3, 0.01));
      }
    });

    testWidgets('hover and held lighten the plate and move nothing', (
      tester,
    ) async {
      bool lit() => tester
          .widget<HoverMark>(
            find
                .descendant(
                  of: find.byType(LibraryGridCard),
                  matching: find.byType(HoverMark),
                )
                .first,
          )
          .on;
      await pumpCard(tester, card(row(malId: 1), held: true));
      expect(lit(), isTrue);
      await pumpCard(tester, card(row(malId: 1)));
      expect(lit(), isFalse);
      final rest = tester.getRect(find.byType(CoverImage));
      await hover(tester);
      expect(lit(), isTrue);
      expect(tester.getRect(find.byType(CoverImage)), rest);
    });

    testWidgets('a press shrinks the card the moment the button goes down', (
      tester,
    ) async {
      await pumpCard(tester, card(row(malId: 1)));
      final rest = tester.getRect(find.byType(CoverImage)).width;
      final mouse = await tester.startGesture(
        tester.getCenter(find.byType(CoverImage)),
        kind: PointerDeviceKind.mouse,
      );
      // the spring starts on this frame and has settled well under the
      // long press time, which asks for the menu instead
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        tester.getRect(find.byType(CoverImage)).width,
        closeTo(rest * Tokens.cardPressScale, 0.5),
      );
      await mouse.up();
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(CoverImage)).width,
        closeTo(rest, 0.01),
      );
    });

    testWidgets('loading details: skeletons, and it says so', (tester) async {
      await pumpCard(
        tester,
        card(row(name: '', malId: 1, hasDetails: false, episodes: null)),
      );
      expect(find.byType(Skeleton), findsWidgets);
      final semantics = tester.ensureSemantics();
      await tester.pump();
      expect(find.bySemanticsLabel(RegExp('Loading details')), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('resting on a card opens nothing', (tester) async {
      await pumpCard(tester, card(row(malId: 1)));
      await hover(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(CardDetails), findsNothing);
    });

    testWidgets('a tap opens and a right click asks for the menu', (
      tester,
    ) async {
      var opened = 0;
      final asked = <Offset>[];
      await pumpCard(
        tester,
        card(row(malId: 1), onOpen: () => opened++, onContextMenu: asked.add),
      );
      await tester.tap(find.text('Frieren'));
      expect(opened, 1);
      await tester.tap(find.text('Frieren'), buttons: kSecondaryButton);
      expect(asked, hasLength(1));
    });
  });
}
