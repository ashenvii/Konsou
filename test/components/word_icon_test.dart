import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/app_button.dart';
import 'package:konsou/components/flat_key.dart';
import 'package:konsou/components/labelled_key.dart';
import 'package:konsou/components/mal_score_line.dart';
import 'package:konsou/components/tab_key.dart';
import 'package:konsou/components/touch_target.dart';
import 'package:konsou/design/text_styles.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/icons/app_icon.dart';
import 'package:konsou/icons/app_icons.dart';
import 'package:konsou/icons/score_star.dart';

import '../support/pump_widget.dart';
import '../support/render_png.dart';

void main() {
  tearDown(() => TouchTarget.debugForce = null);

  Future<void> pumpAt(WidgetTester tester, double scale, Widget child) =>
      pumpWidget(
        tester,
        MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: child,
        ),
      );

  final keys = <String, Widget>{
    'a button': AppButton(
      icon: AppIcons.funnel,
      label: 'Filter',
      onPressed: () {},
    ),
    'a tab': TabKey(
      icon: AppIcons.library,
      label: 'Library',
      selected: false,
      onPressed: () {},
    ),
    'a key with a name': const LabelledKey(
      icon: AppIcons.funnel,
      label: 'Filter',
      lit: false,
      sunk: false,
    ),
  };

  for (final MapEntry(key: name, value: key) in keys.entries) {
    testWidgets('the icon in $name grows with the words and stays inside', (
      tester,
    ) async {
      for (final touch in [false, true]) {
        TouchTarget.debugForce = touch;
        final sizes = <double>[];
        for (final scale in [1.0, 1.3, 2.0, 3.0]) {
          await pumpAt(
            tester,
            scale,
            KeyedSubtree(key: UniqueKey(), child: key),
          );
          final icon = tester.getRect(find.byType(AppIcon));
          final face = tester.getRect(find.byType(FlatKey).first);
          expect(icon.center.dy, closeTo(face.center.dy, 1));
          expect(icon.height, lessThan(TouchTarget.keyHeight));
          sizes.add(icon.height);
        }
        expect(sizes.first, Tokens.iconSize);
        expect(sizes[1], Tokens.iconSize * 1.3);
        expect(sizes[3], sizes[2]);
      }
    });
  }

  testWidgets('the star is level with its digits and as large', (tester) async {
    await loadAppFonts();
    for (final size in [Tokens.text1, Tokens.text2]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        await pumpAt(tester, scale, MalScoreLine(score: 8.7, size: size));
        final digits = TextPainter(
          text: TextSpan(
            text: '8.70',
            style: AppText.tally(Tokens.ink, size: size),
          ),
          textDirection: TextDirection.ltr,
          textScaler: TextScaler.linear(scale),
        )..layout();
        addTearDown(digits.dispose);
        final middle =
            tester.getRect(lineOf(find.byType(Text))).center.dy -
            digits.height / 2 +
            digits.computeDistanceToActualBaseline(TextBaseline.alphabetic) -
            // Share Tech Mono's digits are 0.7 of its size
            0.7 * size * scale / 2;
        final star = tester.getRect(find.byType(ScoreStar));
        expect(star.center.dy, closeTo(middle, 1), reason: '$size at $scale');
        expect(star.height, Tokens.text1 * scale);
      }
    }
  });
}
