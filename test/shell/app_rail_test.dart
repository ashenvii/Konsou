import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/icons/app_icon.dart';
import 'package:konsou/shell/app_rail.dart';

import '../support/pump_widget.dart';

void main() {
  Future<List<String>> pumpRail(WidgetTester tester, String location) async {
    final picked = <String>[];
    await pumpWidget(
      tester,
      SizedBox(
        width: 400,
        height: 400,
        child: Overlay(
          initialEntries: [
            OverlayEntry(
              builder: (context) => Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: Tokens.railWidth,
                  child: AppRail(location: location, onSelect: picked.add),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return picked;
  }

  testWidgets('shows the three places, Settings last', (tester) async {
    await pumpRail(tester, libraryPath);
    expect(find.bySemanticsLabel('Discover'), findsNothing);
    expect(find.bySemanticsLabel('Schedule'), findsNothing);
    for (final label in ['Library', 'Watching', 'Settings']) {
      expect(find.bySemanticsLabel(label), findsOneWidget);
    }
    final library = tester.getTopLeft(find.bySemanticsLabel('Library')).dy;
    final settings = tester.getTopLeft(find.bySemanticsLabel('Settings')).dy;
    expect(settings, greaterThan(library));
  });

  // the current page also draws a blurred copy under its icon; the icon itself
  // is the last one
  Color iconOf(WidgetTester tester, String label) => tester
      .widgetList<AppIcon>(
        find.descendant(
          of: find.bySemanticsLabel(label),
          matching: find.byType(AppIcon),
        ),
      )
      .last
      .color;

  testWidgets('only the page showing is cyan, with a mark on the edge', (
    tester,
  ) async {
    await pumpRail(tester, watchingPath);
    expect(iconOf(tester, 'Watching'), Tokens.pop);
    final mark = find.descendant(
      of: find.bySemanticsLabel('Watching'),
      matching: find.byKey(const Key('rail-lit-edge')),
    );
    expect(tester.getSize(mark).width, Tokens.litEdge);
    for (final label in ['Library', 'Settings']) {
      expect(iconOf(tester, label), Tokens.inkMuted);
    }
  });

  testWidgets('Library is active only on its own path', (tester) async {
    await pumpRail(tester, watchingPath);
    expect(iconOf(tester, 'Library'), Tokens.inkMuted);
    expect(iconOf(tester, 'Watching'), Tokens.pop);
  });

  testWidgets('a tap names the place', (tester) async {
    final picked = await pumpRail(tester, libraryPath);
    await tester.tap(find.bySemanticsLabel('Watching'));
    await tester.tap(find.bySemanticsLabel('Settings'));
    expect(picked, [watchingPath, settingsPath]);
  });

  testWidgets('each place shows its name under its icon, lit when current', (
    tester,
  ) async {
    await pumpRail(tester, watchingPath);
    for (final label in ['Library', 'Watching', 'Settings']) {
      final name = find.descendant(
        of: find.bySemanticsLabel(label),
        matching: find.text(label),
      );
      expect(name, findsOneWidget);
      final icon = tester.getBottomLeft(
        find
            .descendant(
              of: find.bySemanticsLabel(label),
              matching: find.byType(AppIcon),
            )
            .last,
      );
      expect(tester.getTopLeft(name).dy, greaterThan(icon.dy));
    }
    final lit = tester.widget<Text>(
      find.descendant(
        of: find.bySemanticsLabel('Watching'),
        matching: find.text('Watching'),
      ),
    );
    expect(lit.style!.color, Tokens.pop);
  });
}
