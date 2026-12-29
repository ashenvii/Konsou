import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/detail_providers.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/routes.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/components/date_field.dart';
import 'package:konsou/components/peek_row.dart';
import 'package:konsou/components/picture_crop.dart';
import 'package:konsou/components/pressable.dart';
import 'package:konsou/detail/title_details.dart';
import 'package:konsou/detail/title_entry.dart';
import 'package:konsou/gallery/detail_parts_section.dart';
import 'package:konsou/library/earlier_titles.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/screens/detail/entry_more_key.dart';
import 'package:konsou/screens/detail/picture_viewer.dart';
import 'package:konsou/screens/detail/pictures_part.dart';
import 'package:konsou/screens/detail/recommendations_part.dart';
import 'package:konsou/screens/detail/trailers_part.dart';

import 'support/detail_app.dart';
import 'support/phone_app.dart';
import 'support/render_png.dart';

/// Renders the title page as a phone shows it, upright and on its side. Does
/// nothing in `check`. Set KONSOU_SHOTS to an output folder, KONSOU_COVER to a
/// large cover and KONSOU_BANNER to a trailer's picture, and run this file.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];
  final coverPath = Platform.environment['KONSOU_COVER'];
  final bannerPath = Platform.environment['KONSOU_BANNER'];
  final banner = bannerPath == null ? null : File(bannerPath);
  final trailer = TitleVideo(
    title: 'Main trailer',
    url: Uri.parse('https://youtu.be/x'),
    pictureUrl: 'https://i.ytimg.com/vi/x/mqdefault.jpg',
  );

  const sizes = {
    'up': (Size(360, 780), EdgeInsets.only(top: 24, bottom: 16)),
    'up412': (Size(412, 915), EdgeInsets.only(top: 40, bottom: 24)),
    'side': (Size(780, 360), EdgeInsets.only(left: 24, top: 24, bottom: 16)),
    'side915': (Size(915, 412), EdgeInsets.only(left: 40, top: 24, bottom: 24)),
    'side568': (Size(568, 320), EdgeInsets.only(top: 24)),
    'side640': (Size(640, 320), EdgeInsets.only(left: 24, top: 24)),
    'up320': (Size(320, 568), EdgeInsets.only(top: 24)),
  };

  final listed = DetailPageData(
    details: frierenDetails(videos: [if (banner != null) trailer]),
    entry: frierenEntry,
  );
  // every part there is, with a day in the last week of its month
  final full = DetailPageData(
    details: frierenDetails(
      videos: [
        for (final name in const [
          'Main trailer',
          'Second trailer with a name that runs on past its picture',
          'Opening',
        ])
          TitleVideo(title: name, url: Uri.parse('https://youtu.be/x')),
      ],
      recommendations: [
        for (final sample in sampleRecommended)
          LinkedTitle(malId: sample.title.malId, name: sample.title.name),
      ],
    ),
    entry: TitleEntry(
      entryId: 'a',
      status: EntryStatus.completed,
      episodesWatched: 28,
      malId: frierenId,
      score: 8,
      notes: frierenEntry.notes,
      startedAt: DateTime(2023, 10, 31).millisecondsSinceEpoch,
      finishedWatches: [
        FinishedWatch(
          watchNumber: 0,
          completedAt: DateTime(2024, 3, 22).millisecondsSinceEpoch,
          isEstimated: true,
        ),
      ],
    ),
  );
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
      Type? swiped,
      Finder? held,
    }) => testWidgets('render the title page $name $way', (tester) async {
      final cover = coverPath == null ? null : File(coverPath);
      final look = cover == null
          ? null
          : await tester.runAsync(() => PictureLook.read(cover));
      final bannerLook = banner == null
          ? null
          : await tester.runAsync(() => PictureLook.read(banner));
      final app = await pumpPhoneApp(
        tester,
        size: size,
        bars: bars,
        textScale: textScale,
        saved: {'phone.searchSide': side},
        titlePages: [
          if (banner != null) ...[
            titlePictureProvider(
              frierenId,
              trailer.largePictureUrl!,
            ).overrideWith((ref) async => banner),
            pictureLookProvider(banner.path)
                .overrideWith((ref) async => bannerLook),
          ],
          ...buildDetailOverrides(
            page: page,
            order: sampleWatchOrder,
            recommended: sampleRecommended,
            reminders: reminders,
            cover: cover,
            coverLook: look,
          ),
        ],
      );
      unawaited(app.router.push(path ?? buildTitlePath(frierenId)));
      await tester.pump(const Duration(seconds: 1));
      // pictures decode off the test's clock
      for (var i = 0; cover != null && i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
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
      if (swiped != null) {
        final strip = find.descendant(
          of: find.byType(swiped, skipOffstage: false),
          matching: find.byType(PeekRow, skipOffstage: false),
          skipOffstage: false,
        );
        await Scrollable.ensureVisible(tester.element(strip), alignment: 0.5);
        await settle();
        await tester.drag(strip, Offset(-tester.getSize(strip).width / 2, 0));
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
      // a finger part of the way through a swipe, still down
      if (held != null) {
        final finger = await tester.startGesture(tester.getCenter(held));
        await finger.moveBy(const Offset(-30, 0));
        await finger.moveBy(Offset(-size.width * 0.4, 0));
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
    // the names on their way up to the bar
    for (final scroll in const [80.0, 160.0, 430.0, 480.0]) {
      shot('rise${scroll.round()}', page: listed, scroll: scroll);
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
    for (final (name, scale) in const [('', 1.0), ('_large', 2.0)]) {
      for (final (i, scroll) in const [0.0, 700.0, 1400.0, 9999.0].indexed) {
        shot('full$i$name', page: full, scroll: scroll, textScale: scale);
      }
      shot(
        'sheet_full$name',
        page: full,
        textScale: scale,
        taps: [find.byType(EntryMoreKey), find.text('Edit entry')],
      );
      shot(
        'calendar$name',
        page: full,
        textScale: scale,
        taps: [
          find.byType(EntryMoreKey),
          find.text('Edit entry'),
          find.byType(DateField),
        ],
      );
      for (final part in const [
        TrailersPart,
        PicturesPart,
        RecommendationsPart,
      ]) {
        shot('swiped_$part$name', page: full, textScale: scale, swiped: part);
      }
    }
    final picture = find.byWidgetPredicate(
      (w) => w is Pressable && w.label == 'Open picture 2 full size',
    );
    shot('viewer', page: full, swiped: PicturesPart, taps: [picture]);
    shot(
      'viewer_held',
      page: full,
      swiped: PicturesPart,
      taps: [picture],
      held: find.byType(PictureViewer),
    );
    shot('toast', page: listed, toast: true);
    shot('names', page: listed, scroll: 1000, taps: [find.text('Watch order')]);
    shot('names_large', page: listed, scroll: 1600, textScale: 2);
  }
}
