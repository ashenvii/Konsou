import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/providers.dart';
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
