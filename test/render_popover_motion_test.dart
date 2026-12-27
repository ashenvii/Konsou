import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/app_button.dart';
import 'package:konsou/components/app_menu.dart';
import 'package:konsou/components/app_popover.dart';
import 'package:konsou/components/touch_target.dart';
import 'package:konsou/design/tokens.dart';

import 'support/render_png.dart';
import 'support/pump_widget.dart';

/// Renders a menu opening and closing as numbered frames, 1 every 16 ms, for
/// looking at the motion. Does nothing in `check`. Set KONSOU_SHOTS to an
/// output folder and run this file.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];

  for (final (name, touch) in [('mouse', false), ('finger', true)]) {
    testWidgets('render a popover opening under a $name frame by frame', (
      tester,
    ) async {
      TouchTarget.debugForce = touch;
      addTearDown(() => TouchTarget.debugForce = null);
      await loadAppFonts();
      setWindow(tester, const Size(320 * 3, 340 * 3), pixelRatio: 3);
      final key = GlobalKey();
      late PopoverHandle popover;
      await tester.pumpWidget(
        shotFrame(
          key,
          ColoredBox(
            color: Tokens.ground,
            child: overlayAtTopLeft(
              Padding(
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
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      final shoot = frameShooter(tester, key, '$folder/$name');

      await shoot();
      popover.open();
      await shootFrames(tester, shoot, 24);
      popover.close();
      await shootFrames(tester, shoot, 20);
    }, skip: folder == null);
  }
}
