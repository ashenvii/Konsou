import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/app_button.dart';
import 'package:konsou/components/flat_key.dart';
import 'package:konsou/components/key_count.dart';
import 'package:konsou/design/tokens.dart';

import '../support/pump_widget.dart';

void main() {
  FlatKey keyOf(WidgetTester tester) => tester.widget(find.byType(FlatKey));

  testWidgets('primary is garnet, 36 tall, and fires on tap', (tester) async {
    var taps = 0;
    await pumpWidget(
      tester,
      AppButton(label: 'Browse', onPressed: () => taps++),
    );
    expect(keyOf(tester).main, isTrue);
    expect(tester.getSize(find.byType(AppButton)).height, Tokens.controlHeight);
    await tester.tap(find.byType(AppButton));
    expect(taps, 1);
  });

  testWidgets('secondary is a faint face', (tester) async {
    await pumpWidget(
      tester,
      AppButton(
        label: 'Surprise me',
        kind: ButtonKind.secondary,
        onPressed: () {},
      ),
    );
    expect(keyOf(tester).main, isFalse);
    expect(keyOf(tester).face, isTrue);
  });

  testWidgets('a count shows in a badge after the label', (tester) async {
    await pumpWidget(
      tester,
      AppButton(
        label: 'Watching',
        kind: ButtonKind.secondary,
        opensMenu: true,
        count: 571,
        onPressed: () {},
      ),
    );
    expect(find.byType(KeyCount), findsOneWidget);
    expect(find.text('571'), findsOneWidget);
    expect(tester.getSize(find.byType(AppButton)).height, Tokens.controlHeight);
  });

  testWidgets('width is the label plus 16 each side', (tester) async {
    await pumpWidget(tester, AppButton(label: 'Go', onPressed: () {}));
    final text = tester.getSize(find.text('Go')).width;
    final button = tester.getSize(find.byType(AppButton)).width;
    expect(button, text + 2 * Tokens.space4);
  });

  testWidgets('the main button is bold, the others are regular', (
    tester,
  ) async {
    FontWeight? weight() =>
        tester.widget<Text>(find.byType(Text)).style?.fontWeight;
    await pumpWidget(tester, AppButton(label: 'Go', onPressed: () {}));
    expect(weight(), FontWeight.w600);
    await pumpWidget(
      tester,
      AppButton(label: 'Go', kind: ButtonKind.secondary, onPressed: () {}),
    );
    expect(weight(), FontWeight.w400);
    await pumpWidget(tester, const AppButton(label: 'Go', onPressed: null));
    expect(weight(), FontWeight.w400);
  });

  testWidgets('primary is garnet, disabled primary drops to a plain key', (
    tester,
  ) async {
    await pumpWidget(tester, AppButton(label: 'Save', onPressed: () {}));
    expect(keyOf(tester).main, isTrue);
    await pumpWidget(tester, const AppButton(label: 'Save', onPressed: null));
    expect(keyOf(tester).main, isFalse);
    expect(keyOf(tester).face, isTrue);
  });
}
