import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/detail_providers.dart';
import 'package:konsou/app/routes.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/components/picture_crop.dart';
import 'package:konsou/gallery/detail_parts_section.dart';
import 'package:konsou/library/earlier_titles.dart';
import 'package:konsou/screens/detail/entry_more_key.dart';

import 'support/detail_app.dart';
import 'support/phone_app.dart';
import 'support/render_png.dart';

/// Renders the title page as a phone shows it, upright and on its side. Does
/// nothing in `check`. Set KONSOU_SHOTS to an output folder, KONSOU_COVER to a
/// large cover, and run this file.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];
  final coverPath = Platform.environment['KONSOU_COVER'];

  const sizes = {
    'up': (Size(360, 780), EdgeInsets.only(top: 24, bottom: 16)),
    'up412': (Size(412, 915), EdgeInsets.only(top: 40, bottom: 24)),
    'side': (Size(780, 360), EdgeInsets.only(left: 24, top: 24, bottom: 16)),
    'side915': (Size(915, 412), EdgeInsets.only(left: 40, top: 24, bottom: 24)),
    'side568': (Size(568, 320), EdgeInsets.only(top: 24)),
  };

  final listed = DetailPageData(details: frierenDetails(), entry: frierenEntry);
  final long = DetailPageData(
    details: frierenDetails(
      name:
          'Kizumonogatari I: Tekketsu-hen and a name that runs on for a good '
          'while past the end of the line it stands on',
      airingStatus: 'currently_airing',
      startDate: '2026-10-02',
    ),
    entry: frierenEntry,
  );

  for (final MapEntry(key: way, value: (size, bars)) in sizes.entries) {
    void shot(
      String name, {
      DetailPageData? page,
      String? path,
      double scroll = 0,
      double textScale = 1,
      String side = 'right',
      List<EarlierTitle> reminders = const [],
      List<Finder> taps = const [],
      bool toast = false,
    }) => testWidgets('render the title page $name $way', (tester) async {
      final cover = coverPath == null ? null : File(coverPath);
      final look = cover == null
          ? null
          : await tester.runAsync(() => PictureLook.read(cover));
      final app = await pumpPhoneApp(
        tester,
        size: size,
        bars: bars,
        textScale: textScale,
        saved: {'phone.searchSide': side},
        titlePages: buildDetailOverrides(
          page: page,
          order: sampleWatchOrder,
          reminders: reminders,
          cover: cover,
          coverLook: look,
        ),
      );
      unawaited(app.router.push(path ?? buildTitlePath(frierenId)));
      await tester.pump(const Duration(seconds: 1));
      for (
        var i = 0;
        cover != null && i < 10 && find.byType(Image).evaluate().isEmpty;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump(const Duration(milliseconds: 250));
      }
      Future<void> settle() async {
        for (var i = 0; i < 60; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
      }

      await settle();
      if (scroll > 0) {
        final view = find.descendant(
          of: find.byType(CustomScrollView).last,
          matching: find.byType(Scrollable),
        );
        final position = tester.state<ScrollableState>(view.first).position;
        position.jumpTo(scroll.clamp(0, position.maxScrollExtent));
        await settle();
      }
      if (toast) {
        app.container
            .read(toastHostProvider.notifier)
            .show(ToastMessage('Frieren completed', rateEntryId: 'a'));
        await settle();
      }
      for (final tap in taps) {
        if (tap.hitTestable().evaluate().isEmpty) return;
        await tester.tap(tap.hitTestable().last);
        await settle();
      }
      await capturePng(tester, app.shot, '$folder/ptitle_${name}_$way.png');
      await tester.pumpWidget(const SizedBox.shrink());
    }, skip: folder == null);

    shot('top', page: listed);
    shot('left', page: listed, side: 'left');
    shot(
      'long',
      page: long,
      reminders: const [
        EarlierTitle(malId: 1, name: 'Bakemonogatari', isExtra: false),
      ],
    );
    shot('add');
    for (final (i, scroll) in const [500.0, 1000.0, 1600.0, 9999.0].indexed) {
      shot('part${i + 1}', page: listed, scroll: scroll);
    }
    shot('large', page: listed, textScale: 2);
    shot('nothing', page: const DetailPageData(fetch: DetailFetch.offline));
    shot('not_linked', path: buildEntryPath('n'));
    shot('status', page: listed, taps: [find.text('Watching')]);
    shot('stars', page: listed, taps: [find.text('8')]);
    shot(
      'sheet',
      page: listed,
      taps: [find.byType(EntryMoreKey), find.text('Edit entry')],
    );
    shot('toast', page: listed, toast: true);
    shot('names', page: listed, scroll: 1000, taps: [find.text('Watch order')]);
    shot('names_large', page: listed, scroll: 1600, textScale: 2);
  }
}
