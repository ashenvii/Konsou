import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/rate_toggle.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/covers/cover_size.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/shell/app_rail.dart';

import 'support/library_rows.dart';
import 'support/phone_app.dart';
import 'support/render_png.dart';
import 'support/render_sizes.dart';
import 'support/watching_rows.dart';

/// Renders Watching on a phone and in windows from small to large: with every
/// kind of title, with nothing ready and with nothing on the list. Does nothing
/// in `check`. Set KONSOU_SHOTS to an output folder and run this file, with
/// KONSOU_ART for real covers.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];
  final art = Platform.environment['KONSOU_ART'];
  final covers = art == null
      ? const <File>[]
      : Directory(art).listSync().whereType<File>().toList();

  const sizes = {
    ...renderSizes,
    'small': (Size(320, 568), EdgeInsets.only(top: 24), true),
  };

  final full = buildWatchingRows();
  final states = <String, (List<LibraryRow>, double)>{
    'full': (full, 1),
    'large': (full, 2),
    'uptodate': (full.sublist(6, 10), 1),
    'nothing': ([buildRow('planned', status: EntryStatus.planned)], 1),
  };

  Future<PhoneApp> open(
    WidgetTester tester,
    String way,
    List<LibraryRow> rows, {
    double textScale = 1,
    Stream<Set<String>> news = const Stream.empty(),
  }) {
    final (size, bars, touch) = sizes[way]!;
    return pumpPhoneApp(
      tester,
      size: size,
      bars: bars,
      touch: touch,
      textScale: textScale,
      rows: rows,
      news: news,
    );
  }

  // titles another device changed, on the page as the news comes in
  for (final path in [watchingPath, libraryPath]) {
    for (final way in ['up', 'pc']) {
      testWidgets('render news $path $way', (tester) async {
        final news = StreamController<Set<String>>.broadcast();
        addTearDown(news.close);
        final app = await open(tester, way, full, news: news.stream);
        app.router.go(path);
        await tester.pumpAndSettle();
        news.add({'The Apothecary Diaries', 'Vinland Saga'});
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await capturePng(
          tester,
          app.shot,
          '$folder/watching_news${path.replaceAll('/', '_')}_$way.png',
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 500));
      }, skip: folder == null);
    }
  }

  // a finish on a page that does not say it itself
  for (final way in ['up', 'side', 'small']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('render short message $way $scale', (tester) async {
        final app = await open(tester, way, full, textScale: scale);
        app.container
            .read(toastHostProvider.notifier)
            .show(
              ToastMessage(
                'Completed',
                finishes: 'done',
                rateEntryId: 'done',
                subject: (
                  name: 'Monogatari Series: Off & Monster Season',
                  malId: null,
                ),
                undo: () async {},
                review: const ReviewOffer(entryId: 'done', titles: []),
              ),
            );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        final path = '$folder/watching_short_${way}_${scale.round()}';
        await capturePng(tester, app.shot, '$path.png');
        await tester.tap(find.byType(RateToggle));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await capturePng(tester, app.shot, '${path}_stars.png');
        app.container.read(toastHostProvider.notifier).dismiss();
        await tester.pumpAndSettle();
      }, skip: folder == null);
    }
  }

  // what is completed while the page is open: the one that leads and the one
  // with every episode watched, the first with its stars out
  for (final MapEntry(key: way, value: (size, _, touch)) in sizes.entries) {
    for (final (name, scale) in const [
      ('finished', 1.0),
      ('finished_large', 2.0),
    ]) {
      testWidgets('render $name $way', (tester) async {
        final rows = [...full];
        final app = await open(tester, way, rows, textScale: scale);
        app.router.go(watchingPath);
        await tester.pumpAndSettle();
        for (final (index, row) in full.indexed) {
          if (index == 0 || row.name == 'Odd Taxi') {
            rows[index] = row.withProgress(
              EntryStatus.completed,
              row.episodes ?? 12,
              index == 0 ? null : 8,
            );
          }
        }
        app.container.invalidate(libraryRowsProvider);
        await tester.pumpAndSettle();
        final path = '$folder/watching_${name}_$way';
        await capturePng(tester, app.shot, '$path.png');
        if (touch) {
          await tester.tap(find.text('Rate').first);
          await tester.pumpAndSettle();
          await capturePng(tester, app.shot, '${path}_stars.png');
        }
        await tester.dragFrom(
          size.center(const Offset(0, 40)),
          Offset(0, -size.height * 2),
        );
        await tester.pumpAndSettle();
        if (touch && find.text('Change').evaluate().isNotEmpty) {
          await tester.tap(find.text('Change').last);
          await tester.pumpAndSettle();
        }
        await capturePng(tester, app.shot, '${path}_down.png');
      }, skip: folder == null);
    }
  }

  for (final MapEntry(key: way, value: (size, bars, touch)) in sizes.entries) {
    for (final MapEntry(key: name, value: (rows, scale)) in states.entries) {
      testWidgets('render $name $way', (tester) async {
        final app = await pumpPhoneApp(
          tester,
          size: size,
          bars: bars,
          touch: touch,
          textScale: scale,
          rows: rows,
          more: [
            if (covers.isNotEmpty) ...[
              keptCoversProvider.overrideWithBuild(
                (ref, notifier) async => {
                  for (var i = 0; i < 20; i++)
                    for (final size in CoverSize.values)
                      (firstWatchingId + i, size): covers[i % covers.length],
                },
              ),
              coverFileProvider(
                firstWatchingId,
                CoverSize.medium,
                lane: Lane.page,
              ).overrideWith((ref) async => covers.first),
            ],
          ],
        );
        app.router.go(watchingPath);
        Future<void> settle() async {
          for (var i = 0; i < 6; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 50)),
            );
            await tester.pump(const Duration(milliseconds: 300));
          }
        }

        await settle();
        final path = '$folder/watching_${name}_$way';
        await capturePng(tester, app.shot, '$path.png');
        if (name == 'full' || name == 'large') {
          await tester.dragFrom(
            size.center(const Offset(0, 40)),
            Offset(0, -size.height),
          );
          await settle();
          await capturePng(tester, app.shot, '${path}_down.png');
        }
      }, skip: folder == null);
    }
  }
}
