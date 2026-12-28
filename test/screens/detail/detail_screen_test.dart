import 'dart:async';
import 'dart:io';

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
import 'package:konsou/components/cover_image.dart';
import 'package:konsou/components/pressable.dart';
import 'package:konsou/components/skeleton_line.dart';
import 'package:konsou/components/skeleton_lines.dart';
import 'package:konsou/components/app_button.dart';
import 'package:konsou/components/flat_key.dart';
import 'package:konsou/components/toast_view.dart';
import 'package:konsou/components/tag.dart';
import 'package:konsou/design/timings.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/detail/streamer_mode.dart';
import 'package:konsou/detail/title_details.dart';
import 'package:konsou/detail/title_entry.dart';
import 'package:konsou/detail/watch_order.dart';

import 'package:konsou/gallery/detail_parts_section.dart';
import 'package:konsou/library/earlier_titles.dart';
import 'package:konsou/components/earlier_review.dart';
import 'package:konsou/screens/detail/cover_viewer.dart';
import 'package:konsou/screens/detail/detail_back_button.dart';
import 'package:konsou/screens/detail/detail_frame.dart';
import 'package:konsou/screens/detail/detail_facts.dart';
import 'package:konsou/components/page_frame.dart';
import 'package:konsou/screens/detail/airing_tag.dart';
import 'package:konsou/screens/detail/detail_band.dart';
import 'package:konsou/screens/detail/hero_ground.dart';
import 'package:konsou/screens/detail/title_cover.dart';
import 'package:konsou/screens/detail/detail_header.dart';
import 'package:konsou/components/picture_crop.dart';
import 'package:konsou/screens/detail/detail_top.dart';
import 'package:konsou/screens/detail/entry_controls.dart';
import 'package:konsou/screens/detail/jump_bar.dart';
import 'package:konsou/screens/detail/missing_panel.dart';
import 'package:konsou/screens/detail/overview_part.dart';
import 'package:konsou/screens/detail/page_picker.dart';
import 'package:konsou/screens/detail/picture_viewer.dart';
import 'package:konsou/screens/detail/pictures_part.dart';
import 'package:konsou/screens/detail/trailers_part.dart';
import 'package:konsou/screens/detail/franchise_section.dart';
import 'package:konsou/screens/detail/your_entry_sheet.dart';
import 'package:konsou/shell/app_shell.dart';
import 'package:konsou/shell/window_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/detail_app.dart';
import '../../support/pump_widget.dart';

/// Entry edits as the sheet makes them, recorded.
class SheetActions implements EntryActions {
  final calls = <String>[];

  /// Whether a note or a date can be saved.
  var saves = true;

  @override
  Future<bool> setNotes(String entryId, String text) async {
    calls.add('notes $entryId $text');
    return saves;
  }

  @override
  Future<bool> setStartedDate(String entryId, DateTime? date) async {
    calls.add('started $entryId $date');
    return saves;
  }

  @override
  Future<void> dropReminder(String entryId) async =>
      calls.add('drop reminder $entryId');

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

  final title = buildTitlePath(frierenId);

