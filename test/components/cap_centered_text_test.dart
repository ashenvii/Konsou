import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/cap_centered_text.dart';
import 'package:konsou/design/text_styles.dart';
import 'package:konsou/design/tokens.dart';

import '../support/pump_widget.dart';
import '../support/render_png.dart';

void main() {
  const ink = Color(0xFFFFFFFF);
  const tall = 100;

  // how far the capitals are drawn under the middle of a box, in pixels
  Future<double> measureDrop(
    WidgetTester tester,
    TextStyle style,
    double scale,
  ) async {
    final shot = GlobalKey();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: Center(
            child: RepaintBoundary(
              key: shot,
              child: SizedBox(
                width: 300,
                height: tall.toDouble(),
                child: Center(child: CapCenteredText('HEZ', style: style)),
              ),
            ),
          ),
        ),
      ),
    );
    final bytes = (await tester.runAsync(() async {
      final boundary =
          shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      return image.toByteData(format: ui.ImageByteFormat.rawRgba);
    }))!;
    bool isInked(int y) =>
        [for (var x = 0; x < 300; x++) bytes.getUint8((y * 300 + x) * 4 + 3)]
            .any((alpha) => alpha > 127);
    final rows = [
      for (var y = 0; y < tall; y++)
        if (isInked(y)) y,
    ];
    return (rows.first + rows.last + 1 - tall) / 2;
  }

  testWidgets('capitals are drawn in the middle of their box at any size', (
    tester,
  ) async {
    await loadAppFonts();
    setWindow(tester, const Size(400, 200));
    for (final size in const [
      Tokens.text1,
      Tokens.touchChipText,
      Tokens.text2,
      Tokens.text3,
      Tokens.text4,
      Tokens.text5,
    ]) {
      for (final (name, style) in [
        ('plain', AppText.label(ink, size: size)),
        ('bold', AppText.label(ink, bold: true, size: size)),
        ('digits', AppText.tally(ink, size: size)),
      ]) {
        for (final scale in [1.0, 1.3, 2.0]) {
          expect(
            (await measureDrop(tester, style, scale)).abs(),
            lessThanOrEqualTo(1),
            reason: '$name $size at $scale',
          );
        }
      }
    }
  });
}
