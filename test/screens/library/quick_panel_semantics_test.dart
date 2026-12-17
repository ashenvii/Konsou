import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/library_screen_app.dart';
import '../../support/semantics_spy.dart';
import '../../support/semantics_tree.dart';

void main() {
  SemanticsSpyBinding();
  late FakeEdits edits;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    edits = FakeEdits();
    orphans.clear();
  });

  // twelve watching rows, Title 0 to Title 11
  Future<void> pumpTitles(WidgetTester tester) => pumpLibraryScreen(tester, [
    for (var i = 0; i < 12; i++) listedRow('$i', 'watching', name: 'Title $i'),
  ], edits);

  // 40 frames of 16 ms, long enough for the panel to come or go
  Future<void> runFrames(WidgetTester tester) async {
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  // the twelve rows with semantics on, then Title 0's panel open; the test
  // disposes the handle
  Future<SemanticsHandle> openOnFirst(WidgetTester tester) async {
    final handle = tester.ensureSemantics();
    await pumpTitles(tester);
    spyStep = 'open';
    await tester.tap(find.text('Title 0'), buttons: kSecondaryButton);
    await runFrames(tester);
    return handle;
  }

  // The Windows accessibility bridge refuses an update that sends a node its
  // tree cannot reach (the probe logged one such error per frame while a
  // modal blocked the page), and a screen reader is left with a stale tree.
  testWidgets('opening and closing the quick panel sends no node without a '
      'parent', (tester) async {
    final handle = await openOnFirst(tester);
    // the panel's own keys are in the tree the screen reader walks, and the
    // rows behind it are not
    expect(nodesLabelled(tester, 'Open details'), 1);
    expect(nodesLabelled(tester, 'Title 5'), 0);
    spyStep = 'close';
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await runFrames(tester);
    // the page is back once the panel has gone
    expect(nodesLabelled(tester, 'Title 5'), greaterThan(0));
    expect(nodesLabelled(tester, 'Open details'), 0);
    handle.dispose();
    expect(orphans, isEmpty);
  });

  // The panel is an entry of the overlay of its own, so the dim is not under
  // the row: a press on the page behind it closes the panel and nothing else.
  testWidgets('a press on the dim closes the panel and edits nothing', (
    tester,
  ) async {
    final handle = await openOnFirst(tester);
    expect(nodesLabelled(tester, 'Open details'), 1);
    spyStep = 'press';
    await tester.tapAt(const Offset(900, 600));
    await runFrames(tester);
    expect(nodesLabelled(tester, 'Open details'), 0);
    expect(edits.calls, isEmpty);
    handle.dispose();
    expect(orphans, isEmpty);
  });

  // The panel is shown again at once, and goes quietly if the page is torn
  // down with it open.
  testWidgets('opening it twice in a row and leaving it open is clean', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpTitles(tester);
    for (var n = 0; n < 2; n++) {
      spyStep = 'open $n';
      await tester.tap(find.text('Title $n'), buttons: kSecondaryButton);
      await tester.pump(const Duration(milliseconds: 16));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.tap(find.text('Title 3'), buttons: kSecondaryButton);
    await runFrames(tester);
    await tester.pumpWidget(const SizedBox());
    handle.dispose();
    expect(tester.takeException(), isNull);
    expect(orphans, isEmpty);
  });
}
