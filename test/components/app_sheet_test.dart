import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/app_sheet.dart';
import 'package:konsou/components/back_guard.dart';
import 'package:konsou/components/floating_panel.dart';
import 'package:konsou/components/page_dim.dart';
import 'package:konsou/design/tokens.dart';

import '../support/semantics_tree.dart';

void main() {
  late List<String> calls;
  late bool changed;

  setUp(() {
    calls = [];
    changed = false;
  });

  Future<void> pumpSheet(WidgetTester tester, {Size? size}) async {
    if (size != null) {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Overlay(
          initialEntries: [
            OverlayEntry(
              builder: (_) => AppSheet(
                title: 'Your entry',
                changed: () => changed,
                onCancel: () => calls.add('cancel'),
                onDone: () => calls.add('done'),
                child: const SizedBox(height: 100),
              ),
            ),
          ],
        ),
      ),
    );
  }

  testWidgets('the page under the sheet is out of the semantics tree', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Overlay(
          initialEntries: [
            OverlayEntry(
              builder: (_) => Semantics(
                label: 'Page behind',
                child: const SizedBox.expand(),
              ),
            ),
            OverlayEntry(
              builder: (_) => AppSheet(
                title: 'Your entry',
                changed: () => false,
                onCancel: () {},
                onDone: () {},
                child: const SizedBox(height: 100),
              ),
            ),
          ],
        ),
      ),
    );
    expect(nodesLabelled(tester, 'Page behind'), 0);
    expect(nodesLabelled(tester, 'Your entry'), 1);
    handle.dispose();
  });

  testWidgets('Done saves', (tester) async {
    await pumpSheet(tester);
    await tester.tap(find.text('Done'));
    expect(calls, ['done']);
  });

  testWidgets('with nothing changed Cancel, Escape, the dim and Back close', (
    tester,
  ) async {
    await pumpSheet(tester);
    await tester.tap(find.text('Cancel'));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.tapAt(const Offset(2, 2));
    expect(BackGuard.takeBack(), isTrue);
    expect(calls, ['cancel', 'cancel', 'cancel', 'cancel']);
  });

  testWidgets('with changes Cancel asks first', (tester) async {
    changed = true;
    await pumpSheet(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    expect(calls, isEmpty);
    expect(find.text('Discard changes?'), findsOneWidget);

    await tester.tap(find.text('Keep editing'));
    await tester.pump();
    expect(find.text('Discard changes?'), findsNothing);
    expect(calls, isEmpty);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.tap(find.text('Discard'));
    expect(calls, ['cancel']);
  });

  testWidgets('Escape and Back while asking keep editing', (tester) async {
    changed = true;
    await pumpSheet(tester);
    BackGuard.takeBack();
    await tester.pump();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(find.text('Discard changes?'), findsNothing);
    expect(calls, isEmpty);
  });

  testWidgets('a click on the sheet is not a click on the dim', (tester) async {
    await pumpSheet(tester);
    await tester.tap(find.text('Your entry'));
    expect(calls, isEmpty);
  });

  testWidgets('Back goes to the page once the sheet is gone', (tester) async {
    await pumpSheet(tester);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(BackGuard.takeBack(), isFalse);
  });

  testWidgets('centred under the top where it fits, else from the bottom', (
    tester,
  ) async {
    await pumpSheet(tester, size: const Size(1200, 800));
    final wide = tester.getRect(find.byType(FloatingPanel));
    expect(wide.width, Tokens.sheetWidth);
    expect(wide.center.dx, closeTo(600, 1));
    expect(wide.top, Tokens.space5);

    await pumpSheet(tester, size: const Size(400, 800));
    final narrow = tester.getRect(find.byType(FloatingPanel));
    expect(narrow.width, 400);
    expect(narrow.bottom, 800);
    expect(find.byType(PageDim), findsOneWidget);
  });
}
