import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/components/menu_chevron.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/screens/library/library_find.dart';

import 'support/render_png.dart';

/// Renders the Library's Find opening and shutting, and a chevron turning,
/// as numbered frames, 1 every 16 ms, for looking at the motion. Does nothing
/// in `check`. Set KONSOU_SHOTS to an output folder and run this file.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];

  testWidgets('render Find and a chevron frame by frame', (tester) async {
    await loadAppFonts();
    tester.view
      ..physicalSize = const Size(320, 120)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final key = GlobalKey();
    var open = false;
    late StateSetter setOpen;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(
          key: key,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: DefaultTextStyle(
              style: const TextStyle(fontFamily: Tokens.sans),
              child: ColoredBox(
                color: Tokens.chassisTop,
                child: Padding(
                  padding: const EdgeInsets.all(Tokens.space4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const LibraryFind(),
                      const SizedBox(height: Tokens.space4),
                      StatefulBuilder(
                        builder: (context, setState) {
                          setOpen = setState;
                          return Transform.scale(
                            scale: 2,
                            child: MenuChevron(color: Tokens.ink, open: open),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    var frame = 0;
    Future<void> shoot() => capturePng(
      tester,
      key,
      '$folder/f${(frame++).toString().padLeft(3, '0')}.png',
    );

    final find = container.read(libraryFindChoiceProvider.notifier);
    await shoot();
    find.open();
    setOpen(() => open = true);
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      await shoot();
    }
    find.close();
    setOpen(() => open = false);
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      await shoot();
    }
  }, skip: folder == null);
}
