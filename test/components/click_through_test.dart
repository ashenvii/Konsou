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

  Future<void> pumpRow(WidgetTester tester, List<Widget> parts) {
    pressed = [];
    return pumpInOverlay(
      tester,
      Row(mainAxisSize: MainAxisSize.min, children: parts),
    );
  }

  // two menus, an edit control, a plain control and a dim, side by side
  Future<void> pump(WidgetTester tester) async {
    await pumpRow(tester, [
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
    ]);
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

  testWidgets('an edit control on a row does not press the row either', (
    tester,
  ) async {
    await pumpRow(tester, [
      menu('Sort'),
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => pressed.add('row'),
        onSecondaryTap: () => pressed.add('right row'),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: CloseOnlyGuard(child: button('tick')),
        ),
      ),
    ]);
    for (final buttons in [kPrimaryButton, kSecondaryButton]) {
      await press(tester, find.text('Sort'));
      expect(find.text('Sort menu'), findsOneWidget);
      pressed.clear();
      await press(tester, find.text('tick'), buttons: buttons);
      expect(find.text('Sort menu'), findsNothing);
      expect(pressed, isEmpty);
    }
  });

  testWidgets('what sits on a dim works in one click with a menu open', (
    tester,
  ) async {
    pressed = [];
    await pumpInOverlay(
      tester,
      SizedBox(
        width: 500,
        height: 300,
        child: PageDim(
          onClose: () => pressed.add('dim'),
          child: Align(
            alignment: Alignment.topLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [menu('Date'), button('Done')],
            ),
          ),
        ),
      ),
    );
    await press(tester, find.text('Date'));
    pressed.clear();
    await press(tester, find.text('Done'));
    expect(find.text('Date menu'), findsNothing);
    expect(pressed, ['Done']);
  });

  testWidgets('a drag that starts on an edit control still scrolls', (
    tester,
  ) async {
    pressed = [];
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await pumpInOverlay(
      tester,
      SizedBox(
        width: 300,
        height: 300,
        child: ListView(
          controller: scroll,
          children: [
            menu('Sort'),
            CloseOnlyGuard(child: button('tick')),
            const SizedBox(height: 900),
          ],
        ),
      ),
    );
    await press(tester, find.text('Sort'));
    pressed.clear();
    await tester.drag(find.text('tick'), const Offset(0, -100));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Sort menu'), findsNothing);
    expect(scroll.offset, greaterThan(50));
    expect(pressed, isEmpty);
  });

  testWidgets("a screen reader's tap closes a dim that kept the last press", (
    tester,
  ) async {
    await openSort(tester);
    await press(tester, find.byType(PageDim));
    expect(pressed, isEmpty);
    tester
        .widget<GestureDetector>(
          find.descendant(
            of: find.byType(PageDim),
            matching: find.byType(GestureDetector),
          ),
        )
        .onTap!();
    expect(pressed, ['dim']);
  });

  testWidgets('a dim coming up closes a menu left open under it', (
    tester,
  ) async {
    pressed = [];
    final dimmed = ValueNotifier(false);
    addTearDown(dimmed.dispose);
    // the dim is on a layer of its own, as Quick search's is
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(800, 600)),
          child: Stack(
            children: [
              Positioned.fill(child: overlayAtTopLeft(menu('Sort'))),
              ValueListenableBuilder(
                valueListenable: dimmed,
                builder: (context, on, _) => on
                    ? Positioned.fill(
                        child: PageDim(onClose: () => pressed.add('dim')),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
    await press(tester, find.text('Sort'));
    pressed.clear();
    dimmed.value = true;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Sort menu'), findsNothing);
    await press(tester, find.byType(PageDim));
    expect(pressed, ['dim']);
  });
}
