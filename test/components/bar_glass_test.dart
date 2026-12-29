import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/bar_glass.dart';
import 'package:konsou/components/flat_key.dart';
import 'package:konsou/components/icon_square_button.dart';
import 'package:konsou/components/touch_target.dart';
import 'package:konsou/icons/app_icons.dart';

import '../support/pump_widget.dart';

void main() {
  for (final touch in [false, true]) {
    testWidgets('the glass is as big as its key is drawn, '
        '${touch ? 'on a touch screen' : 'on the PC'}', (tester) async {
      TouchTarget.debugForce = touch;
      addTearDown(() => TouchTarget.debugForce = null);
      await pumpWidget(
        tester,
        Center(
          child: GlassKeyGround(
            child: IconSquareButton(
              icon: AppIcons.more,
              label: 'More',
              onPressed: () {},
            ),
          ),
        ),
      );
      expect(
        tester.getRect(find.byType(ClipRRect)),
        tester.getRect(find.byType(FlatKey)),
      );
    });
  }

  test('the glass comes in with its whole blur, never a growing one', () {
    String blurOf(ImageFilter filter) =>
        RegExp(r'blur\([^)]*\)').firstMatch('$filter')!.group(0)!;
    for (final share in [0.1, 0.5, 0.9]) {
      expect(blurOf(buildBarGlass(share)), blurOf(barGlassFilter));
    }
  });
}
