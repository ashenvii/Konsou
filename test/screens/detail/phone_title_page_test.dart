import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/detail_providers.dart';
import 'package:konsou/app/rate_panel.dart';
import 'package:konsou/app/routes.dart';
import 'package:konsou/app/score_key.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/components/app_button.dart';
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
import 'package:konsou/screens/detail/entry_more_key.dart';
import 'package:konsou/screens/detail/jump_bar.dart';
import 'package:konsou/screens/detail/missing_panel.dart';
import 'package:konsou/screens/detail/overview_part.dart';
import 'package:konsou/shell/search_key.dart';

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

  testWidgets('on its side the whole top and the names fit one screen', (
    tester,
  ) async {
    await pump(tester, onSide);
    final search = tester.getRect(find.byType(SearchKey));
    for (final part in [
      find.widgetWithText(AppButton, 'Watching').hitTestable(),
      find.byType(EpisodeControl),
      find.byType(ScoreKey),
    ]) {
      final rect = tester.getRect(part);
      expect(rect.bottom, lessThan(tester.getRect(find.byType(JumpBar)).top));
      expect(rect.overlaps(search), isFalse);
    }
    expect(
      tester.getRect(find.byType(JumpBar)).bottom,
      moreOrLessEquals(onSide.height - 16),
    );
    expect(find.byType(EntryMoreKey).hitTestable(), findsOneWidget);
  });

  testWidgets('on its side the facts end above the search key', (tester) async {
    await pump(tester, onSide);
    await scrollTo(tester, 1000);
    expect(
      tester.getRect(find.byType(DetailFacts)).bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(SearchKey)).top),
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
}
