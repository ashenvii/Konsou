import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/detail_providers.dart';
import 'package:konsou/app/rate_panel.dart';
import 'package:konsou/app/routes.dart';
import 'package:konsou/app/score_key.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/components/app_button.dart';
import 'package:konsou/components/date_field.dart';
import 'package:konsou/components/episode_control.dart';
import 'package:konsou/components/pressable.dart';
import 'package:konsou/components/star_rating.dart';
import 'package:konsou/components/toast_view.dart';
import 'package:konsou/detail/title_entry.dart';
import 'package:konsou/gallery/detail_parts_section.dart';
import 'package:konsou/library/earlier_titles.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/screens/detail/detail_back_button.dart';
import 'package:konsou/screens/detail/detail_facts.dart';
import 'package:konsou/screens/detail/detail_top.dart';
import 'package:konsou/screens/detail/entry_controls.dart';
import 'package:konsou/screens/detail/entry_more_key.dart';
import 'package:konsou/screens/detail/franchise_section.dart';
import 'package:konsou/screens/detail/jump_bar.dart';
import 'package:konsou/screens/detail/missing_panel.dart';
import 'package:konsou/screens/detail/overview_part.dart';
import 'package:konsou/screens/detail/phone_heading.dart';
import 'package:konsou/screens/detail/bar_title.dart';

import '../../support/detail_app.dart';
import '../../support/phone_app.dart';

