import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/app_button.dart';
import 'package:konsou/components/app_checkbox.dart';
import 'package:konsou/components/key_count.dart';
import 'package:konsou/components/tab_key.dart';
import 'package:konsou/design/tokens.dart';

import 'support/pump_widget.dart';

/// What the components do with awkward input: very long labels, a squeezed
/// space, a large system text size, a right-to-left language, odd counts.
void main() {
  const long =
      'A label far too long for the space it is given, in any language at all';
  const narrow = 100.0;

  Widget squeezed(Widget child) => SizedBox(width: narrow, child: child);

  testWidgets('a long button label stays on one line inside its space', (
    tester,
  ) async {
    await pumpWidget(
      tester,
      squeezed(AppButton(label: long, onPressed: () {})),
    );
    expect(tester.takeException(), isNull);
    final box = tester.getSize(find.byType(AppButton));
    expect(box.width, lessThanOrEqualTo(narrow));
    expect(box.height, Tokens.controlHeight);
    final label = tester.widget<Text>(find.text(long));
    expect(label.maxLines, 1);
    expect(label.overflow, TextOverflow.ellipsis);
  });

  for (final scale in [1.5, 2.0, 3.0]) {
    testWidgets('a text size of $scale times does not break the controls', (
      tester,
    ) async {
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Align(
              alignment: Alignment.topLeft,
              // a Wrap, so three controls at 3x that are wider together than
              // the 800 test screen do not count as one of them breaking
              child: Wrap(
                children: [
                  AppButton(label: 'Browse', onPressed: () {}),
                  TabKey(label: 'Watching', selected: true, onPressed: () {}),
                  AppCheckbox(value: CheckValue.checked, onChanged: (_) {}),
                ],
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      // The controls keep their drawn height; only the label grows.
      expect(
        tester.getSize(find.byType(AppButton)).height,
        Tokens.controlHeight,
      );
    });
  }

  testWidgets('the controls lay out right to left without errors', (
    tester,
  ) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: Align(
          alignment: Alignment.topRight,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TabKey(label: 'مشاهدة', selected: true, onPressed: () {}),
              TabKey(label: 'Top 10', selected: false, onPressed: () {}),
              AppButton(label: 'تصفح', onPressed: () {}),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a count of 0, a negative one and a huge one all draw', (
    tester,
  ) async {
    for (final (count, shown) in [(0, '0'), (-4, '-4'), (1000000, '1000000')]) {
      await pumpWidget(tester, KeyCount(count));
      expect(tester.takeException(), isNull);
      expect(find.text(shown), findsOneWidget);
      expect(tester.getSize(find.byType(KeyCount)).height, Tokens.keyCountSize);
    }
  });

  testWidgets('an empty label does not break a button or a tab', (
    tester,
  ) async {
    await pumpRow(tester, [
      AppButton(label: '', onPressed: () {}),
      TabKey(label: '', selected: true, onPressed: () {}),
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a fast double tap fires twice, once per tap', (tester) async {
    var taps = 0;
    await pumpWidget(tester, AppButton(label: 'Save', onPressed: () => taps++));
    await tester.tap(find.byType(AppButton));
    await tester.tap(find.byType(AppButton));
    expect(taps, 2);
  });
}
