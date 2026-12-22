import 'dart:ui' show SemanticsFlags, Tristate;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/app_button.dart';
import 'package:konsou/components/app_menu.dart';
import 'package:konsou/components/hover_tip.dart';
import 'package:konsou/components/anchored_grow.dart';
import 'package:konsou/components/app_popover.dart';
import 'package:konsou/components/popover_placement.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/icons/app_icon.dart';
import 'package:konsou/icons/app_icons.dart';

import '../support/pump_widget.dart';
import '../support/semantics_tree.dart';

void main() {
  group('placement', () {
    const area = Size(800, 600);
    const child = Size(200, 100);

    test('beside the anchor, centred on it', () {
      expect(
        placeBeside(
          anchor: const Rect.fromLTWH(0, 100, 48, 36),
          child: const Size(80, 30),
          area: area,
          gap: 4,
        ),
        const Offset(52, 103),
      );
    });

    test('beside the anchor flips left and stays inside, when it must', () {
      expect(
        placeBeside(
          anchor: const Rect.fromLTWH(760, 0, 40, 36),
          child: const Size(80, 30),
          area: area,
        ),
        const Offset(680, 3),
      );
    });

    test('a submenu sits beside its row, its first row level with it', () {
      expect(
        placeSubmenu(
          anchor: const Rect.fromLTWH(0, 100, 290, 36),
          child: const Size(200, 80),
          area: area,
          gap: Tokens.space1,
        ),
        const Offset(290 + Tokens.space1, 100 - Tokens.space1),
      );
    });

    test('under the anchor, lined up on the left', () {
      expect(
        placePopover(
          anchor: const Rect.fromLTWH(50, 40, 80, 36),
          child: child,
          area: area,
        ),
        const Offset(50, 76),
      );
    });

    test('hangs off the right edge of the anchor near the window edge', () {
      expect(
        placePopover(
          anchor: const Rect.fromLTWH(700, 40, 80, 36),
          child: child,
          area: area,
        ),
        const Offset(580, 76),
      );
    });

    test('flipped above when there is no room below', () {
      expect(
        placePopover(
          anchor: const Rect.fromLTWH(50, 540, 80, 36),
          child: child,
          area: area,
        ),
        const Offset(50, 440),
      );
    });

    test('a gap pushes it away from the anchor, below or above', () {
      expect(
        placePopover(
          anchor: const Rect.fromLTWH(50, 40, 80, 36),
          child: child,
          area: area,
          gap: 8,
        ),
        const Offset(50, 84),
      );
      expect(
        placePopover(
          anchor: const Rect.fromLTWH(50, 540, 80, 36),
          child: child,
          area: area,
          gap: 8,
        ),
        const Offset(50, 432),
      );
    });

    test('never negative, even from a wide anchor or a small area', () {
      expect(
        placePopover(
          anchor: const Rect.fromLTWH(-300, 10, 2000, 36),
          child: child,
          area: area,
        ).dx,
        0,
      );
      final offset = placePopover(
        anchor: const Rect.fromLTWH(10, 40, 80, 36),
        child: const Size(300, 500),
        area: const Size(250, 300),
      );
      expect(offset.dx, greaterThanOrEqualTo(0));
      expect(offset.dy, greaterThanOrEqualTo(0));
    });

    test('a pointer position opens at the pointer', () {
      expect(
        placePopover(
          anchor: const Rect.fromLTWH(300, 200, 0, 0),
          child: child,
          area: area,
        ),
        const Offset(300, 200),
      );
    });
  });

  group('menu', () {
    Future<void> pumpMenu(WidgetTester tester, List<MenuEntry> entries) =>
        tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Align(
              alignment: Alignment.topLeft,
              child: AppMenu(entries: entries),
            ),
          ),
        );

    testWidgets('each row is control height and runs its action', (
      tester,
    ) async {
      final taken = <String>[];
      await pumpMenu(tester, [
        MenuEntry(
          label: 'Watching',
          shortcut: '1',
          onPressed: () => taken.add('w'),
        ),
        MenuEntry(
          label: 'Planned',
          shortcut: '2',
          onPressed: () => taken.add('p'),
        ),
      ]);
      expect(
        tester.getSize(find.text('Watching')).height,
        lessThan(Tokens.controlHeight),
      );
      await tester.tap(find.text('Planned'));
      expect(taken, ['p']);
      // the shortcut is named in a hover tip, not drawn on the row
      expect(find.text('1'), findsNothing);
      expect(find.byType(HoverTip), findsNWidgets(2));
      expect(tester.getSize(find.byType(AppMenu)).width, AppMenu.minWidth);
    });

    testWidgets('the current choice has a check, and only then', (
      tester,
    ) async {
      await pumpMenu(tester, [
        MenuEntry(label: 'Recent', onPressed: () {}, selected: true),
        MenuEntry(label: 'Title', onPressed: () {}),
      ]);
      final checks = tester
          .widgetList<AppIcon>(find.byType(AppIcon))
          .where((icon) => icon.def == AppIcons.check);
      expect(checks, hasLength(1));
    });

    testWidgets('a menu without a current choice has no check column', (
      tester,
    ) async {
      await pumpMenu(tester, [
        MenuEntry(label: 'Open details', onPressed: () {}),
      ]);
      expect(find.byType(AppIcon), findsNothing);
    });

    testWidgets('removing is red', (tester) async {
      await pumpMenu(tester, [
        MenuEntry(
          label: 'Remove from list',
          onPressed: () {},
          destructive: true,
        ),
      ]);
      expect(
        tester.widget<Text>(find.text('Remove from list')).style!.color,
        Tokens.red,
      );
    });
  });

  group('popover', () {
    var picked = '';

    // [overlayAt] moves the overlay in from the window's corner, the way the
    // shell's rail and bar do for the page's overlay
    Future<void> pumpPopover(
      WidgetTester tester, {
      Offset overlayAt = Offset.zero,
      double anchorTop = 100,
      bool arrow = false,
    }) {
      picked = '';
      return tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(size: Size(800, 600)),
            child: Padding(
              padding: EdgeInsets.only(left: overlayAt.dx, top: overlayAt.dy),
              child: overlayAtTopLeft(
                Padding(
                  padding: EdgeInsets.only(left: 100, top: anchorTop),
                  child: AppPopover(
                    arrow: arrow,
                    builder: (context, handle) => AppButton(
                      label: 'Sort',
                      kind: ButtonKind.secondary,
                      onPressed: handle.open,
                    ),
                    popoverBuilder: (context, handle) => AppMenu(
                      entries: [
                        MenuEntry(
                          label: 'Title',
                          onPressed: () {
                            picked = 'title';
                            handle.close();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('opens under its anchor', (tester) async {
      await pumpPopover(tester);
      expect(find.byType(AppMenu), findsNothing);
      await tester.tap(find.text('Sort'));
      await tester.pumpAndSettle(); // the slide in
      expect(find.byType(AppMenu), findsOneWidget);
      final anchor = tester.getRect(find.byType(AppButton));
      final menu = tester.getTopLeft(find.byType(AppMenu));
      expect(menu, Offset(anchor.left, anchor.bottom));
    });

    // the arrow is the only path drawn in the panel's fill
    PaintPattern arrowAt(Offset tip, Offset beside) =>
        paints
          ..path(color: Tokens.panelFill, includes: [tip], excludes: [beside]);

    testWidgets("a popover with an arrow sits the arrow's height lower, "
        "flush on the left, the tip under the anchor's centre", (tester) async {
      await pumpPopover(tester, arrow: true);
      await tester.tap(find.text('Sort'));
      await tester.pumpAndSettle();
      final anchor = tester.getRect(find.byType(AppButton));
      expect(
        tester.getTopLeft(find.byType(AppMenu)),
        Offset(
          anchor.left,
          anchor.bottom + Tokens.space1 + Tokens.popoverArrowHeight,
        ),
      );
      final tipY = anchor.bottom + Tokens.space1 + 1;
      expect(
        find.byType(AnchoredGrow),
        arrowAt(
          Offset(anchor.center.dx, tipY),
          Offset(anchor.center.dx + Tokens.popoverArrowWidth, tipY),
        ),
      );
    });

    testWidgets('opened above its anchor, the arrow points down from its '
        'foot', (tester) async {
      await pumpPopover(tester, anchorTop: 560, arrow: true);
      await tester.tap(find.text('Sort'));
      await tester.pumpAndSettle();
      final anchor = tester.getRect(find.byType(AppButton));
      expect(
        tester.getRect(find.byType(AppMenu)).bottom,
        anchor.top - Tokens.space1 - Tokens.popoverArrowHeight,
      );
      final tipY = anchor.top - Tokens.space1 - 1;
      expect(
        find.byType(AnchoredGrow),
        arrowAt(
          Offset(anchor.center.dx, tipY),
          Offset(anchor.center.dx + Tokens.popoverArrowWidth, tipY),
        ),
      );
    });

    testWidgets('a menu has no arrow and opens flush under its key', (
      tester,
    ) async {
      await pumpPopover(tester);
      await tester.tap(find.text('Sort'));
      await tester.pumpAndSettle();
      expect(
        find.byType(AnchoredGrow),
        isNot(paints..path(color: Tokens.panelFill)),
      );
    });

    testWidgets('grows down out of its anchor, its top edge held', (
      tester,
    ) async {
      await pumpPopover(tester);
      await tester.tap(find.text('Sort'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      final anchor = tester.getRect(find.byType(AppButton));
      final growing = tester.getRect(find.byType(AppMenu));
      expect(growing.top, moreOrLessEquals(anchor.bottom));
      // scaled about the point under the anchor's centre, so the left edge
      // starts in from the anchor's
      expect(growing.left, greaterThan(anchor.left));
      await tester.pumpAndSettle();
      final settled = tester.getRect(find.byType(AppMenu));
      expect(growing.width, lessThan(settled.width));
      expect(settled.topLeft, Offset(anchor.left, anchor.bottom));
    });

    testWidgets('grows up out of its anchor when it opens above it', (
      tester,
    ) async {
      await pumpPopover(tester, anchorTop: 560);
      await tester.tap(find.text('Sort'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      final anchor = tester.getRect(find.byType(AppButton));
      final growing = tester.getRect(find.byType(AppMenu));
      expect(growing.bottom, moreOrLessEquals(anchor.top));
      await tester.pumpAndSettle();
      expect(
        growing.width,
        lessThan(tester.getSize(find.byType(AppMenu)).width),
      );
    });

    testWidgets('closed halfway in, it turns back from where it is', (
      tester,
    ) async {
      await pumpPopover(tester);
      await tester.tap(find.text('Sort'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      final before = tester.getRect(find.byType(AppMenu)).width;
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      // no jump: one frame later it is within a few pixels of where it was
      expect(
        tester.getRect(find.byType(AppMenu)).width,
        moreOrLessEquals(before, epsilon: 4),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppMenu), findsNothing);
    });

    testWidgets('opens under its anchor when the overlay is moved in', (
      tester,
    ) async {
      await pumpPopover(tester, overlayAt: const Offset(48, 36));
      await tester.tap(find.text('Sort'));
      await tester.pumpAndSettle(); // the slide in
      final anchor = tester.getRect(find.byType(AppButton));
      final menu = tester.getTopLeft(find.byType(AppMenu));
      expect(menu, Offset(anchor.left, anchor.bottom));
    });

    testWidgets('choosing a row runs it and closes', (tester) async {
      await pumpPopover(tester);
      await tester.tap(find.text('Sort'));
      await tester.pump();
      await tester.tap(find.text('Title'));
      await tester.pump();
      expect(picked, 'title');
      expect(find.byType(AppMenu), findsNothing);
    });

    testWidgets('a click outside closes it', (tester) async {
      await pumpPopover(tester);
      await tester.tap(find.text('Sort'));
      await tester.pump();
      await tester.tapAt(const Offset(600, 500));
      await tester.pump();
      expect(find.byType(AppMenu), findsNothing);
      expect(picked, '');
    });

    testWidgets('Escape closes it', (tester) async {
      await pumpPopover(tester);
      await tester.tap(find.text('Sort'));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.byType(AppMenu), findsNothing);
    });
  });

  testWidgets('a screen reader hears which row is checked and whether the '
      'menu a row opens is showing', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpWidget(
      tester,
      AppMenu(
        entries: [
          MenuEntry(label: 'On', selected: true, onPressed: () {}),
          MenuEntry(
            label: 'Opens',
            opensMenu: true,
            menuOpen: true,
            onPressed: () {},
          ),
        ],
      ),
    );
    SemanticsFlags flags(String label) =>
        listNodes(tester).singleWhere((n) => n.label == label).flagsCollection;
    expect(flags('On').isSelected, Tristate.isTrue);
    expect(flags('On').isExpanded, Tristate.none);
    expect(flags('Opens').isSelected, Tristate.isFalse);
    expect(flags('Opens').isExpanded, Tristate.isTrue);

    // a menu of actions has nothing to pick
    await pumpWidget(
      tester,
      AppMenu(
        entries: [MenuEntry(label: 'Remove', onPressed: () {})],
      ),
    );
    expect(flags('Remove').isSelected, Tristate.none);
    handle.dispose();
  });
}
