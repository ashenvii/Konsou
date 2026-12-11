import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/detail_providers.dart';
import 'package:konsou/app/routes.dart';
import 'package:konsou/components/picture_crop.dart';
import 'package:konsou/covers/cover_tone.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/detail/watch_order.dart';
import 'package:konsou/gallery/detail_parts_section.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:konsou/design/timings.dart';

import 'support/detail_app.dart';
import 'support/render_png.dart';

/// Renders the Detail page's parts to a PNG for looking at. Does nothing in
/// `check`. Set KONSOU_SHOTS to an output folder and run this file.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];

  testWidgets('render the detail widgets', (tester) async {
    await loadAppFonts();
    await renderPng(
      tester,
      size: const Size(1000, 3700),
      path: '$folder/detail_widgets.png',
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: DefaultTextStyle(
          style: const TextStyle(fontFamily: Tokens.sans),
          child: Overlay(
            initialEntries: [
              OverlayEntry(
                builder: (_) => const ColoredBox(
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
    // the shell saves the window size on first run; there is no window here
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('window_manager'),
          (call) async => switch (call.method) {
            'getBounds' => {
              'x': 0.0,
              'y': 0.0,
              'width': 1280.0,
              'height': 800.0,
            },
            _ => null,
          },
        );
    const size = Size(1280, 800);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // KONSOU_COVER, a large cover file, lights the top as the app does
    final coverPath = Platform.environment['KONSOU_COVER'];
    final cover = coverPath == null ? null : File(coverPath);
    final coverLook = cover == null
        ? null
        : await tester.runAsync(() => PictureLook.read(cover));
    // and its tone, saved, as a title opened before
    final raw = cover == null
        ? null
        : await tester.runAsync(() => CoverTone.read(cover));
    final page = raw == null ? null : CoverTone.forPage(raw);
    final tone = page == null
        ? null
        : Future<PageTone?>.value((
            color: page.color,
            nearPop: page.nearPop,
            fresh: false,
          ));

    Future<void> shot(
      String name,
      String path, {
      DetailPageData? page,
      WatchOrder order = const WatchOrder([]),
      double scroll = 0,
      Future<void> Function()? then,
    }) async {
      final router = buildRouter();
      addTearDown(router.dispose);
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: detailApp(
            router,
            page: page,
            order: order,
            cover: cover,
            coverLook: coverLook,
            tone: tone,
          ),
        ),
      );
      await tester.pump(Timings.windowRestoreSettle);
      router.push(path);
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
    final title = titlePath(frierenId);
    await shot('on_list', title, page: onList, order: sampleWatchOrder);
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
      await tester.tap(find.bySemanticsLabel('More'));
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
    await shot('phone', title, page: onList, order: sampleWatchOrder);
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
    await shot('not_linked', entryPath('n'));
  }, skip: folder == null);
}
