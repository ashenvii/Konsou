import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/tab_key.dart';
import 'package:konsou/components/tab_row.dart';
import 'package:konsou/icons/app_icon.dart';
import 'package:konsou/icons/app_icons.dart';

import '../support/pump_widget.dart';

void main() {
  // ten names in a row 300 wide, the first with an icon and a count
  Future<List<int>> pump(WidgetTester tester, {required int shown}) async {
    final picked = <int>[];
    await pumpWidget(
      tester,
      SizedBox(
        width: 300,
        child: TabRow(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          tabs: [
            const (label: 'First', icon: AppIcons.library, count: '12'),
            for (var i = 1; i < 10; i++)
              (label: 'Name $i', icon: null, count: null),
          ],
          shown: shown,
          onPick: picked.add,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return picked;
  }

  Rect name(WidgetTester tester, String label) =>
      tester.getRect(find.widgetWithText(TabKey, label));

  testWidgets('a name shows its icon and count, and says the count', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final picked = await pump(tester, shown: 0);
    final first = find.widgetWithText(TabKey, 'First');
    expect(
      find.descendant(of: first, matching: find.byType(AppIcon)),
      findsOneWidget,
    );
    expect(find.byType(AppIcon), findsOneWidget);
    expect(find.descendant(of: first, matching: find.text('12')), findsOne);
    expect(find.bySemanticsLabel('First, 12'), findsOneWidget);
    expect(find.bySemanticsLabel('Name 1'), findsOneWidget);
    await tester.tap(find.text('Name 1'));
    expect(picked, [1]);
    handle.dispose();
  });

  testWidgets('the one that is on is brought into view, at first and when it '
      'changes', (tester) async {
    await pump(tester, shown: 9);
    final row = tester.getRect(find.byType(TabRow));
    // the last one stops the padding short of the edge
    expect(name(tester, 'Name 9').right, row.right - 16);
    await pump(tester, shown: 5);
    expect(name(tester, 'Name 5').center.dx, closeTo(row.center.dx, 0.5));
    await pump(tester, shown: 0);
    expect(name(tester, 'First').left, row.left + 16);
  });
}
