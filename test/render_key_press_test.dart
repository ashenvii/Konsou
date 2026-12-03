import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/app_button.dart';
import 'package:konsou/design/tokens.dart';

import 'support/render_png.dart';

/// Renders a press on the raised keys as numbered frames, 1 every 16 ms, for
/// looking at the motion. Does nothing in `check`. Set KONSOU_SHOTS to an
/// output folder and run this file.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];

  testWidgets('render a raised key press frame by frame', (tester) async {
    await loadAppFonts();
    tester.view
      ..physicalSize = const Size(900, 240)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    final press = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: DefaultTextStyle(
            style: const TextStyle(fontFamily: Tokens.sans),
            child: ColoredBox(
              color: Tokens.ground,
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppButton(key: press, label: 'Add', onPressed: () {}),
                    const SizedBox(width: Tokens.space5),
                    AppButton(
                      label: 'Secondary',
                      kind: ButtonKind.secondary,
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

    var frame = 0;
    Future<void> shoot() => capturePng(
      tester,
      key,
      '$folder/f${(frame++).toString().padLeft(3, '0')}.png',
    );

    // at rest, then press both keys, hold, let go
    for (var i = 0; i < 4; i++) {
      await shoot();
      await tester.pump(const Duration(milliseconds: 16));
    }
    final a = await tester.startGesture(tester.getCenter(find.byKey(press)));
    final b = await tester.startGesture(
      tester.getCenter(find.text('Secondary')),
      pointer: 2,
    );
    for (var i = 0; i < 18; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      await shoot();
    }
    await a.up();
    await b.up();
    for (var i = 0; i < 22; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      await shoot();
    }
  }, skip: folder == null);
}
