import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/app_button.dart';
import 'package:konsou/components/app_menu.dart';
import 'package:konsou/components/app_popover.dart';
import 'package:konsou/design/tokens.dart';

import 'support/render_png.dart';

/// Renders a menu opening and closing as numbered frames, 1 every 16 ms, for
/// looking at the motion. Does nothing in `check`. Set KONSOU_SHOTS to an
/// output folder and run this file.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];

  testWidgets('render a popover opening frame by frame', (tester) async {
    await loadAppFonts();
    tester.view
      ..physicalSize = const Size(320 * 3, 300 * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    late PopoverHandle popover;
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: DefaultTextStyle(
            style: const TextStyle(fontFamily: Tokens.sans),
            child: ColoredBox(
              color: Tokens.chassisTop,
              child: Overlay(
                initialEntries: [
                  OverlayEntry(
                    builder: (context) => Align(
                      alignment: Alignment.topLeft,
                      child: Padding(
                        padding: const EdgeInsets.all(Tokens.space5),
                        child: AppPopover(
                          builder: (context, handle) {
                            popover = handle;
                            return AppButton(
                              label: 'Sort',
                              kind: ButtonKind.secondary,
                              onPressed: handle.open,
                            );
                          },
                          popoverBuilder: (context, handle) => AppMenu(
                            marks: true,
                            entries: [
                              for (final (i, name) in const [
                                'Recent',
                                'Name',
                                'Episodes',
                                'MAL score',
                                'Your score',
                              ].indexed)
                                MenuEntry(
                                  label: name,
                                  selected: i == 0,
                                  onPressed: () {},
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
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

    await shoot();
    popover.open();
    for (var i = 0; i < 24; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      await shoot();
    }
    popover.close();
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      await shoot();
    }
  }, skip: folder == null);
}
