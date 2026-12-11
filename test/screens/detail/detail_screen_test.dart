import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:konsou/app/detail_providers.dart';
import 'package:konsou/app/entry_actions.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/routes.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/components/app_menu.dart';
import 'package:konsou/components/pressable.dart';
import 'package:konsou/components/app_button.dart';
import 'package:konsou/components/flat_key.dart';
import 'package:konsou/components/toast_view.dart';
import 'package:konsou/components/tag.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/detail/watch_order.dart';
import 'package:konsou/detail/watch_order_words.dart';
import 'package:konsou/gallery/detail_parts_section.dart';
import 'package:konsou/screens/detail/cover_viewer.dart';
import 'package:konsou/screens/detail/detail_back_button.dart';
import 'package:konsou/screens/detail/detail_frame.dart';
import 'package:konsou/screens/detail/detail_meta.dart';
import 'package:konsou/components/page_frame.dart';
import 'package:konsou/screens/detail/airing_tag.dart';
import 'package:konsou/screens/detail/detail_band.dart';
import 'package:konsou/screens/detail/hero_ground.dart';
import 'package:konsou/screens/detail/tone_light.dart';
import 'package:konsou/covers/cover_tone.dart';
import 'package:konsou/screens/detail/detail_top.dart';
import 'package:konsou/screens/detail/entry_controls.dart';
import 'package:konsou/screens/detail/jump_bar.dart';
import 'package:konsou/screens/detail/overview_part.dart';
import 'package:konsou/screens/detail/page_picker.dart';
import 'package:konsou/screens/detail/picture_viewer.dart';
import 'package:konsou/screens/detail/watch_order_card.dart';
import 'package:konsou/screens/detail/your_entry_sheet.dart';
import 'package:konsou/shell/app_shell.dart';
import 'package:konsou/shell/window_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/detail_app.dart';

import 'package:konsou/design/timings.dart';

/// Entry edits as the sheet makes them, recorded.
class SheetActions implements EntryActions {
  final calls = <String>[];

  @override
  Future<void> setNotes(String entryId, String text) async =>
      calls.add('notes $entryId $text');

  @override
  Future<void> setStartedDate(String entryId, DateTime? date) async =>
      calls.add('started $entryId $date');

  @override
  Future<void> removeWithUndo(List<String> entryIds) async =>
      calls.add('remove later ${entryIds.join(',')}');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

JumpBar bar(WidgetTester tester) =>
    tester.widget<JumpBar>(find.byType(JumpBar));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<GoRouter> open(
    WidgetTester tester,
    String path, {
    DetailPageData? page,
    WatchOrder order = const WatchOrder([]),
    Size size = const Size(1200, 800),
    double textScale = 1,
    EntryActions? actions,
    Future<PageTone?>? tone,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    // a title the scan found but has not read shows a shimmer until it is
    // read, which never happens here; with animations off it stands still
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final router = buildRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      detailApp(router, page: page, order: order, actions: actions, tone: tone),
    );
    await tester.pump(Timings.windowRestoreSettle);
    router.push(path);
    await tester.pumpAndSettle();
    return router;
  }

  // the page's own scroll, not the watch order's sideways one
  final page = find
      .descendant(
        of: find.byType(DetailFrame),
        matching: find.byType(Scrollable),
      )
      .first;

  final title = titlePath(frierenId);
  final onList = DetailPageData(details: frierenDetails(), entry: frierenEntry);

