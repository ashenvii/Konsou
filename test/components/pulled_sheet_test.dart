import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/app_popover.dart';
import 'package:konsou/components/app_sheet.dart';
import 'package:konsou/components/fading_portal.dart';
import 'package:konsou/components/foot_sheet.dart';
import 'package:konsou/components/panel_frame.dart';
import 'package:konsou/components/pulled_sheet.dart';

import '../support/pump_widget.dart';

const _window = Size(360, 780);
const _high = 400.0;

void main() {
  late PopoverHandle handle;

  // a sheet 400 high whose list is [rows] of 50
  Future<void> openSheet(WidgetTester tester, {required int rows}) async {
    setWindow(tester, _window);
    await tester.pumpWidget(
      _wrap(
        AppPopover(
          ownLayer: true,
          builder: (context, opened) {
            handle = opened;
            return const Text('the page');
          },
          popoverBuilder: (context, _) => PanelFrame(
            sheet: true,
            maxHeight: _high,
            child: SizedBox(
              height: _high,
              child: PanelScroll(
                children: [
                  for (var row = 0; row < rows; row++)
                    SizedBox(height: 50, child: Text('row $row')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    openAtFoot(tester.element(find.text('the page')), handle);
    await tester.pumpAndSettle();
  }

  final grip = find.byType(SheetGrip);
  double top(WidgetTester tester) => tester.getTopLeft(grip).dy;
  final rest = _window.height - _high;

  testWidgets('it comes up from under the foot', (tester) async {
    await openSheet(tester, rows: 3);
    expect(top(tester), rest);
    handle.close();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final going = top(tester);
    expect(going, inExclusiveRange(rest, _window.height));
    await tester.pumpAndSettle();
    expect(grip, findsNothing);
  });

  testWidgets('it rests on whole device pixels with no gap at its foot', (
    tester,
  ) async {
    const ratio = 2.625;
    setWindow(tester, const Size(1080, 2340), pixelRatio: ratio);
    for (final high in [300.0, 300.1, 317.37, 251.9]) {
      await tester.pumpWidget(
        _wrap(
          AppPopover(
            key: ValueKey(high),
            ownLayer: true,
            builder: (context, opened) {
              handle = opened;
              return const Text('the page');
            },
            popoverBuilder: (context, _) =>
                SizedBox(key: const Key('sheet'), width: 300, height: high),
          ),
          pixelRatio: ratio,
        ),
      );
      openAtFoot(tester.element(find.text('the page')), handle);
      await tester.pumpAndSettle();
      final sheet = tester.getRect(find.byKey(const Key('sheet')));
      final top = sheet.top * ratio;
      expect(top, closeTo(top.roundToDouble(), 0.001), reason: '$high');
      final over = sheet.bottom * ratio - 2340;
      expect(over, inInclusiveRange(-0.02, 1), reason: '$high');
    }
  });

  for (final (name, rows) in [('short', 3), ('long', 30)]) {
    testWidgets('a $name list at its top is pulled down with its sheet', (
      tester,
    ) async {
      await openSheet(tester, rows: rows);
      final finger = await tester.startGesture(
        tester.getCenter(find.text('row 1')),
      );
      await finger.moveBy(const Offset(0, 40));
      await tester.pump(const Duration(milliseconds: 100));
      final caught = top(tester);
      await finger.moveBy(const Offset(0, 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(top(tester) - caught, closeTo(100, 0.5));
      // under half and let go slowly, it goes back up
      await tester.pump(const Duration(seconds: 1));
      await finger.moveBy(const Offset(0, 1));
      await finger.up();
      await tester.pumpAndSettle();
      expect(top(tester), rest);
    });
  }

  testWidgets('let go slowly past half of it, it closes', (tester) async {
    await openSheet(tester, rows: 3);
    await tester.timedDragFrom(
      Offset(180, rest + 10),
      const Offset(0, _high * 0.6),
      const Duration(seconds: 2),
    );
    await tester.pumpAndSettle();
    expect(grip, findsNothing);
  });

  testWidgets('a quick flick down closes it from the list', (tester) async {
    await openSheet(tester, rows: 30);
    await tester.fling(find.text('row 1'), const Offset(0, 80), 1200);
    await tester.pumpAndSettle();
    expect(grip, findsNothing);
  });

  testWidgets('one finger scrolls the list to its top, then moves the sheet', (
    tester,
  ) async {
    await openSheet(tester, rows: 30);
    final list = tester.state<ScrollableState>(find.byType(Scrollable));
    list.position.jumpTo(120);
    await tester.pump();
    final finger = await tester.startGesture(const Offset(180, 500));
    await finger.moveBy(const Offset(0, 30));
    await tester.pump();
    await finger.moveBy(Offset(0, list.position.pixels + 60));
    await tester.pump();
    expect(list.position.pixels, 0);
    expect(top(tester) - rest, closeTo(60, 0.5));
    // back up: the sheet first, then the list
    await finger.moveBy(const Offset(0, -100));
    await tester.pump();
    expect(top(tester), rest);
    expect(list.position.pixels, closeTo(40, 0.5));
    await finger.up();
    await tester.pumpAndSettle();
    expect(grip, findsOneWidget);
  });

  testWidgets('a list flung to its top does not close the sheet', (
    tester,
  ) async {
    await openSheet(tester, rows: 30);
    final list = tester.state<ScrollableState>(find.byType(Scrollable));
    list.position.jumpTo(300);
    await tester.pump();
    await tester.fling(find.text('row 8'), const Offset(0, 100), 3000);
    await tester.pumpAndSettle();
    expect(list.position.pixels, 0);
    expect(top(tester), rest);
  });

  testWidgets('a tap while it comes up does not send it back', (tester) async {
    await openSheet(tester, rows: 3);
    handle.close();
    await tester.pumpAndSettle();
    openAtFoot(tester.element(find.text('the page')), handle);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    await tester.pump(const Duration(milliseconds: 30));
    await tester.tapAt(Offset(180, _window.height - 5));
    await tester.pumpAndSettle();
    expect(top(tester), rest);
  });

  testWidgets('an edit sheet with changes springs back and asks', (
    tester,
  ) async {
    var changed = true;
    var closed = 0;
    setWindow(tester, _window);
    await tester.pumpWidget(
      _wrap(_Edits(changed: () => changed, onClosed: () => closed++)),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final rest = tester.getTopLeft(find.byType(SheetPanel)).dy;
    Future<void> flick() async {
      await tester.fling(find.text('Edit entry'), const Offset(0, 80), 1500);
      await tester.pumpAndSettle();
    }

    await flick();
    expect(find.text('Discard changes?'), findsOneWidget);
    expect(tester.getTopLeft(find.byType(SheetPanel)).dy, rest);
    expect(closed, 0);
    await tester.tap(find.text('Keep editing'));
    changed = false;
    await tester.pumpAndSettle();
    await flick();
    expect(find.byType(SheetPanel), findsNothing);
    expect(closed, 1);
  });
}

// the app's own surface, under the window's size
Widget _wrap(Widget child, {double pixelRatio = 1}) => MediaQuery(
  data: MediaQueryData(size: _window, devicePixelRatio: pixelRatio),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: overlayAtTopLeft(child),
  ),
);

class _Edits extends StatefulWidget {
  const _Edits({required this.changed, required this.onClosed});

  final ValueGetter<bool> changed;
  final VoidCallback onClosed;

  @override
  State<_Edits> createState() => _EditsState();
}

class _EditsState extends State<_Edits> with FadingPortalOwner {
  @override
  Widget build(BuildContext context) => FadingPortal(
    controller: portal,
    visible: portalOpen,
    ownLayer: true,
    spring: AppSheet.comesUp(context),
    slides: true,
    overlay: (_) => AppSheet(
      title: 'Edit entry',
      changed: widget.changed,
      onCancel: () {
        widget.onClosed();
        closePortal();
      },
      onDone: closePortal,
      child: const SizedBox(height: 200),
    ),
    child: GestureDetector(onTap: openPortal, child: const Text('open')),
  );
}