void main() {
  const upright = Size(360, 780);
  const onSide = Size(780, 360);
  const small = Size(568, 320);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<PhoneApp> pump(
    WidgetTester tester,
    Size size, {
    double textScale = 1,
    DetailPageData? page,
  }) async {
    final app = await pumpPhoneApp(
      tester,
      size: size,
      bars: const EdgeInsets.only(top: 24, bottom: 16),
      textScale: textScale,
      titlePages: buildDetailOverrides(
        page:
            page ??
            DetailPageData(details: frierenDetails(), entry: frierenEntry),
        order: sampleWatchOrder,
      ),
    );
    unawaited(app.router.push(buildTitlePath(frierenId)));
    await settle(tester);
    return app;
  }

  Future<void> scrollTo(WidgetTester tester, double offset) async {
    final view = find.descendant(
      of: find.byType(CustomScrollView).last,
      matching: find.byType(Scrollable),
    );
    final position = tester.state<ScrollableState>(view.first).position;
    position.jumpTo(offset.clamp(0, position.maxScrollExtent));
    await settle(tester);
  }

  // the names' row, and where it is scrolled to
  final row = find.descendant(
    of: find.byType(JumpBar),
    matching: find.byType(Scrollable),
  );
  double rowOffset(WidgetTester tester) =>
      tester.state<ScrollableState>(row).position.pixels;
  double pageOffset(WidgetTester tester) => tester
      .state<ScrollableState>(
        find
            .descendant(
              of: find.byType(CustomScrollView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      )
      .position
      .pixels;

  Finder nameOf(String label) =>
      find.descendant(of: find.byType(JumpBar), matching: find.text(label));

  void expectActiveInView(WidgetTester tester) {
    final bar = tester.widget<JumpBar>(find.byType(JumpBar));
    final name = tester.getRect(nameOf(bar.labels[bar.active]));
    final names = tester.getRect(row);
    expect(name.left, greaterThanOrEqualTo(names.left));
    expect(name.right, lessThanOrEqualTo(names.right));
  }

  for (final (size, scale) in const [
    (upright, 1.0),
    (Size(412, 915), 1.0),
    (onSide, 1.0),
    (small, 1.0),
    (upright, 2.0),
    (small, 2.0),
  ]) {
    testWidgets('every name is swiped to at $size, text at $scale', (
      tester,
    ) async {
      await pump(tester, size, textScale: scale);
      await scrollTo(tester, 700);
      final page = pageOffset(tester);
      expect(nameOf('More'), findsNothing);
      final labels = tester.widget<JumpBar>(find.byType(JumpBar)).labels;
      await tester.fling(row, const Offset(300, 0), 3000);
      await settle(tester);
      expect(rowOffset(tester), 0);
      for (final label in labels) {
        for (
          var i = 0;
          i < 30 &&
              tester.getRect(nameOf(label)).right > tester.getRect(row).right;
          i++
        ) {
          await tester.drag(row, const Offset(-60, 0));
          await settle(tester);
        }
        expect(nameOf(label).hitTestable(), findsOneWidget);
        final key = find.ancestor(
          of: nameOf(label),
          matching: find.byType(Pressable),
        );
        expect(tester.getSize(key).shortestSide, greaterThanOrEqualTo(48));
      }
      expect(pageOffset(tester), page);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the name in view comes into view, turned too', (tester) async {
    await pump(tester, upright);
    await scrollTo(tester, 99999);
    expect(rowOffset(tester), greaterThan(0));
    expectActiveInView(tester);
    for (final size in const [onSide, upright]) {
      tester.view.physicalSize = size;
      await settle(tester);
      expectActiveInView(tester);
    }
    await scrollTo(tester, 0);
    expect(rowOffset(tester), 0);
  });

  for (final name in const ['Watch order', 'What people think', 'Music']) {
    testWidgets('$name tapped from the top stays the one in view', (
      tester,
    ) async {
      await pump(tester, upright);
      await scrollTo(tester, 200);
      final names = tester.widget<JumpBar>(find.byType(JumpBar)).labels;
      // not dragUntilVisible, which moves the page too
      while (nameOf(name).hitTestable().evaluate().isEmpty) {
        await tester.drag(row, const Offset(-60, 0));
        await settle(tester);
      }
      expect(tester.widget<JumpBar>(find.byType(JumpBar)).stuck, isFalse);
      await tester.tap(nameOf(name));
      await settle(tester);
      await settle(tester);
      final bar = tester.widget<JumpBar>(find.byType(JumpBar));
      expect(names[bar.active], name);
      if (name == 'Watch order') {
        final heading = tester.getRect(find.byType(FranchiseSection));
        final foot = tester.getRect(find.byType(JumpBar)).bottom;
        expect(heading.top, moreOrLessEquals(foot, epsilon: 1));
      }
    });
  }

  testWidgets('a tapped part too near the end to reach the bar stays lit', (
    tester,
  ) async {
    // so tall that the page ends with several parts in view
    await pump(tester, const Size(412, 1900));
    await scrollTo(tester, 99999);
    String active() {
      final bar = tester.widget<JumpBar>(find.byType(JumpBar));
      return bar.labels[bar.active];
    }

    expect(active(), 'What people think');
    await scrollTo(tester, 300);
    await tester.drag(row, const Offset(-100, 0));
    await settle(tester);
    await tester.tap(nameOf('Music'));
    await settle(tester);
    expect(active(), 'Music');
    // the page is followed again once it moves on
    await scrollTo(tester, 0);
    expect(active(), 'About');
  });

  testWidgets('a tapped name goes straight to the middle', (tester) async {
    await pump(tester, upright);
    await scrollTo(tester, 700);
    await tester.drag(row, const Offset(-200, 0));
    await settle(tester);
    await tester.tap(nameOf('Music'));
    var before = rowOffset(tester);
    final ways = <double>{};
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (rowOffset(tester) != before) {
        ways.add((rowOffset(tester) - before).sign);
      }
      before = rowOffset(tester);
    }
    // it never turns back on the way
    expect(ways, hasLength(1));
    final bar = tester.widget<JumpBar>(find.byType(JumpBar));
    expect(bar.labels[bar.active], 'Music');
    expect(
      tester.getCenter(nameOf('Music')).dx,
      moreOrLessEquals(tester.getCenter(row).dx, epsilon: 1),
    );
  });

  testWidgets('the row stays where it was swiped as the bar sticks', (
    tester,
  ) async {
    await pump(tester, upright);
    await scrollTo(tester, 350);
    expect(tester.widget<JumpBar>(find.byType(JumpBar)).stuck, isFalse);
    await tester.drag(row, const Offset(-120, 0));
    await settle(tester);
    final swiped = rowOffset(tester);
    expect(swiped, greaterThan(0));
    final top = tester.getRect(find.byType(JumpBar)).top;
    await scrollTo(tester, 350 + top);
    expect(tester.widget<JumpBar>(find.byType(JumpBar)).stuck, isTrue);
    expect(rowOffset(tester), swiped);
  });

  testWidgets('a finger on the row keeps it, and one up it moves the page', (
    tester,
  ) async {
    await pump(tester, upright);
    await scrollTo(tester, 700);
    final finger = await tester.startGesture(tester.getCenter(row));
    await finger.moveBy(const Offset(-30, 0));
    await finger.moveBy(const Offset(-30, 0));
    await tester.pump();
    final held = rowOffset(tester);
    await scrollTo(tester, 99999);
    expect(rowOffset(tester), held);
    await finger.up();
    await settle(tester);

    final page = pageOffset(tester);
    await tester.drag(row, const Offset(0, 100));
    await settle(tester);
    expect(pageOffset(tester), lessThan(page));
  });

  testWidgets('on its side the whole top and the names fit one screen', (
    tester,
  ) async {
    await pump(tester, onSide);
    for (final part in [
      find.widgetWithText(AppButton, 'Watching').hitTestable(),
      find.byType(EpisodeControl),
      find.byType(ScoreKey),
    ]) {
      final rect = tester.getRect(part);
      expect(rect.bottom, lessThan(tester.getRect(find.byType(JumpBar)).top));
    }
    expect(
      tester.getRect(find.byType(JumpBar)).bottom,
      moreOrLessEquals(onSide.height - 16),
    );
    expect(find.byType(EntryMoreKey).hitTestable(), findsOneWidget);
  });

  testWidgets('on its side the facts end on the screen', (tester) async {
    await pump(tester, onSide);
    await scrollTo(tester, 1000);
    expect(
      tester.getRect(find.byType(DetailFacts)).bottom,
      lessThanOrEqualTo(onSide.height),
    );
    expect(find.byType(EntryMoreKey).hitTestable(), findsOneWidget);
  });

  testWidgets('turning the phone leaves one Back key in view', (tester) async {
    await pump(tester, onSide);
    await scrollTo(tester, 320);
    expect(tester.widget<JumpBar>(find.byType(JumpBar)).stuck, isTrue);
    // the upright top is far taller, so the bar is not at the top there
    tester.view.physicalSize = upright;
    await settle(tester);
    expect(tester.widget<JumpBar>(find.byType(JumpBar)).stuck, isFalse);
    expect(find.byType(DetailBackButton).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a note being typed is kept when the phone is turned', (
    tester,
  ) async {
    await pump(tester, upright);
    await scrollTo(tester, 350);
    await tester.tap(find.byType(EntryMoreKey).hitTestable());
    await settle(tester);
    await tester.tap(find.text('Edit entry'));
    await settle(tester);
    await tester.enterText(find.byType(EditableText).last, 'Sub this time.');
    for (final size in const [onSide, upright]) {
      tester.view.physicalSize = size;
      await settle(tester);
      expect(find.text('Sub this time.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('beside the names is no key that cannot be seen', (tester) async {
    await pump(tester, onSide);
    final names = tester.getRect(find.byType(JumpBar));
    await tester.tapAt(names.centerLeft + const Offset(40, 0));
    await settle(tester);
    expect(find.byType(JumpBar), findsOneWidget);
  });

  testWidgets('a listed title that did not load shows Retry at once', (
    tester,
  ) async {
    await pump(
      tester,
      onSide,
      page: const DetailPageData(
        entry: TitleEntry(
          entryId: 'a',
          status: EntryStatus.watching,
          episodesWatched: 4,
          malId: frierenId,
          finishedWatches: [],
          name: 'Sousou no Frieren',
        ),
        fetch: DetailFetch.offline,
      ),
    );
    expect(find.text('Retry').hitTestable(), findsOneWidget);
  });

  for (final (size, scale) in const [(small, 1.0), (onSide, 2.0)]) {
    testWidgets('a toast with stars and a question fits $size', (tester) async {
      final app = await pump(tester, size, textScale: scale);
      app.container
          .read(toastHostProvider.notifier)
          .show(
            ToastMessage(
              'Frieren completed',
              rateEntryId: 'a',
              review: const ReviewOffer(
                entryId: 'a',
                titles: [
                  EarlierTitle(malId: 1, name: 'Earlier', isExtra: false),
                ],
              ),
            ),
          );
      await settle(tester);
      expect(find.byType(StarRating), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.byType(ToastView)).top, greaterThan(0));
    });
  }

  testWidgets('a small phone on its side has one column', (tester) async {
    await pump(tester, small);
    final facts = tester.getRect(find.byType(DetailFacts, skipOffstage: false));
    final about = find.byType(OverviewPart, skipOffstage: false);
    expect(facts.top, greaterThanOrEqualTo(tester.getRect(about).bottom));
    expect(facts.width, greaterThan(small.width / 2));
  });

  testWidgets('a page that did not load says so on the first screen', (
    tester,
  ) async {
    await pump(
      tester,
      onSide,
      page: const DetailPageData(fetch: DetailFetch.offline),
    );
    expect(find.byType(MissingPanel), findsOneWidget);
    expect(find.text('Retry').hitTestable(), findsOneWidget);
  });

  for (final size in const [upright, onSide, small]) {
    testWidgets('all ten stars can be hit at $size', (tester) async {
      await pump(tester, size);
      await tester.tap(find.byType(ScoreKey));
      await settle(tester);
      final stars = find.descendant(
        of: find.byType(RatePanel),
        matching: find.byType(Pressable),
      );
      // Clear comes after the ten
      expect(stars.hitTestable(), findsNWidgets(11));
      final screen = Offset.zero & size;
      for (var i = 0; i < 10; i++) {
        final star = tester.getRect(stars.at(i));
        expect(star.shortestSide, greaterThanOrEqualTo(48));
        expect(star.intersect(screen), star);
      }
    });

    testWidgets('nothing spills at $size with text at twice the size', (
      tester,
    ) async {
      await pump(tester, size, textScale: 2);
      for (final offset in [0.0, 600.0, 1600.0, 99999.0]) {
        await scrollTo(tester, offset);
        expect(tester.takeException(), isNull);
      }
    });
  }

  const longName =
      'Tensei shitara Ken deshita to Omottara, Isekai no Yasashii Machi de '
      'Nonbiri Kurasu Hanashi ni Natte Shimatta Ken: The Second Winter';

  // over the heading's own, which is there and not in yet
  bool isCut(WidgetTester tester, String text) => tester
      .renderObject<RenderParagraph>(find.text(text).last)
      .didExceedMaxLines;

  for (final size in const [upright, onSide]) {
    testWidgets('a tap opens a name that is cut, and folds it, at $size', (
      tester,
    ) async {
      final page = DetailPageData(
        details: frierenDetails(name: longName),
        entry: frierenEntry,
      );
      await pump(tester, size, page: page);
      expect(isCut(tester, longName), isTrue);
      await tester.tap(find.text(longName).last);
      await settle(tester);
      expect(isCut(tester, longName), isFalse);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text(longName).last);
      await settle(tester);
      expect(isCut(tester, longName), isTrue);
    });
  }

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.byType(EntryMoreKey).hitTestable());
    await settle(tester);
    await tester.tap(find.text('Edit entry'));
    await settle(tester);
  }

  for (final size in const [upright, Size(320, 568), onSide]) {
    testWidgets(
      'the sheet keeps its keys whole at $size, text twice the size',
      (tester) async {
        await pump(tester, size, textScale: 2);
        await openSheet(tester);
        for (final word in const ['Cancel', 'Your entry', 'Done']) {
          expect(isCut(tester, word), isFalse, reason: word);
        }
        final title = tester.getRect(find.text('Your entry'));
        expect(title.overlaps(tester.getRect(find.text('Cancel'))), isFalse);
        expect(title.overlaps(tester.getRect(find.text('Done'))), isFalse);
      },
    );
  }

  for (final (size, scale) in const [
    (upright, 1.0),
    (Size(320, 568), 1.0),
    (Size(640, 320), 1.0),
    (onSide, 1.0),
    (Size(320, 568), 2.0),
    (onSide, 2.0),
  ]) {
    testWidgets('every day can be picked at $size, text at $scale', (
      tester,
    ) async {
      await pump(
        tester,
        size,
        textScale: scale,
        page: DetailPageData(
          details: frierenDetails(),
          entry: TitleEntry(
            entryId: 'a',
            status: EntryStatus.watching,
            episodesWatched: 4,
            malId: frierenId,
            // on the last of the six weeks of its month
            startedAt: DateTime(2023, 10, 31).millisecondsSinceEpoch,
            finishedWatches: const [],
          ),
        ),
      );
      await openSheet(tester);
      await tester.tap(find.byType(DateField));
      await settle(tester);
      expect(tester.takeException(), isNull);

      Finder day(int n) => find.bySemanticsLabel('$n Oct 2023');
      final screen = Offset.zero & size;
      // it opens on the day that is set
      final set = tester.getRect(day(31));
      expect(set.intersect(screen), set);
      expect(day(31).hitTestable(), findsOneWidget);

      final wide = size.width < 7 * 48 ? size.width / 7 : 48.0;
      for (var n = 1; n <= 31; n++) {
        await tester.ensureVisible(day(n));
        await settle(tester);
        expect(day(n).hitTestable(), findsOneWidget, reason: 'day $n');
        final rect = tester.getRect(day(n));
        expect(rect.width, moreOrLessEquals(wide));
        expect(rect.height, 48);
        expect(rect.left, greaterThanOrEqualTo(-0.01));
        expect(rect.right, lessThanOrEqualTo(size.width + 0.01));
        // under the name of its weekday
        const names = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
        final name = names[DateTime(2023, 10, n).weekday - 1];
        expect(
          rect.center.dx,
          moreOrLessEquals(tester.getCenter(find.text(name)).dx, epsilon: 0.5),
        );
      }
      await tester.ensureVisible(find.text('Clear'));
      await settle(tester);
      expect(find.text('Clear').hitTestable(), findsOneWidget);
      // clear of the bars above and below
      final month = tester.getRect(find.bySemanticsLabel('Previous month'));
      expect(month.top, greaterThanOrEqualTo(24));
      final clear = tester.getRect(find.text('Clear'));
      expect(clear.bottom, lessThanOrEqualTo(size.height - 16));
      expect(tester.takeException(), isNull);
    });
  }

  group('the heading', () {
    // where the names reach the bar
    double dockOf(WidgetTester tester) =>
        pageOffset(tester) +
        tester.getRect(find.byType(JumpBar)).top -
        JumpBar.height;
    Finder inHeading(Type type) => find.descendant(
      of: find.byType(PhoneHeading),
      matching: find.byType(type),
    );
    double shownOf(WidgetTester tester) => tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: inHeading(BarTitle),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;

    testWidgets('comes in without moving the page, and Back and the dots never '
        'leave', (tester) async {
      await pump(tester, upright);
      final dock = dockOf(tester);
      final view = find.descendant(
        of: find.byType(CustomScrollView).last,
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(view.first).position;
      final back = tester.getRect(inHeading(DetailBackButton));
      position.jumpTo(dock - 140);
      await tester.pump();
      var last = tester.getRect(find.byType(OverviewPart)).top;
      for (var offset = dock - 136; offset < dock + 80; offset += 4) {
        position.jumpTo(offset);
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pump();
        final now = tester.getRect(find.byType(OverviewPart)).top;
        expect(last - now, closeTo(4, 0.01), reason: 'at $offset');
        last = now;
        for (final key in [DetailBackButton, EntryMoreKey]) {
          expect(inHeading(key).hitTestable(), findsOneWidget);
        }
        expect(tester.getRect(inHeading(DetailBackButton)).left, back.left);
      }
    });

    testWidgets('has the title and the status once the names are under it, and '
        'a press on the title goes to the top', (tester) async {
      await pump(tester, upright);
      final dock = dockOf(tester);
      expect(shownOf(tester), 0);
      expect(inHeading(BarTitle).hitTestable(), findsNothing);
      await scrollTo(tester, dock + 10);
      expect(shownOf(tester), 1);
      expect(inHeading(EntryControls).hitTestable(), findsOneWidget);
      final heading = tester.getRect(inHeading(DetailBackButton));
      expect(
        tester.getRect(find.byType(JumpBar)).top,
        greaterThanOrEqualTo(heading.bottom - 4),
      );
      await tester.tap(inHeading(BarTitle));
      await settle(tester);
      await settle(tester);
      expect(pageOffset(tester), 0);
      expect(shownOf(tester), 0);
    });

    testWidgets('lets no press through to what went under it', (tester) async {
      await pump(tester, upright);
      final controls = find.descendant(
        of: find.byType(DetailTop),
        matching: find.byType(EpisodeControl),
      );
      expect(controls.hitTestable(), findsOneWidget);
      // its middle under the middle of the heading's row
      final row = tester.getRect(find.byType(PhoneHeading)).top;
      await scrollTo(tester, dockOf(tester) - 30);
      final middle = tester.getRect(controls).center.dy;
      expect(middle, inInclusiveRange(row, row + JumpBar.height));
      final box = tester.renderObject(controls);
      for (var x = 2.0; x < upright.width; x += 4) {
        final hit = tester.hitTestOnBinding(Offset(x, middle)).path;
        expect(hit.any((entry) => entry.target == box), isFalse, reason: '$x');
      }
    });

    testWidgets('is there at once with less motion asked for', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await pump(tester, upright);
      final view = find.descendant(
        of: find.byType(CustomScrollView).last,
        matching: find.byType(Scrollable),
      );
      tester
          .state<ScrollableState>(view.first)
          .position
          .jumpTo(dockOf(tester) + 10);
      await tester.pump();
      await tester.pump();
      expect(shownOf(tester), 1);
      await settle(tester);
    });
  });
}