  testWidgets('a title not on the list offers Add to list and no entry', (
    tester,
  ) async {
    await open(tester, title);

    expect(
      find.descendant(
        of: find.byType(DetailTop),
        matching: find.text('Sousou no Frieren'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(DetailTop),
        matching: find.text('Add to list'),
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp('^Your score')), findsNothing);
    expect(find.bySemanticsLabel('More'), findsNothing);
    expect(find.text('Data from MyAnimeList'), findsOneWidget);
  });

  testWidgets('on the list everything is on one page, with no tabs', (
    tester,
  ) async {
    await open(tester, title, page: onList, order: sampleWatchOrder);

    expect(bar(tester).labels, containsAllInOrder(['Overview', 'Watch order']));
    expect(bar(tester).labels, isNot(contains('Your entry')));
    expect(find.bySemanticsLabel(RegExp(r' of 28 episodes$')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Your score')), findsOneWidget);
    expect(find.text(watchOrderSummary(sampleWatchOrder)), findsOneWidget);
    expect(find.byType(WatchOrderCard), findsWidgets);
    // the note reads under the synopsis
    expect(
      find.descendant(
        of: find.byType(OverviewPart),
        matching: find.text('Watch with the dub next time.'),
      ),
      findsOneWidget,
    );
  });

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit entry'));
    await tester.pumpAndSettle();
  }

  testWidgets('⋯ Edit entry opens the rest of the entry in a sheet', (
    tester,
  ) async {
    await open(tester, title, page: onList);
    await openSheet(tester);

    final sheet = find.byType(YourEntrySheet);
    expect(sheet, findsOneWidget);
    for (final said in [
      'Started',
      '6 Oct 2023',
      'Note',
      'Watch with the dub next time.',
      'Finished watches',
      'None yet',
      'Remove from list',
    ]) {
      expect(find.descendant(of: sheet, matching: find.text(said)), findsOne);
    }
    // Rewatch is only for a finished title, Wrong title only with matching
    expect(find.text('Rewatch'), findsNothing);
    expect(find.text('Wrong title'), findsNothing);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
  });

  testWidgets('the sheet saves the note on Done, not before', (tester) async {
    final actions = SheetActions();
    await open(tester, title, page: onList, actions: actions);
    await openSheet(tester);

    await tester.enterText(
      find.descendant(
        of: find.byType(YourEntrySheet),
        matching: find.byType(EditableText),
      ),
      'Sub this time.',
    );
    await tester.pump();
    expect(actions.calls, isEmpty);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(actions.calls, ['notes a Sub this time.']);
    expect(find.byType(YourEntrySheet), findsNothing);
  });

  testWidgets('Back with a change asks before the sheet goes', (tester) async {
    final actions = SheetActions();
    final router = await open(tester, title, page: onList, actions: actions);
    await openSheet(tester);
    await tester.enterText(
      find.descendant(
        of: find.byType(YourEntrySheet),
        matching: find.byType(EditableText),
      ),
      'Sub this time.',
    );
    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    expect(router.state.uri.toString(), title);

    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byType(YourEntrySheet), findsNothing);
    expect(actions.calls, isEmpty);
  });

  testWidgets('Remove from list goes at once, with Undo on the toast', (
    tester,
  ) async {
    final actions = SheetActions();
    await open(tester, title, page: onList, actions: actions);
    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove from list'));
    await tester.pumpAndSettle();
    expect(actions.calls, ['remove later a']);
  });

  testWidgets('a removal waiting on its toast is off the list at once', (
    tester,
  ) async {
    await open(tester, title, page: onList);
    Finder addKey() => find.descendant(
      of: find.byType(DetailTop),
      matching: find.text('Add to list'),
    );
    expect(addKey(), findsNothing);

    final removing = ProviderScope.containerOf(
      tester.element(find.byType(DetailFrame)),
    ).read(libraryRemovingProvider.notifier);
    removing.hide(['a']);
    await tester.pumpAndSettle();
    expect(addKey(), findsOneWidget);
    expect(find.bySemanticsLabel('More'), findsNothing);

    // Undo puts it back
    removing.show(['a']);
    await tester.pumpAndSettle();
    expect(addKey(), findsNothing);
  });

  testWidgets('offline with saved details says so and offers Retry', (
    tester,
  ) async {
    await open(
      tester,
      title,
      page: DetailPageData(
        details: frierenDetails(),
        fetch: DetailFetch.offline,
      ),
    );

    expect(find.text('Offline, showing saved details'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Data from MyAnimeList'), findsOneWidget);
  });

  testWidgets('offline with nothing saved cannot reach MyAnimeList', (
    tester,
  ) async {
    await open(
      tester,
      title,
      page: const DetailPageData(fetch: DetailFetch.offline),
    );

    expect(find.text("Can't reach MyAnimeList."), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    // nothing to add without the title's details
    expect(find.byType(EntryControls), findsNothing);
  });

  testWidgets('an adult title in Streamer mode hides its synopsis', (
    tester,
  ) async {
    await open(
      tester,
      title,
      page: DetailPageData(
        details: frierenDetails(nsfw: 'black'),
        isHidden: true,
      ),
    );

    expect(find.text('Synopsis hidden in Streamer mode'), findsOneWidget);
    expect(find.textContaining('Demon King'), findsNothing);
  });

  testWidgets('a not-linked entry shows the page picker and its controls', (
    tester,
  ) async {
    await open(tester, entryPath('n'));

    expect(find.text('Scott Pilgrim Takes Off'), findsOneWidget);
    expect(find.byType(PagePicker), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r' of \? episodes$')), findsOneWidget);
  });

  testWidgets('the floating back button goes as the bar comes up under it', (
    tester,
  ) async {
    await open(
      tester,
      title,
      page: onList,
      order: sampleWatchOrder,
      size: const Size(1200, 600),
    );
    // the one over the page, not the bar's own
    final back = find.byWidgetPredicate(
      (widget) =>
          widget is DetailBackButton &&
          find
              .ancestor(
                of: find.byWidget(widget),
                matching: find.byType(JumpBar),
              )
              .evaluate()
              .isEmpty,
    );
    double floating() => tester
        .widget<AnimatedOpacity>(
          find.ancestor(of: back, matching: find.byType(AnimatedOpacity)).first,
        )
        .opacity;
    expect(floating(), 1);

    // the bar's top just under the button's bottom, not yet at the top
    final position = tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(DetailFrame),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position;
    final barTop = tester.getTopLeft(find.byType(JumpBar)).dy;
    final pageTop = tester.getTopLeft(find.byType(DetailFrame)).dy;
    position.jumpTo(
      barTop - pageTop - PageFrame.edge - Tokens.controlHeight + 1,
    );
    await tester.pumpAndSettle();
    expect(bar(tester).stuck, isFalse);
    expect(floating(), 0);
  });

  testWidgets('the jump bar sticks at the top and takes the back button', (
    tester,
  ) async {
    await open(
      tester,
      title,
      page: onList,
      order: sampleWatchOrder,
      // short, but tall enough that the bar starts on screen under the top
      size: const Size(1200, 600),
    );
    expect(bar(tester).stuck, isFalse);
    expect(find.byType(DetailBackButton), findsNWidgets(2));

    await tester.drag(find.byType(DetailTop), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(bar(tester).stuck, isTrue);
    expect(tester.getTopLeft(find.byType(JumpBar)).dy, lessThan(100));
    // the floating one is gone; only the bar's own is left
    expect(find.byType(DetailBackButton), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(JumpBar),
        matching: find.text('Watching'),
      ),
      findsOneWidget,
    );

    // the title in the bar goes back to the top
    await tester.tap(
      find.descendant(
        of: find.byType(JumpBar),
        matching: find.text('Sousou no Frieren'),
      ),
    );
    await tester.pumpAndSettle();
    expect(bar(tester).stuck, isFalse);
  });

  testWidgets('the stuck bar is see-through and blurred, with no line', (
    tester,
  ) async {
    await open(
      tester,
      title,
      page: onList,
      order: sampleWatchOrder,
      size: const Size(1200, 600),
    );
    BackdropFilter glass() => tester.widget<BackdropFilter>(
      find.descendant(
        of: find.byType(JumpBar),
        matching: find.byType(BackdropFilter),
      ),
    );
    expect(glass().enabled, isFalse);

    await tester.drag(find.byType(DetailTop), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(bar(tester).stuck, isTrue);
    expect(glass().enabled, isTrue);
    final fill = tester.widget<AnimatedContainer>(
      find
          .descendant(
            of: find.byType(JumpBar),
            matching: find.byType(AnimatedContainer),
          )
          .first,
    );
    final ground = fill.decoration! as BoxDecoration;
    final line = fill.foregroundDecoration! as BoxDecoration;
    expect(ground.color!.a, closeTo(Tokens.barGlassAlpha, 0.01));
    expect((line.border! as Border).bottom.color.a, 0);
    // one row on a PC: the bar is as tall as before
    expect(tester.getSize(find.byType(JumpBar)).height, JumpBar.height);
  });

  testWidgets('on a phone width the top is centred under the cover', (
    tester,
  ) async {
    await open(
      tester,
      title,
      page: onList,
      order: sampleWatchOrder,
      size: const Size(390, 800),
    );
    final page = tester.getRect(find.byType(DetailTop));
    final poster = tester.getRect(
      find.byWidgetPredicate(
        (w) => w is Pressable && w.label == 'Open the cover full size',
      ),
    );
    final name = tester.getRect(
      find.descendant(
        of: find.byType(DetailTop),
        matching: find.text('Sousou no Frieren'),
      ),
    );
    final status = tester.getRect(
      find.descendant(
        of: find.byType(DetailTop),
        matching: find.text('Watching'),
      ),
    );
    expect(poster.center.dx, closeTo(page.center.dx, 1));
    expect(name.top, greaterThan(poster.bottom));
    expect(name.center.dx, closeTo(page.center.dx, 1));
    // the status key alone in its row, centred, ⋯ in the bar at the top
    expect(status.center.dx, closeTo(page.center.dx, 12));
    final more = tester.getRect(find.bySemanticsLabel('More').first);
    expect(more.top, lessThan(poster.top));
    expect(more.right, closeTo(page.right - PageFrame.edge, 1));
    // the band two by two
    final band = find.byType(DetailBand);
    Rect at(String text) =>
        tester.getRect(find.descendant(of: band, matching: find.text(text)));
    expect(at('Rank').top, closeTo(at('MAL score').top, 1));
    expect(at('Popularity').top, greaterThan(at('Rank').bottom));
    expect(at('Popularity').center.dx, closeTo(at('MAL score').center.dx, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the wheel scrolls the page under an open menu and closes it', (
    tester,
  ) async {
    await open(tester, title, page: onList, order: sampleWatchOrder);
    final status = find.descendant(
      of: find.byType(DetailTop),
      matching: find.text('Watching'),
    );
    await tester.tap(status);
    await tester.pumpAndSettle();
    expect(find.byType(AppMenu), findsOneWidget);
    double offset() => tester.state<ScrollableState>(page).position.pixels;
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(mouse.hover(const Offset(900, 600)));
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, 120)));
    await tester.pumpAndSettle();
    expect(offset(), greaterThan(0));
    expect(find.byType(AppMenu), findsNothing);
    // and on down to the foot and back, nothing left over the page
    for (var i = 0; i < 30; i++) {
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, 120)));
      await tester.pumpAndSettle();
    }
    final bottom = offset();
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, -120)));
    await tester.pumpAndSettle();
    expect(offset(), lessThan(bottom));
  });

  testWidgets('drawn as round 4: flat back, plain cover, no Overview heading, '
      'a small status key in the stuck bar', (tester) async {
    await open(
      tester,
      title,
      page: onList,
      order: sampleWatchOrder,
      size: const Size(1200, 600),
    );
    // Overview is named only in the section bar
    expect(
      find.descendant(
        of: find.byType(OverviewPart),
        matching: find.text('Overview'),
      ),
      findsNothing,
    );
    final top = tester.getRect(find.byType(DetailTop));
    final poster = tester.getRect(
      find.byWidgetPredicate(
        (w) => w is Pressable && w.label == 'Open the cover full size',
      ),
    );
    // a step lower than the floating back button, and the banner's drop
    expect(
      poster.top - top.top,
      DetailTop.titleTop + DetailTop.bannerDrop(phone: false),
    );
    expect(
      find.descendant(
        of: find.byType(DetailBackButton),
        matching: find.byType(FlatKey),
      ),
      // the floating one and the bar's, both flat
      findsNWidgets(2),
    );
    await tester.drag(find.byType(DetailTop), const Offset(0, -600));
    await tester.pumpAndSettle();
    final stuckKey = tester.widget<AppButton>(
      find.descendant(
        of: find.byType(JumpBar),
        matching: find.byType(AppButton),
      ),
    );
    // every key is one height, the stuck bar's too
    expect(
      tester.getSize(find.byWidget(stuckKey)).height,
      Tokens.controlHeight,
    );
  });

  testWidgets('the title leads; the rest steps down and stays soft', (
    tester,
  ) async {
    await open(tester, title, page: onList, size: const Size(1800, 900));
    final top = find.byType(DetailTop);
    Text text(Finder finder) =>
        tester.widget<Text>(find.descendant(of: top, matching: finder).first);

    final name = text(find.text('Sousou no Frieren'));
    expect(name.style?.fontSize, Tokens.text5);
    expect(name.style?.color, Tokens.ink);
    // the genres are tags
    expect(
      find.descendant(of: find.byType(Tag), matching: find.text('Adventure')),
      findsOneWidget,
    );
    // the order down the top: names, meta, then the controls
    Rect at(Finder finder) =>
        tester.getRect(find.descendant(of: top, matching: finder).first);
    expect(
      at(find.byType(DetailMeta)).top,
      greaterThan(at(find.text('Sousou no Frieren')).bottom),
    );
    expect(
      at(find.byType(EntryControls)).top,
      greaterThan(at(find.byType(DetailMeta)).bottom),
    );
  });

  testWidgets('the Japanese name is a soft line of its own under the other', (
    tester,
  ) async {
    await open(tester, title, page: onList, size: const Size(1800, 900));
    final top = find.byType(DetailTop);
    Finder inTop(String text) =>
        find.descendant(of: top, matching: find.text(text));
    final japanese = inTop('葬送のフリーレン');
    final other = inTop("Frieren: Beyond Journey's End");
    expect(japanese, findsOneWidget);
    expect(tester.widget<Text>(japanese).style?.color, Tokens.inkSoft);
    expect(
      tester.widget<Text>(japanese).style?.fontSize,
      tester.widget<Text>(other).style?.fontSize,
    );
    expect(
      tester.getRect(japanese).top,
      greaterThan(tester.getRect(other).bottom),
    );
    expect(
      tester
          .getRect(find.descendant(of: top, matching: find.byType(DetailMeta)))
          .top,
      greaterThan(tester.getRect(japanese).bottom),
    );
  });

  testWidgets('the banner is the first of MAL\'s pictures, or the cover', (
    tester,
  ) async {
    await open(tester, title, page: onList, size: const Size(1800, 900));
    expect(
      tester.widget<HeroGround>(find.byType(HeroGround)).bannerUrl,
      frierenDetails().pictures.first,
    );
  });

  testWidgets('pulled down past the top, the light and banner grow up into '
      'the space, and settle back', (tester) async {
    await open(tester, title, page: onList, size: const Size(1800, 900));
    // open() stills animations; this test needs the bounce to move
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();
    double scaleOf(String key) => tester
        .widget<Transform>(
          find.descendant(
            of: find.byKey(Key(key)),
            matching: find.byType(Transform),
          ),
        )
        .transform
        .getMaxScaleOnAxis();
    expect(scaleOf('hero-banner'), 1);
    final pull = await tester.startGesture(
      tester.getCenter(find.byType(DetailTop)),
    );
    await pull.moveBy(const Offset(0, 120));
    await tester.pump();
    expect(scaleOf('hero-banner'), greaterThan(1));
    expect(scaleOf('hero-light'), greaterThan(1));
    // the grown banner's top reaches the page's top, with no bare gap
    final banner = tester.getRect(
      find.descendant(
        of: find.byKey(const Key('hero-banner')),
        matching: find.byType(ShaderMask),
      ),
    );
    final page = tester.getRect(find.byType(DetailFrame));
    expect(banner.top, lessThanOrEqualTo(page.top + 0.5));
    // and nothing between it and the page clips it to the top's own box
    for (final stack in [
      find.descendant(
        of: find.byType(HeroGround),
        matching: find.byType(Stack),
      ),
      find.descendant(of: find.byType(DetailTop), matching: find.byType(Stack)),
    ]) {
      expect(tester.widget<Stack>(stack.first).clipBehavior, Clip.none);
    }
    await pull.up();
    await tester.pumpAndSettle();
    expect(scaleOf('hero-banner'), 1);
    expect(scaleOf('hero-light'), 1);
  });

  group('the cover\'s tone', () {
    const blue = Color(0xFF4E8EB6);
    PageTone saved(Color color, {bool nearPop = false}) =>
        (color: color, nearPop: nearPop, fresh: false);
    final poster = find.byWidgetPredicate(
      (w) => w is Pressable && w.label == 'Open the cover full size',
    );
    double glow(WidgetTester tester) =>
        tester.widget<ToneGlow>(find.byType(ToneGlow)).strength;
    // the wash on the facts band, as its first colour
    Color? wash(WidgetTester tester) {
      final boxes = tester.widgetList<DecoratedBox>(
        find.descendant(
          of: find.byType(DetailBand),
          matching: find.byType(DecoratedBox),
        ),
      );
      for (final box in boxes) {
        final gradient = (box.decoration as BoxDecoration).gradient;
        if (gradient is LinearGradient) return gradient.colors.first;
      }
      return null;
    }

    testWidgets('glows behind the poster and washes the top of the band', (
      tester,
    ) async {
      await open(tester, title, page: onList, tone: Future.value(saved(blue)));
      expect(glow(tester), 1);
      final light = tester.getRect(find.byType(ToneGlow));
      expect(light.center, tester.getRect(poster).center);
      expect(
        light.width - tester.getRect(poster).width,
        2 * Tokens.toneGlowReach * Tokens.detailPosterWidth,
      );
      expect(wash(tester), blue.withValues(alpha: Tokens.toneWash));
    });

    testWidgets('the glow ends at the foot of the top', (tester) async {
      await open(tester, title, page: onList, tone: Future.value(saved(blue)));
      final clip = find.ancestor(
        of: find.byType(ToneGlow),
        matching: find.byType(ClipRect),
      );
      expect(
        tester.getRect(clip.first).bottom,
        tester.getRect(find.byType(DetailTop)).bottom,
      );
    });

    testWidgets('a tone near garnet is drawn at half', (tester) async {
      await open(
        tester,
        title,
        page: onList,
        tone: Future.value(saved(const Color(0xFFB6706B), nearPop: true)),
      );
      expect(glow(tester), 0.5);
      expect(
        wash(tester),
        const Color(0xFFB6706B).withValues(alpha: Tokens.toneWash / 2),
      );
    });

    testWidgets('a grey cover tints nothing', (tester) async {
      await open(tester, title, page: onList, tone: Future.value(null));
      expect(find.byType(ToneGlow), findsNothing);
      expect(wash(tester), isNull);
    });

    testWidgets('an adult title in Streamer mode has no tone', (tester) async {
      await open(
        tester,
        title,
        page: DetailPageData(
          details: frierenDetails(nsfw: 'black'),
          isHidden: true,
        ),
        tone: Future.value(saved(blue)),
      );
      expect(find.byType(ToneGlow), findsNothing);
      expect(wash(tester), isNull);
    });

    testWidgets('a saved tone is there at once; one worked out just now '
        'fades in, unless motion is reduced', (tester) async {
      for (final (fresh, still, rises) in [
        (false, false, false),
        (true, false, true),
        (true, true, false),
      ]) {
        final tone = Completer<PageTone?>();
        await open(tester, title, page: onList, tone: tone.future);
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(disableAnimations: still);
        await tester.pump();
        tone.complete((color: blue, nearPop: false, fresh: fresh));
        // the tone lands, the spring starts, and runs a short way
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        final early = glow(tester);
        expect(early < 1, rises, reason: 'fresh $fresh, still $still');
        if (rises) expect(early, greaterThan(0));
        await tester.pumpAndSettle();
        expect(glow(tester), 1);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });

    testWidgets('on a phone width the glow sits behind the centred poster', (
      tester,
    ) async {
      await open(
        tester,
        title,
        page: onList,
        size: const Size(390, 844),
        tone: Future.value(saved(blue)),
      );
      expect(
        tester.getRect(find.byType(ToneGlow)).center,
        tester.getRect(poster).center,
      );
    });
  });

  testWidgets('a finished title has no airing tag', (tester) async {
    await open(tester, title, page: onList, size: const Size(1800, 900));
    expect(find.byType(AiringTag), findsNothing);
  });

  testWidgets('a title on the air has the airing tag over its name', (
    tester,
  ) async {
    // three weeks in, so episodes are out and more are to come
    final start = DateTime.now().subtract(const Duration(days: 21));
    final day =
        '${start.year}-${'${start.month}'.padLeft(2, '0')}-'
        '${'${start.day}'.padLeft(2, '0')}';
    await open(
      tester,
      title,
      page: DetailPageData(
        details: frierenDetails(
          airingStatus: 'currently_airing',
          startDate: day,
        ),
        entry: frierenEntry,
      ),
      size: const Size(1800, 900),
    );
    final top = find.byType(DetailTop);
    final tag = find.descendant(of: top, matching: find.byType(AiringTag));
    expect(tag, findsOneWidget);
    expect(tester.widget<AiringTag>(tag).rest, startsWith('EP '));
    expect(
      tester.getRect(tag).bottom,
      lessThan(
        tester
            .getRect(
              find.descendant(
                of: top,
                matching: find.text('Sousou no Frieren'),
              ),
            )
            .top,
      ),
    );
  });

  testWidgets('on a phone width the Japanese name is centred too', (
    tester,
  ) async {
    await open(tester, title, page: onList, size: const Size(390, 800));
    final page = tester.getRect(find.byType(DetailTop));
    final japanese = tester.getRect(
      find.descendant(
        of: find.byType(DetailTop),
        matching: find.text('葬送のフリーレン'),
      ),
    );
    expect(japanese.center.dx, closeTo(page.center.dx, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the band is four numbers in a row under the top', (
    tester,
  ) async {
    await open(tester, title, page: onList, size: const Size(1800, 900));
    final band = find.byType(DetailBand);
    Rect at(String text) => tester.getRect(
      find.descendant(of: band, matching: find.text(text)).first,
    );
    expect(at('Rank').top, closeTo(at('Popularity').top, 1));
    expect(at('Popularity').top, closeTo(at('Finish it').top, 1));
    expect(at('MAL score').top, closeTo(at('Rank').top, 1));
    expect(at('Rank').left, greaterThan(at('MAL score').right));
    // under the top and its controls, full width
    expect(
      tester.getRect(band).top,
      greaterThanOrEqualTo(tester.getRect(find.byType(DetailTop)).bottom - 1),
    );
    expect(
      tester.getRect(band).width,
      tester.getRect(find.byType(DetailTop)).width,
    );
    expect(
      find.descendant(
        of: find.byType(DetailTop),
        matching: find.byType(DetailBand),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byType(DetailMeta),
        matching: find.textContaining('28 episodes'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the cover is a poster at the left, the title beside it', (
    tester,
  ) async {
    await open(tester, title, page: onList, size: const Size(1800, 900));
    final top = tester.getRect(find.byType(DetailTop));
    final poster = tester.getRect(
      find.byWidgetPredicate(
        (w) => w is Pressable && w.label == 'Open the cover full size',
      ),
    );
    final name = tester.getRect(
      find.descendant(
        of: find.byType(DetailTop),
        matching: find.text('Sousou no Frieren'),
      ),
    );
    expect(poster.left, lessThan(top.left + Tokens.space5));
    expect(poster.width, closeTo(Tokens.detailPosterWidth, 1));
    expect(name.left, greaterThan(poster.right));
    // the text stands on the poster's foot
    final controls = tester.getRect(find.byType(EntryControls).first);
    expect(controls.bottom, closeTo(poster.bottom, 1));
  });

  testWidgets('nothing at the top is said twice below', (tester) async {
    await open(tester, title, page: onList, order: sampleWatchOrder);
    final info = find.byType(OverviewPart);
    for (final said in ['Genres', 'Studio', 'Season', 'Type', 'Episodes']) {
      expect(
        find.descendant(of: info, matching: find.text(said)),
        findsNothing,
      );
    }
  });

  testWidgets('a name in the jump bar jumps to its part', (tester) async {
    // wide enough that every name fits in the bar, in the wider test font
    await open(
      tester,
      title,
      page: onList,
      order: sampleWatchOrder,
      size: const Size(1800, 900),
    );
    await tester.tap(
      find.descendant(of: find.byType(JumpBar), matching: find.text('Stats')),
    );
    await tester.pumpAndSettle();
    expect(bar(tester).active, bar(tester).labels.indexOf('Stats'));
  });

  testWidgets('the toast sits at the foot of the page', (tester) async {
    await open(tester, title);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(AppShell)),
    );

    container.read(toastHostProvider.notifier).show(ToastMessage('Episode 5'));
    await tester.pump();

    expect(
      tester.getRect(find.byType(ToastView)).bottom,
      lessThanOrEqualTo(800),
    );
    container.read(toastHostProvider.notifier).dismiss();
    await tester.pump();
  });

  testWidgets('a click on the cover opens it full size, Escape closes it', (
    tester,
  ) async {
    await open(tester, title, page: onList);
    final opener = find.byWidgetPredicate(
      (w) => w is Pressable && w.label == 'Open the cover full size',
    );
    await tester.tap(opener);
    await tester.pumpAndSettle();
    expect(find.byType(CoverViewer), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(CoverViewer), findsNothing);
  });

  testWidgets('a picture opens full size and the arrows move through them', (
    tester,
  ) async {
    await open(tester, title, page: onList);
    final first = find.byWidgetPredicate(
      (w) => w is Pressable && w.label == 'Open picture 1 full size',
    );
    await tester.scrollUntilVisible(first, 300, scrollable: page);
    await tester.ensureVisible(first);
    await tester.pumpAndSettle();
    await tester.tap(first);
    await tester.pumpAndSettle();
    expect(find.byType(PictureViewer), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(find.text('2 / 3'), findsOneWidget);
    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is Pressable && w.label == 'Earlier picture',
      ),
    );
    await tester.pump();
    expect(find.text('1 / 3'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(PictureViewer), findsNothing);
  });

  testWidgets('songs read as a track list, each its own row', (tester) async {
    await open(tester, title, page: onList);
    expect(find.text('Openings'), findsOneWidget);
    expect(find.text('Endings'), findsOneWidget);
    expect(find.text('OP 2'), findsOneWidget);
    expect(find.text('ED 1'), findsOneWidget);
    expect(find.text('Paper Lanterns'), findsOneWidget);
    expect(find.text('3 songs'), findsOneWidget);
  });

  group('every window size', () {
    // a phone, the smallest window Konsou allows and a 4K screen, with the
    // text at normal size and at 150%; nothing may spill over
    for (final size in [
      // a 390 phone's page, beside the desktop rail the test shell keeps
      const Size(390 + Tokens.railWidth, 844),
      WindowConfig.minSize,
      const Size(3840, 2160),
    ]) {
      for (final textScale in [1.0, 1.5]) {
        testWidgets('${size.width.round()} wide, text at $textScale', (
          tester,
        ) async {
          // the desktop title bar is not a phone's frame, which comes with
          // the Android work; only the page is held to the phone width
          if (size.width < Tokens.phoneWidth) {
            final report = FlutterError.onError;
            FlutterError.onError = (details) {
              final shell = details.toString().contains('lib/shell/');
              if (!shell) report?.call(details);
            };
            addTearDown(() => FlutterError.onError = report);
          }
          await open(
            tester,
            title,
            page: onList,
            order: sampleWatchOrder,
            size: size,
            textScale: textScale,
          );
          expect(tester.takeException(), isNull);
          // down to the foot, past every part
          await tester.scrollUntilVisible(
            find.text('Data from MyAnimeList'),
            300,
            scrollable: page,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
