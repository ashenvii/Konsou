import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/discover_providers.dart';
import 'package:konsou/app/discover_tab.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/covers/cover_size.dart';
import 'package:konsou/shell/app_rail.dart';

import 'support/discover_rows.dart';
import 'support/phone_app.dart';
import 'support/render_png.dart';

/// Renders Discover's tabs on a phone and in windows from small to large: with
/// titles, on an empty list, with MAL out of reach and while it asks. Does
/// nothing in `check`. Set KONSOU_SHOTS to an output folder and run this file.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];
  final covers = <File>[];

  // plain pictures in cover shape, bright and dark
  Future<void> paintCovers(Directory into) async {
    const colours = [
      [Color(0xFFE9E4D8), Color(0xFF7FA38C)],
      [Color(0xFF1D2A44), Color(0xFFB5637A)],
      [Color(0xFFF4C95D), Color(0xFFDD6E42)],
      [Color(0xFFFFFFFF), Color(0xFFD7DCE2)],
      [Color(0xFF3B3355), Color(0xFF5D5D81)],
    ];
    for (final (i, pair) in colours.indexed) {
      final recorder = ui.PictureRecorder();
      const box = Rect.fromLTWH(0, 0, 225, 318);
      Canvas(recorder)
        ..drawRect(
          box,
          Paint()
            ..shader = ui.Gradient.linear(box.topLeft, box.bottomRight, pair),
        )
        ..drawCircle(box.center, 60, Paint()..color = pair.last);
      final image = await recorder.endRecording().toImage(225, 318);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      covers.add(
        File('${into.path}/$i.png')
          ..writeAsBytesSync(bytes!.buffer.asUint8List()),
      );
    }
  }

  const sizes = {
    'up': (Size(360, 805), EdgeInsets.only(top: 28, bottom: 16), true),
    'side': (
      Size(805, 360),
      EdgeInsets.only(left: 28, top: 24, bottom: 16),
      true,
    ),
    'pc': (Size(1280, 800), EdgeInsets.zero, false),
    'narrow': (Size(500, 700), EdgeInsets.zero, false),
    'wide': (Size(1920, 1080), EdgeInsets.zero, false),
  };

  final states = {
    'full': (forYou: buildForYou(), lists: buildDiscoverLists(), scale: 1.0),
    'large': (forYou: buildForYou(), lists: buildDiscoverLists(), scale: 2.0),
    'failed': (
      forYou: buildForYou(failed: true),
      lists: buildDiscoverLists(failed: true),
      scale: 1.0,
    ),
    'nothing': (
      forYou: ForYouState(asking: false, shelves: [buildForYou().shelves.last]),
      lists: {
        for (final source in buildDiscoverLists().keys)
          source: const MalListState(asking: false, failed: true),
      },
      scale: 1.0,
    ),
    'asking': (
      forYou: const ForYouState(),
      lists: {
        for (final source in buildDiscoverLists().keys)
          source: const MalListState(),
      },
      scale: 1.0,
    ),
  };

  for (final MapEntry(key: way, value: (size, bars, touch)) in sizes.entries) {
    for (final MapEntry(key: name, value: state) in states.entries) {
      if (name != 'full' && (way == 'wide' || way == 'side')) continue;
      testWidgets('render $name $way', (tester) async {
        final into = Directory.systemTemp.createTempSync('konsou_covers');
        addTearDown(() => into.deleteSync(recursive: true));
        covers.clear();
        await tester.runAsync(() => paintCovers(into));
        final app = await pumpPhoneApp(
          tester,
          size: size,
          bars: bars,
          touch: touch,
          textScale: state.scale,
          forYou: state.forYou,
          lists: state.lists,
          more: [
            keptCoversProvider.overrideWithBuild(
              (ref, notifier) async => {
                for (var i = 0; i < 120; i++)
                  for (final size in CoverSize.values)
                    (firstDiscoverId + i, size): covers[i % covers.length],
              },
            ),
            for (final row in [
              for (final shelf in state.forYou.shelves) shelf.rows.first,
            ])
              coverFileProvider(
                row.malId!,
                CoverSize.medium,
                lane: Lane.page,
              ).overrideWith((ref) async => covers.first),
          ],
        );
        app.router.go(discoverPath);
        Future<void> settle() async {
          for (var i = 0; i < 8; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 60)),
            );
            await tester.pump(const Duration(milliseconds: 300));
          }
        }

        for (final tab in DiscoverTab.shown) {
          if (tab == DiscoverTab.search && name != 'full') continue;
          app.container.read(discoverTabChoiceProvider.notifier).pick(tab);
          await settle();
          final path = '$folder/discover_${tab.name}_${name}_$way';
          await capturePng(tester, app.shot, '$path.png');
          if (name == 'full' && tab != DiscoverTab.search) {
            await tester.dragFrom(
              size.center(Offset.zero),
              Offset(0, -size.height * 0.7),
            );
            await settle();
            await capturePng(tester, app.shot, '${path}_down.png');
          }
        }
        await tester.pumpWidget(const SizedBox.shrink());
      }, skip: folder == null);
    }
  }
}
