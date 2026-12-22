import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/app_popover.dart';
import 'package:konsou/components/close_only_guard.dart';
import 'package:konsou/components/page_dim.dart';

import '../support/pump_widget.dart';

void main() {
  late List<String> pressed;

  Widget button(String name, {VoidCallback? onTap}) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () {
      pressed.add(name);
      onTap?.call();
    },
    onSecondaryTap: () => pressed.add('right $name'),
    child: SizedBox(width: 100, height: 40, child: Text(name)),
  );

  Widget menu(String name, {Widget? inside}) => AppPopover(
    builder: (context, handle) => button(name, onTap: handle.open),
    popoverBuilder: (context, handle) =>
        SizedBox(width: 100, height: 60, child: inside ?? Text('$name menu')),
  );

  // two menus, an edit control, a plain control and a dim, side by side
  Future<void> pump(WidgetTester tester) async {
    pressed = [];
    await pumpInOverlay(
      tester,
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          menu('Sort'),
          const SizedBox(width: 20),
          menu('Filter'),
          const SizedBox(width: 20),
          CloseOnlyGuard(child: button('tick')),
          const SizedBox(width: 20),
          button('nav'),
          const SizedBox(width: 20),
          SizedBox(
            width: 100,
            height: 40,
            child: PageDim(onClose: () => pressed.add('dim')),
          ),
        ],
      ),
    );
  }

  Future<void> press(
    WidgetTester tester,
    Finder finder, {
    int buttons = kPrimaryButton,
  }) async {
    await tester.tap(finder, buttons: buttons, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> openSort(WidgetTester tester) async {
    await pump(tester);
    await press(tester, find.text('Sort'));
    pressed.clear();
  }

  testWidgets('one click leaves a menu and opens the next', (tester) async {
    await openSort(tester);
    await press(tester, find.text('Filter'));
    expect(find.text('Sort menu'), findsNothing);
    expect(find.text('Filter menu'), findsOneWidget);
  });

  testWidgets('a click on a plain control closes the menu and does its job', (
    tester,
  ) async {
    await openSort(tester);
    await press(tester, find.text('nav'));
    expect(find.text('Sort menu'), findsNothing);
    expect(pressed, ['nav']);
  });

  testWidgets('a right click closes the menu and reaches what it landed on', (
    tester,
  ) async {
    await openSort(tester);
    await press(tester, find.text('nav'), buttons: kSecondaryButton);
    expect(find.text('Sort menu'), findsNothing);
    expect(pressed, ['right nav']);
  });

  testWidgets('an edit control only closes the menu, then works', (
    tester,
  ) async {
    await openSort(tester);
    await press(tester, find.text('tick'));
    expect(find.text('Sort menu'), findsNothing);
    expect(pressed, isEmpty);
    await press(tester, find.text('tick'));
    expect(pressed, ['tick']);
  });

  testWidgets('a press on what opened it only closes it', (tester) async {
    await openSort(tester);
    await press(tester, find.text('Sort'));
    expect(find.text('Sort menu'), findsNothing);
    expect(pressed, isEmpty);
  });

  testWidgets('a dim under an open menu keeps the click', (tester) async {
    await openSort(tester);
    await press(tester, find.byType(PageDim));
    expect(find.text('Sort menu'), findsNothing);
    expect(pressed, isEmpty);
    await press(tester, find.byType(PageDim));
    expect(pressed, ['dim']);
  });
}
