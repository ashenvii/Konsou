import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/detail_providers.dart';
import 'package:konsou/app/routes.dart';
import 'package:konsou/components/picture_crop.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/detail/watch_order.dart';
import 'package:konsou/gallery/detail_parts_section.dart';
import 'package:konsou/library/earlier_titles.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'support/detail_app.dart';
import 'support/render_png.dart';
import 'support/pump_widget.dart';

/// Renders the Detail page's parts to a PNG for looking at. Does nothing in
/// `check`. Set KONSOU_SHOTS to an output folder and run this file.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];

  testWidgets('render the detail widgets', (tester) async {
    await loadAppFonts();
    await renderPng(
      tester,
      size: const Size(1000, 4800),
      path: '$folder/detail_widgets.png',
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: DefaultTextStyle(
          style: const TextStyle(fontFamily: Tokens.sans),
          child: Overlay(
            initialEntries: [
              OverlayEntry(
                builder: (_) => ColoredBox(
                  color: Tokens.ground,
                  child: Padding(
                    padding: EdgeInsets.all(Tokens.space5),
                    child: DetailPartsSection(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }, skip: folder == null);

  testWidgets('render the detail page', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await loadAppFonts();
    mockWindowBounds(const Size(1280, 800));
    const size = Size(1280, 800);
    setWindow(tester, size);

    // KONSOU_COVER, a large cover file, lights the top as the app does
    final coverPath = Platform.environment['KONSOU_COVER'];
    final cover = coverPath == null ? null : File(coverPath);
    final coverLook = cover == null
        ? null
        : await tester.runAsync(() => PictureLook.read(cover));

    Future<void> shot(
      String name,
      String path, {
      DetailPageData? page,
      WatchOrder order = const WatchOrder([]),
      double scroll = 0,
      List<EarlierTitle> reminders = const [],
      Future<void> Function()? then,
    }) async {
      final key = GlobalKey();
      await pushInApp(
        tester,
        path,
        (router) => RepaintBoundary(
          key: key,
          child: detailApp(
            router,
            page: page,
            order: order,
            reminders: reminders,
            cover: cover,
            coverLook: coverLook,
          ),
        ),
      );
      // a loading skeleton sweeps for as long as it shows, so nothing settles
      await tester.pump(const Duration(seconds: 1));
      // the cover is read and decoded off the test clock, then fades in
      if (cover != null) {
        for (var i = 0; i < 20 && find.byType(Image).evaluate().isEmpty; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 250)),
          );
          await tester.pump(const Duration(milliseconds: 250));
        }
      }
      await tester.pump(const Duration(seconds: 1));
      if (scroll > 0) {
        await tester.drag(find.byType(Scrollable).first, Offset(0, -scroll));
        await tester.pump(const Duration(seconds: 1));
        // the page's bar follows the scroll a frame later, then slides in
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }
      if (then != null) await then();
      await capturePng(tester, key, '$folder/detail_$name.png');
      await tester.pumpWidget(const SizedBox.shrink());
    }

    final onList = DetailPageData(
      details: frierenDetails(),
      entry: frierenEntry,
    );
    final title = buildTitlePath(frierenId);
    await shot('on_list', title, page: onList, order: sampleWatchOrder);
    const reminders = [
      EarlierTitle(malId: 1, name: 'Bakemonogatari', isExtra: false),
      EarlierTitle(malId: 2, name: 'Nisemonogatari', isExtra: false),
      EarlierTitle(
        malId: 3,
        name:
            'Kizumonogatari I: Tekketsu-hen and a name that runs on for a '
            'good while past the end of the line it stands on',
        isExtra: true,
      ),
    ];
    await shot(
      'reminder',
      title,
      page: onList,
      order: sampleWatchOrder,
      reminders: reminders,
    );
    await shot(
      'reminder_open',
      title,
      page: onList,
      order: sampleWatchOrder,
      reminders: reminders,
      then: () async {
        await tester.tap(find.text('Review'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      },
    );
    await shot(
      'scrolled',
      title,
      page: onList,
      order: sampleWatchOrder,
      scroll: 600,
    );
    // the bar at the top, see-through over the parts scrolling under it
    await shot(
      'stuck',
      title,
      page: onList,
      order: sampleWatchOrder,
      scroll: 1100,
    );
    // the widest and the narrowest window, the facts pinned among the parts
    for (final (name, width) in [('wide', 1920.0), ('narrow', 960.0)]) {
      tester.view.physicalSize = Size(width, 900);
      await shot(
        name,
        title,
        page: onList,
        order: sampleWatchOrder,
        scroll: 700,
      );
    }
    tester.view.physicalSize = size;
    // a spring takes frames, not one long step
    Future<void> settle() async {
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    Future<void> editEntry() async {
      await tester.tap(find.bySemanticsLabel('More').hitTestable().first);
      await settle();
      await tester.tap(find.text('Edit entry'));
      await settle();
    }

    await shot('sheet', title, page: onList, then: editEntry);
    Future<void> discard() async {
      await editEntry();
      await tester.enterText(find.byType(EditableText).last, 'Sub this time.');
      await tester.tap(find.text('Cancel'));
      await settle();
    }

    await shot('sheet_discard', title, page: onList, then: discard);
    // a 390 phone's page, beside the desktop rail the test shell keeps
    tester.view.physicalSize = const Size(390 + Tokens.railWidth, 844);
    await shot(
      'phone',
      title,
      page: onList,
      order: sampleWatchOrder,
      reminders: reminders,
    );
    await shot(
      'phone_band',
      title,
      page: onList,
      order: sampleWatchOrder,
      scroll: 500,
    );
    await shot('sheet_phone', title, page: onList, then: editEntry);
    await shot(
      'stuck_phone',
      title,
      page: onList,
      order: sampleWatchOrder,
      scroll: 1500,
    );
    tester.view.physicalSize = size;
    await shot('not_on_list', title);
    await shot(
      'offline_nothing',
      title,
      page: const DetailPageData(fetch: DetailFetch.offline),
    );
    await shot('not_linked', buildEntryPath('n'));
  }, skip: folder == null);
}