  // Frieren's page unless [path] says another
  Future<GoRouter> open(
    WidgetTester tester, {
    String? path,
    FutureOr<DetailPageData>? page,
    FutureOr<WatchOrder> order = const WatchOrder([]),
    Size size = const Size(1200, 800),
    double textScale = 1,
    EntryActions? actions,
    File? cover,
    List<EarlierTitle> reminders = const [],
    bool hidden = false,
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
    final router = await pushInApp(
      tester,
      path ?? title,
      (router) => detailApp(
        router,
        page: page,
        order: order,
        actions: actions,
        reminders: reminders,
        hidden: hidden,
        cover: cover,
        coverLook: cover == null
            ? null
            : PictureLook(file: cover, width: 425, height: 600, rows: const []),
      ),
    );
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

  final onList = DetailPageData(details: frierenDetails(), entry: frierenEntry);

  // Frieren's page on the list, with its watch order
  Future<GoRouter> openOnList(
    WidgetTester tester, {
    Size size = const Size(1200, 800),
  }) => open(tester, page: onList, order: sampleWatchOrder, size: size);

  testWidgets('a title not on the list offers Add to list and no entry', (
    tester,
  ) async {
    await open(tester);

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
    await openOnList(tester);

    expect(bar(tester).labels, containsAllInOrder(['About', 'Watch order']));
    expect(bar(tester).labels, isNot(contains('Your entry')));
    expect(find.bySemanticsLabel(RegExp(r' of 28 episodes$')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Your score')), findsOneWidget);
    expect(find.byType(FranchiseSection), findsOneWidget);
    // the note reads under the synopsis
    expect(
      find.descendant(
        of: find.byType(OverviewPart),
        matching: find.text('Watch with the dub next time.'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('earlier titles kept for later have a line that opens their '
      'review on its own, and a key that drops it', (tester) async {
    final actions = SheetActions();
    await open(
      tester,
      page: onList,
      actions: actions,
      reminders: const [
        EarlierTitle(malId: 1, name: 'Season one', isExtra: false),
      ],
    );
    expect(find.text('1 earlier title is not on your list'), findsOneWidget);
    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    expect(find.byType(EarlierReview), findsOneWidget);
    // no message under it, and none left once it closes
    expect(find.byType(ToastView), findsNothing);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(find.byType(EarlierReview), findsNothing);
    expect(find.byType(ToastView), findsNothing);
    expect(actions.calls, isEmpty);
    await tester.tap(find.bySemanticsLabel('Remove reminder'));
    expect(actions.calls, ['drop reminder ${frierenEntry.entryId}']);
  });

  Future<void> typeNote(WidgetTester tester, String text) => tester.enterText(
    find.descendant(
      of: find.byType(YourEntrySheet),
      matching: find.byType(EditableText),
    ),
    text,
  );

  ScrollPosition pageScroll(WidgetTester tester) =>
      tester.state<ScrollableState>(page).position;

  // where the top's name sits
  Rect nameRect(WidgetTester tester) => tester.getRect(
    find.descendant(
      of: find.byType(DetailTop),
      matching: find.text('Sousou no Frieren'),
    ),
  );

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit entry'));
    await tester.pumpAndSettle();
  }

  testWidgets('⋯ Edit entry opens the rest of the entry in a sheet', (
    tester,
  ) async {
    await open(tester, page: onList);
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
    await open(tester, page: onList, actions: actions);
    await openSheet(tester);

    await typeNote(tester, 'Sub this time.');
    await tester.pump();
    expect(actions.calls, isEmpty);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(actions.calls, ['notes a Sub this time.']);
    expect(find.byType(YourEntrySheet), findsNothing);
  });

  testWidgets('a note that cannot be saved stays in the open sheet', (
    tester,
  ) async {
    final actions = SheetActions()..saves = false;
    await open(tester, page: onList, actions: actions);
    await openSheet(tester);
    await typeNote(tester, 'Sub this time.');
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(YourEntrySheet), findsOneWidget);
    expect(find.text('Sub this time.'), findsOneWidget);

    actions.saves = true;
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(YourEntrySheet), findsNothing);
    expect(actions.calls, ['notes a Sub this time.', 'notes a Sub this time.']);
  });

  group('a note left half written', () {
    const key = 'noteDraft.a';
    const line = 'From last time, not saved yet.';

    Future<String?> kept() async =>
        (await SharedPreferences.getInstance()).getString(key);

    testWidgets('is kept on the device a moment after the last key, and Done '
        'forgets it', (tester) async {
      await open(tester, page: onList, actions: SheetActions());
      await openSheet(tester);
      await typeNote(tester, 'Sub this');
      await tester.pump(Timings.draftSettle ~/ 2);
      expect(await kept(), isNull);
      await tester.pump(Timings.draftSettle);
      expect(await kept(), 'Sub this');

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(await kept(), isNull);
    });

    testWidgets('is back in the sheet the next time, and says so', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({key: 'Sub this'});
      final actions = SheetActions();
      await open(tester, page: onList, actions: actions);
      await openSheet(tester);
      expect(find.text('Sub this'), findsOneWidget);
      expect(find.text(line), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(actions.calls, ['notes a Sub this']);
      expect(await kept(), isNull);
    });

    testWidgets('is asked about on Cancel, and Discard forgets it', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({key: 'Sub this'});
      await open(tester, page: onList, actions: SheetActions());
      await openSheet(tester);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await kept(), 'Sub this');
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(await kept(), isNull);
      await openSheet(tester);
      expect(find.text(line), findsNothing);
    });

    testWidgets('is kept when the page goes from under the sheet', (
      tester,
    ) async {
      await open(tester, page: onList, actions: SheetActions());
      await openSheet(tester);
      await typeNote(tester, 'Sub this');
      await tester.pumpWidget(const SizedBox());
      expect(await kept(), 'Sub this');
    });
  });

  group('a sync changes the entry while the sheet is open', () {
    // the note and the start date as another device left them
    Future<void> bringIn(WidgetTester tester) async {
      ProviderScope.containerOf(tester.element(find.byType(DetailFrame)))
          .read(detailPageProvider(frierenId).notifier)
          .state = AsyncData(
        DetailPageData(
          details: frierenDetails(),
          entry: TitleEntry(
            entryId: 'a',
            status: frierenEntry.status,
            episodesWatched: 4,
            malId: frierenId,
            notes: 'From the phone.',
            startedAt: DateTime(2023, 11, 2).millisecondsSinceEpoch,
            finishedWatches: const [],
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Finder inSheet(String text) => find.descendant(
      of: find.byType(YourEntrySheet),
      matching: find.text(text),
    );

    testWidgets('what was not touched follows it, and Done saves nothing', (
      tester,
    ) async {
      final actions = SheetActions();
      await open(tester, page: onList, actions: actions);
      await openSheet(tester);
      await bringIn(tester);
      expect(inSheet('From the phone.'), findsOneWidget);
      expect(inSheet('2 Nov 2023'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(actions.calls, isEmpty);
    });

    testWidgets('a note being written stays, and only it is saved', (
      tester,
    ) async {
      final actions = SheetActions();
      await open(tester, page: onList, actions: actions);
      await openSheet(tester);
      await typeNote(tester, 'Sub this time.');
      await bringIn(tester);
      expect(inSheet('Sub this time.'), findsOneWidget);
      expect(inSheet('2 Nov 2023'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(actions.calls, ['notes a Sub this time.']);
    });
  });

  testWidgets('Back with a change asks before the sheet goes', (tester) async {
    final actions = SheetActions();
    final router = await open(tester, page: onList, actions: actions);
    await openSheet(tester);
    await typeNote(tester, 'Sub this time.');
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
    await open(tester, page: onList, actions: actions);
    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove from list'));
    await tester.pumpAndSettle();
    expect(actions.calls, ['remove later a']);
  });

  testWidgets('a removal waiting on its toast is off the list at once', (
    tester,
  ) async {
    await open(tester, page: onList);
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
      page: DetailPageData(
        details: frierenDetails(),
        fetch: DetailFetch.offline,
      ),
    );

    expect(find.text('Offline, showing saved details'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Data from MyAnimeList'), findsOneWidget);
  });

  testWidgets('offline with nothing saved says so in a panel', (tester) async {
    await open(tester, page: const DetailPageData(fetch: DetailFetch.offline));

    expect(find.byType(MissingPanel), findsOneWidget);
    expect(find.text('This page has not loaded'), findsOneWidget);
    expect(find.textContaining('You are offline.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    // nothing to add without the title's details
    expect(find.byType(EntryControls), findsNothing);
  });

  final skeleton = find.descendant(
    of: find.byType(DetailTop),
    matching: find.byType(SkeletonLines),
  );

  testWidgets('while the saved page is read the top is a skeleton, then the '
      'page', (tester) async {
    final read = Completer<DetailPageData>();
    await open(tester, page: read.future);
    expect(skeleton, findsOneWidget);
    expect(find.byType(EntryControls), findsNothing);
    expect(find.text('This title could not be read.'), findsNothing);

    read.complete(onList);
    await tester.pumpAndSettle();
    expect(skeleton, findsNothing);
    expect(nameRect(tester).isEmpty, isFalse);
    expect(find.byType(EntryControls), findsWidgets);
  });

  testWidgets('the top stands alone until the franchise is read, then every '
      'part comes in at once and nothing moves', (tester) async {
    final order = Completer<WatchOrder>();
    await open(tester, page: onList, order: order.future);

    expect(find.byType(DetailFacts), findsNothing);
    expect(find.byType(OverviewPart), findsNothing);
    expect(find.byType(JumpBar), findsNothing);
    final top = tester.getRect(find.byType(DetailTop));

    order.complete(sampleWatchOrder);
    await tester.pump();
    await tester.pump();
    expect(find.byType(DetailFacts), findsOneWidget);
    expect(find.byType(FranchiseSection), findsOneWidget);
    expect(bar(tester).labels.take(2), ['About', 'Watch order']);
    expect(tester.getRect(find.byType(DetailTop)), top);
  });

  testWidgets('a title fetched for the first time is a skeleton with nothing '
      'to press yet', (tester) async {
    await open(tester, page: const DetailPageData(fetch: DetailFetch.running));
    expect(skeleton, findsOneWidget);
    expect(find.byType(EntryControls), findsNothing);
    // the numbers, facts and first sections wait in their places
    expect(
      find.descendant(
        of: find.byType(DetailBand),
        matching: find.byType(SkeletonLine),
      ),
      findsNWidgets(4),
    );
    expect(
      find.descendant(
        of: find.byType(DetailFacts),
        matching: find.byType(SkeletonLine),
      ),
      findsWidgets,
    );
    expect(bar(tester).labels, ['About', 'Pictures', 'What people think']);
    expect(find.byType(MissingPanel), findsNothing);
    expect(find.text('Retry'), findsNothing);
    expect(find.text('Data from MyAnimeList'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a page MAL no longer has says so, with nothing to retry', (
    tester,
  ) async {
    await open(tester, page: const DetailPageData(fetch: DetailFetch.gone));
    expect(find.text('This page is gone'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
    expect(find.byType(SkeletonLines), findsNothing);
    expect(find.byType(EntryControls), findsNothing);
  });

  testWidgets('a page MAL no longer has still shows the saved details', (
    tester,
  ) async {
    await open(
      tester,
      page: DetailPageData(
        details: onList.details,
        entry: onList.entry,
        fetch: DetailFetch.gone,
      ),
    );
    expect(
      find.text('MyAnimeList no longer has this page, showing saved details'),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsNothing);
    expect(nameRect(tester).isEmpty, isFalse);
    expect(find.byType(OverviewPart), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r' of 28 episodes$')), findsOneWidget);
  });

  group('a long title', () {
    const longName =
        'The Long Road Home of the Retired Hero Who Only Wanted a Quiet Shop '
        'by the Sea but Was Asked to Save the Kingdom One Last Time, and Then '
        'Once More After That, With the Whole Village Coming Along';
    for (final (size, fontSize) in [
      (const Size(1200, 600), Tokens.text6),
      // a 390 phone's page, beside the desktop rail the test shell keeps
      (const Size(390 + Tokens.railWidth, 800), Tokens.text4),
    ]) {
      testWidgets('is cut to a few lines, ${size.width.round()} wide', (
        tester,
      ) async {
        await open(
          tester,
          page: DetailPageData(
            details: frierenDetails(name: longName, otherName: longName * 2),
            entry: frierenEntry,
          ),
          size: size,
        );
        Rect inTop(Finder finder) => tester.getRect(
          find.descendant(of: find.byType(DetailTop), matching: finder).first,
        );
        final top = tester.getRect(find.byType(DetailTop));
        final name = inTop(find.text(longName));
        final other = inTop(lineOf(find.textContaining(longName * 2)));
        expect(name.height, inInclusiveRange(2 * fontSize, 3.5 * fontSize));
        expect(name.left, greaterThanOrEqualTo(top.left + PageFrame.edge));
        expect(name.right, lessThanOrEqualTo(top.right - PageFrame.edge));
        expect(other.top, greaterThan(name.bottom));
        expect(other.right, lessThanOrEqualTo(top.right - PageFrame.edge));
        expect(
          inTop(find.byType(EntryControls)).top,
          greaterThan(other.bottom),
        );
        expect(tester.takeException(), isNull);

        // in the stuck bar it is clear of the status key; on a phone it may
        // step aside for the keys, which stay on the page
        pageScroll(tester).jumpTo(top.height + 200);
        await tester.pumpAndSettle();
        expect(bar(tester).stuck, isTrue);
        Finder inBar(Finder finder) =>
            find.descendant(of: find.byType(JumpBar), matching: finder);
        final key = tester.getRect(inBar(find.byType(EntryControls)));
        expect(key.right, lessThanOrEqualTo(top.right - PageFrame.edge));
        final barName = inBar(find.text(longName));
        if (size.width >= Tokens.phoneWidth) {
          expect(tester.getRect(barName).right, lessThan(key.left));
        } else {
          expect(barName, findsNothing);
        }
        expect(tester.takeException(), isNull);
      });
    }
  });

  // Frieren with only a few facts saved
  TitleDetails little({bool isFull = true, double? score}) => TitleDetails(
    malId: frierenId,
    name: 'Sousou no Frieren',
    isFull: isFull,
    fetchedAt: 0,
    mediaType: 'tv',
    studios: const ['Madhouse'],
    genres: const ['Fantasy'],
    score: score,
  );

  testWidgets('offline with only the short details says the rest has not '
      'loaded, with one Retry', (tester) async {
    await open(
      tester,
      page: DetailPageData(
        details: little(isFull: false, score: 9.27),
        fetch: DetailFetch.offline,
      ),
    );
    final band = find.byType(DetailBand);
    expect(
      find.descendant(of: band, matching: find.text('9.27')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: band, matching: find.text('Not loaded')),
      findsNWidgets(3),
    );
    expect(find.text('The rest has not loaded'), findsOneWidget);
    expect(find.text('Offline, showing saved details'), findsNothing);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Nothing here yet'), findsNothing);
  });

  testWidgets('a short name stands centred on a phone', (tester) async {
    await open(
      tester,
      page: const DetailPageData(
        details: TitleDetails(
          malId: frierenId,
          name: 'Mushi',
          isFull: true,
          fetchedAt: 0,
        ),
      ),
      size: const Size(390, 1600),
    );
    final top = tester.getRect(find.byType(DetailTop));
    final name = find.descendant(
      of: find.byType(DetailTop),
      matching: find.text('Mushi'),
    );
    expect(tester.getRect(name).center.dx, closeTo(top.center.dx, 1));
  });

  testWidgets('a title with everything has no word on what is missing', (
    tester,
  ) async {
    await open(tester, page: onList, size: const Size(1200, 4000));
    expect(find.textContaining('Not on MyAnimeList yet'), findsNothing);
    expect(find.textContaining('Not loaded'), findsNothing);
  });

  group('a title with no synopsis, pictures or optional parts', () {
    const bare = TitleDetails(
      malId: frierenId,
      name: 'Sousou no Frieren',
      isFull: true,
      fetchedAt: 0,
    );
    for (final size in [const Size(1200, 800), const Size(390, 1600)]) {
      testWidgets(
        'says what is missing in place of each, ${size.width.round()} wide',
        (tester) async {
          await open(
            tester,
            page: const DetailPageData(details: bare),
            size: size,
          );
          expect(nameRect(tester).isEmpty, isFalse);
          expect(find.text('Add to list'), findsWidgets);
          for (final part in [
            OverviewPart,
            FranchiseSection,
            AiringTag,
            SkeletonLines,
            DetailBand,
          ]) {
            expect(find.byType(part), findsNothing, reason: '$part');
          }
          expect(
            tester.widget<DetailFrame>(find.byType(DetailFrame)).parts,
            isEmpty,
          );
          expect(find.textContaining('Not on MyAnimeList yet'), findsOneWidget);
          expect(find.text('Nothing here yet'), findsOneWidget);
          expect(find.text('Data from MyAnimeList'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets('keeps its facts beside or over the panel, '
          '${size.width.round()} wide', (tester) async {
        await open(
          tester,
          page: DetailPageData(details: little()),
          size: size,
        );
        final facts = tester.getRect(find.byType(DetailFacts));
        expect(find.text('Madhouse'), findsNWidgets(2));
        expect(find.text('Fantasy'), findsOneWidget);
        final credit = tester.getRect(find.text('Data from MyAnimeList'));
        final panel = tester.getRect(find.byType(MissingPanel));
        expect(credit.top, greaterThan(panel.bottom));
        expect(credit.left, panel.left);
        if (size.width >= Tokens.phoneWidth) {
          expect(facts.width, Tokens.detailFactsWidth);
          expect(panel.right, lessThan(facts.left));
          expect(panel.top, facts.top);
        } else {
          expect(panel.top, greaterThan(facts.bottom));
        }
        expect(tester.takeException(), isNull);
      });
    }
  });

  for (final hidden in [false, true]) {
    testWidgets('an adult title ${hidden ? 'hides' : 'has'} its texts and '
        'pictures with Streamer mode ${hidden ? 'on' : 'off'}', (tester) async {
      await open(
        tester,
        // the whole page at once
        size: const Size(1200, 6000),
        hidden: hidden,
        order: const WatchOrder([
          WatchOrderRow(
            malId: frierenId,
            name: 'Sousou no Frieren',
            isExtra: false,
            isOpenTitle: true,
          ),
          WatchOrderRow(malId: 2, name: 'Another title', isExtra: false),
        ]),
        page: DetailPageData(
          details: frierenDetails(
            videos: [
              TitleVideo(
                title: 'Trailer 1',
                url: Uri.parse('https://youtu.be/1'),
              ),
            ],
          ),
        ),
      );

      final shown = hidden ? findsNothing : findsOneWidget;
      expect(find.textContaining('Demon King'), shown);
      expect(find.textContaining('released on Blu-ray'), shown);
      expect(find.byType(TrailersPart), shown);
      expect(find.byType(PicturesPart), shown);
      // the name is over the page and in the jump bar
      expect(
        find.textContaining('Sousou no Frieren'),
        hidden ? findsNothing : findsWidgets,
      );
      expect(
        find.textContaining('Beyond Journey'),
        hidden ? findsNothing : findsWidgets,
      );
      expect(find.text(hiddenTitleName), hidden ? findsWidgets : findsNothing);
      expect(
        find.text('Synopsis hidden in Streamer mode'),
        hidden ? findsOneWidget : findsNothing,
      );
    });
  }

  testWidgets('a not-linked entry shows the page picker and its controls', (
    tester,
  ) async {
    await open(tester, path: buildEntryPath('n'));

    expect(find.text('Scott Pilgrim Takes Off'), findsOneWidget);
    expect(find.byType(PagePicker), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r' of \? episodes$')), findsOneWidget);
  });

  testWidgets('a not-linked entry has the note and the dates too', (
    tester,
  ) async {
    final actions = SheetActions();
    await open(tester, path: buildEntryPath('n'), actions: actions);
    await openSheet(tester);
    // there is no page to be the wrong one
    expect(find.text('Wrong title'), findsNothing);
    await typeNote(tester, 'On the old disc.');
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(actions.calls, ['notes n On the old disc.']);
  });

  testWidgets('the floating back button goes as the bar comes up under it', (
    tester,
  ) async {
    await openOnList(tester, size: const Size(1200, 600));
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
    final position = pageScroll(tester);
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
    await openOnList(
      tester,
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
    await openOnList(tester, size: const Size(1200, 600));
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

  testWidgets('on a phone width the top is centred under the picture', (
    tester,
  ) async {
    await openOnList(tester, size: const Size(390, 844));
    final page = tester.getRect(find.byType(DetailTop));
    final name = nameRect(tester);
    final status = tester.getRect(
      find.descendant(
        of: find.byType(DetailTop),
        matching: find.text('Watching'),
      ),
    );
    // under the cover, which hangs out of the picture's foot
    expect(name.top - page.top, greaterThan(page.width * 0.7));
    expect(name.center.dx, closeTo(page.center.dx, 1));
    // the keys centred, ⋯ in the bar at the top
    final keys = tester.getRect(
      find.descendant(
        of: find.byType(DetailTop),
        matching: find.byType(EntryControls),
      ),
    );
    expect(keys.center.dx, closeTo(page.center.dx, 1));
    final more = tester.getRect(find.bySemanticsLabel('More').first);
    expect(more.bottom, lessThan(name.top));
    expect(status.top, greaterThan(name.bottom));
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
    await openOnList(tester);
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

  testWidgets('the back buttons are flat, and the stuck bar has a small '
      'status key', (tester) async {
    await openOnList(tester, size: const Size(1200, 600));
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
    await open(tester, page: onList, size: const Size(1800, 900));
    final top = find.byType(DetailTop);
    Text text(Finder finder) =>
        tester.widget<Text>(find.descendant(of: top, matching: finder).first);

    final name = text(find.text('Sousou no Frieren'));
    expect(name.style?.fontSize, Tokens.text6);
    expect(name.style?.color, Tokens.ink);
    // the order down the top: names, what it is, its genres, the controls
    Rect at(Finder finder) =>
        tester.getRect(find.descendant(of: top, matching: finder).first);
    final down = [
      find.text('Sousou no Frieren'),
      find.textContaining("Frieren: Beyond Journey's End"),
      find.text('Fall 2023'),
      find.byType(Tag),
      find.byType(EntryControls),
    ].map(at).toList();
    for (var i = 1; i < down.length; i++) {
      expect(down[i].top, greaterThan(down[i - 1].bottom - 8), reason: '$i');
    }
    for (final said in ['9.30', '#1', 'TV', '28 episodes', 'Madhouse']) {
      expect(find.descendant(of: top, matching: find.text(said)), findsOne);
    }
  });

  testWidgets('the other names share one soft line', (tester) async {
    await open(tester, page: onList, size: const Size(1800, 900));
    final names = find.descendant(
      of: find.byType(DetailTop),
      matching: find.text("Frieren: Beyond Journey's End · 葬送のフリーレン"),
    );
    expect(names, findsOneWidget);
    expect(tester.widget<Text>(names).style?.color, Tokens.inkSoft);
  });

  testWidgets('a rank past the first thousand waits further down', (
    tester,
  ) async {
    Finder rank(String text) =>
        find.descendant(of: find.byType(DetailTop), matching: find.text(text));
    for (final (place, shown) in [(1000, true), (1001, false)]) {
      await open(
        tester,
        page: DetailPageData(
          details: TitleDetails(
            malId: frierenId,
            name: 'Mushi',
            isFull: true,
            fetchedAt: 0,
            rank: place,
          ),
        ),
      );
      expect(rank('#$place'), shown ? findsOneWidget : findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('pulled down past the top, the ground moves with the page and '
      'never changes size', (tester) async {
    await open(tester, page: onList, size: const Size(1800, 900));
    // open() stills animations; this test needs the bounce to move
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();
    final ground = find.byType(HeroGround);
    final name = find.byType(DetailHeader);
    final before = tester.getRect(ground);
    final nameBefore = tester.getTopLeft(name);
    final pull = await tester.startGesture(
      tester.getCenter(find.byType(DetailTop)),
    );
    await pull.moveBy(const Offset(0, 120));
    await tester.pump();
    final during = tester.getRect(ground);
    expect(during.size, before.size);
    // it drops with the page, as the name does, and is not held still
    expect(during.top, greaterThan(before.top));
    expect(
      during.top - before.top,
      closeTo(tester.getTopLeft(name).dy - nameBefore.dy, 0.5),
    );
    await pull.up();
    await tester.pumpAndSettle();
    expect(tester.getRect(ground), before);
  });

  testWidgets('a finished title has no airing tag', (tester) async {
    await open(tester, page: onList, size: const Size(1800, 900));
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

  testWidgets('on a phone width the other names are centred too', (
    tester,
  ) async {
    await open(tester, page: onList, size: const Size(390, 800));
    final page = tester.getRect(find.byType(DetailTop));
    final japanese = tester.getRect(
      find.descendant(
        of: find.byType(DetailTop),
        matching: find.textContaining('葬送のフリーレン'),
      ),
    );
    expect(japanese.center.dx, closeTo(page.center.dx, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the band is four numbers in a row', (tester) async {
    await open(tester, page: onList, size: const Size(1800, 900));
    final band = find.byType(DetailBand);
    Rect at(String text) => tester.getRect(
      find.descendant(of: band, matching: find.text(text)).first,
    );
    expect(at('Rank').top, closeTo(at('Popularity').top, 1));
    expect(at('Popularity').top, closeTo(at('Finish it').top, 1));
    expect(at('MAL score').top, closeTo(at('Rank').top, 1));
    expect(at('Rank').left, greaterThan(at('MAL score').right));
    expect(
      find.descendant(
        of: find.byType(DetailTop),
        matching: find.byType(DetailBand),
      ),
      findsNothing,
    );
    expect(
      find.descendant(of: find.byType(DetailFacts), matching: find.text('28')),
      findsOneWidget,
    );
    // each says what it counts
    expect(find.text('from 950,000 people'), findsOneWidget);
    expect(find.text('on 1,100,000 lists'), findsOneWidget);
  });

  group('the facts column', () {
    testWidgets('on a wide window it stands at the right of the parts', (
      tester,
    ) async {
      await openOnList(tester, size: const Size(1600, 900));
      final facts = tester.getRect(find.byType(DetailFacts));
      final overview = tester.getRect(find.byType(OverviewPart));
      expect(facts.width, Tokens.detailFactsWidth);
      expect(overview.right, lessThan(facts.left));
      expect(facts.top, closeTo(overview.top, 1));
      // the first group's name starts where the column does
      expect(
        tester
            .getRect(
              find.descendant(
                of: find.byType(DetailFacts),
                matching: find.text('Broadcast'),
              ),
            )
            .top,
        facts.top,
      );
      for (final said in ['Type', 'Episodes', 'Studio', 'Madhouse']) {
        expect(
          find.descendant(
            of: find.byType(DetailFacts),
            matching: find.text(said),
          ),
          findsOneWidget,
        );
      }
      // the genres are at the top
      expect(
        find.descendant(
          of: find.byType(DetailFacts),
          matching: find.text('Adventure'),
        ),
        findsNothing,
      );
    });

    testWidgets('it stays in view under the bar as the parts scroll by', (
      tester,
    ) async {
      await openOnList(tester, size: const Size(1600, 1200));
      final start = tester.getRect(find.byType(DetailFacts)).top;
      final position = pageScroll(tester);
      position.jumpTo(start + 300);
      await tester.pumpAndSettle();
      final bar = tester.getRect(find.byType(JumpBar));
      final held = tester.getRect(find.byType(DetailFacts));
      expect(held.top, closeTo(bar.bottom + Tokens.space5, 1));
      // never past the parts' foot
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      final foot = tester.getRect(find.text('Data from MyAnimeList'));
      expect(
        tester.getRect(find.byType(DetailFacts)).bottom,
        lessThanOrEqualTo(foot.bottom + 1),
      );
    });

    testWidgets('facts taller than the window are held by their foot', (
      tester,
    ) async {
      await openOnList(tester, size: const Size(1600, 420));
      final facts = find.byType(DetailFacts);
      final window = tester.getRect(find.byType(DetailFrame));
      final position = pageScroll(tester);
      // the body is built once it is near
      position.jumpTo(600);
      await tester.pumpAndSettle();
      final rect = tester.getRect(facts);
      expect(rect.height, greaterThan(window.height));
      position.jumpTo(position.pixels + rect.bottom);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(facts).bottom,
        closeTo(window.bottom - Tokens.space5, 1),
      );
    });

    testWidgets(
      'on a phone width it stands under the synopsis, over the rest',
      (tester) async {
        await openOnList(tester, size: const Size(420, 900));
        final position = pageScroll(tester);
        position.jumpTo(position.maxScrollExtent);
        await tester.pumpAndSettle();
        position.jumpTo(0);
        await tester.pumpAndSettle();
        final facts = find.byType(DetailFacts);
        await tester.scrollUntilVisible(
          facts,
          200,
          scrollable: find
              .descendant(
                of: find.byType(DetailFrame),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        final overview = tester.getRect(find.byType(OverviewPart));
        expect(tester.getRect(facts).top, greaterThan(overview.bottom - 1));
        expect(tester.getRect(facts).left, closeTo(overview.left, 1));
        expect(tester.takeException(), isNull);
      },
    );
  });

  Future<Rect> openWithCover(WidgetTester tester, double width) async {
    await open(
      tester,
      page: onList,
      size: Size(width, 900),
      cover: File('cover.webp'),
    );
    return tester.getRect(find.byType(DetailTop));
  }

  Rect coverRect(WidgetTester tester) => tester.getRect(
    find.descendant(
      of: find.byType(TitleCover),
      matching: find.byType(CoverImage),
    ),
  );

  testWidgets('the cover is at the foot of the left, the names beside it', (
    tester,
  ) async {
    for (final width in [1800.0, 960.0]) {
      final top = await openWithCover(tester, width);
      expect(tester.getRect(find.byType(HeroGround)), top);
      expect(top.height, Tokens.heroHeight);
      final cover = coverRect(tester);
      expect(
        cover.width,
        width == 1800 ? Tokens.titleCoverWidth : lessThan(180),
      );
      expect(cover.left, closeTo(top.left + 32, 1));
      final name = nameRect(tester);
      expect(name.left, closeTo(cover.right + Tokens.space5, 1));
      // over the picture only where it is faint
      final banner = HeroGround.bannerSizeFor(
        top.width,
        height: Tokens.heroHeight,
        phone: false,
      );
      expect(name.right, lessThan(top.right - banner.width * 0.4));
      final keys = tester.getRect(find.byType(EntryControls).first);
      expect(keys.bottom, closeTo(top.bottom - 32, 1));
      expect(cover.bottom, closeTo(keys.bottom, 1));
      expect(keys.left, closeTo(name.left, 1));
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('on a phone the cover stands between the picture and the names', (
    tester,
  ) async {
    for (final width in [360.0, 430.0]) {
      final top = await openWithCover(tester, width);
      final cover = coverRect(tester);
      expect(cover.center.dx, closeTo(top.center.dx, 1));
      expect(cover.size.aspectRatio, closeTo(425 / 600, 0.01));
      // under the Back key, and never on the name
      expect(cover.top, greaterThan(top.top + DetailTop.titleTop));
      expect(nameRect(tester).top, greaterThan(cover.bottom));
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('nothing at the top is said twice below', (tester) async {
    await openOnList(tester);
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
    await openOnList(tester, size: const Size(1800, 900));
    await tester.tap(
      find.descendant(
        of: find.byType(JumpBar),
        matching: find.text('What people think'),
      ),
    );
    await tester.pumpAndSettle();
    expect(bar(tester).active, bar(tester).labels.indexOf('What people think'));
  });

  testWidgets('the toast sits at the foot of the page', (tester) async {
    await open(tester);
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
    final opener = find.byWidgetPredicate(
      (w) => w is Pressable && w.label == 'Open the cover full size',
    );
    // nothing to open until there is a picture
    await open(tester, page: onList);
    expect(opener, findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());

    await open(tester, page: onList, cover: File('cover.webp'));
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
    await open(tester, page: onList);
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
    await open(tester, page: onList);
    expect(find.text('Openings'), findsOneWidget);
    expect(find.text('Endings'), findsOneWidget);
    expect(find.text('OP 2'), findsOneWidget);
    expect(find.text('ED 1'), findsOneWidget);
    expect(find.text('Paper Lanterns'), findsOneWidget);
    expect(find.text('3 songs'), findsOneWidget);
  });

  group('every window size', () {
    // the desktop title bar is not a phone's frame, which comes with the
    // Android work; only the page is held to the phone width
    void ignoreShellSpill() {
      final report = FlutterError.onError;
      FlutterError.onError = (details) {
        final shell = details.toString().contains('lib/shell/');
        if (!shell) report?.call(details);
      };
      addTearDown(() => FlutterError.onError = report);
    }

    // a phone, the smallest window Konsou allows and a 4K screen, with the
    // text at normal size, 150% and 200%; nothing may spill over
    for (final size in [
      // a 390 phone's page, beside the desktop rail the test shell keeps
      const Size(390 + Tokens.railWidth, 844),
      WindowConfig.minSize,
      const Size(960, 600),
      const Size(3840, 2160),
    ]) {
      for (final textScale in [1.0, 1.5, 2.0]) {
        testWidgets('${size.width.round()} wide, text at $textScale', (
          tester,
        ) async {
          if (size.width < Tokens.phoneWidth) ignoreShellSpill();
          await open(
            tester,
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

      testWidgets('${size.width.round()} wide, text at 1.5, not on the list', (
        tester,
      ) async {
        if (size.width < Tokens.phoneWidth) ignoreShellSpill();
        await open(tester, size: size, textScale: 1.5);
        expect(tester.takeException(), isNull);
        // the name and the key under it, one clear of the other
        final name = nameRect(tester);
        final add = tester.getRect(
          find.descendant(
            of: find.byType(DetailTop),
            matching: find.byType(EntryControls),
          ),
        );
        final top = tester.getRect(find.byType(DetailTop));
        expect(add.top, greaterThan(name.bottom));
        expect(add.left, greaterThanOrEqualTo(top.left + PageFrame.edge));
        expect(add.right, lessThanOrEqualTo(top.right - PageFrame.edge));
        expect(add.bottom, lessThanOrEqualTo(top.bottom));
        // and in the stuck bar, Add to list stays on the page
        pageScroll(tester).jumpTo(pageScroll(tester).maxScrollExtent);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (bar(tester).stuck) {
          final key = tester.getRect(
            find.descendant(
              of: find.byType(JumpBar),
              matching: find.text('Add to list'),
            ),
          );
          expect(key.right, lessThanOrEqualTo(top.right - PageFrame.edge));
        }
      });
    }
  });
}
