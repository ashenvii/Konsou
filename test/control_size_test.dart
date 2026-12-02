import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/app_button.dart';
import 'package:konsou/components/icon_square_button.dart';
import 'package:konsou/components/solid_icon_button.dart';
import 'package:konsou/components/text_action.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/icons/app_icon.dart';
import 'package:konsou/icons/app_icons.dart';
import 'package:konsou/shell/window_buttons.dart';

import 'support/pump_widget.dart';

// Every button is one height, so a key in the bar, the rail's page or the
// Detail page reads the same size (owner, 2026-12-03). Width may stretch.
void main() {
  final buttons = <String, Widget>{
    'primary AppButton': AppButton(label: 'Add', onPressed: () {}),
    'secondary AppButton': AppButton(
      label: 'Sort',
      kind: ButtonKind.secondary,
      onPressed: () {},
    ),
    'IconSquareButton': IconSquareButton(
      icon: AppIcons.search,
      label: 'Search',
      onPressed: () {},
    ),
    'SolidIconButton': SolidIconButton(
      icon: AppIcons.arrowLeft,
      label: 'Back',
      onPressed: () {},
    ),
    'TextAction': TextAction(label: 'More', onPressed: () {}),
  };

  for (final entry in buttons.entries) {
    testWidgets('${entry.key} is a control tall', (tester) async {
      await pumpWidget(tester, entry.value);
      expect(
        tester.getSize(find.byWidget(entry.value)).height,
        Tokens.controlHeight,
      );
      for (final icon in tester.widgetList<AppIcon>(find.byType(AppIcon))) {
        expect(icon.size, Tokens.iconSize);
      }
    });
  }

  testWidgets('a window button draws a key a control tall', (tester) async {
    await pumpWidget(
      tester,
      WindowButton(glyph: WindowGlyph.close, onPressed: () {}),
    );
    expect(Tokens.windowKeyHeight, Tokens.controlHeight);
    expect(Tokens.quickSearchHeight, Tokens.controlHeight);
    // the bar holds a control with room above and below
    expect(Tokens.barHeight, greaterThan(Tokens.controlHeight));
  });
}
