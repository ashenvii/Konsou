import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/flat_key.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/icons/app_icon.dart';
import 'package:konsou/shell/app_rail.dart';

import '../support/pump_widget.dart';

void main() {
  // the page showing; the Overlay keeps its first entry, so a new location
  // reaches the rail through this rather than through a new tree
  final location = ValueNotifier(libraryPath);
  tearDown(() => location.value = libraryPath);

  Future<List<String>> pumpRail(WidgetTester tester, String path) async {
    final picked = <String>[];
    location.value = path;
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
                  child: ValueListenableBuilder(
                    valueListenable: location,
                    builder: (context, path, _) =>
                        AppRail(location: path, onSelect: picked.add),
                  ),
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

  double keyTop(WidgetTester tester, String label) => tester
      .getTopLeft(
        find.descendant(
          of: find.bySemanticsLabel(label),
          matching: find.byType(FlatKey),
        ),
      )
      .dy;

  testWidgets('only the page showing is cyan, with a mark on the edge', (
    tester,
  ) async {
    await pumpRail(tester, watchingPath);
    expect(iconOf(tester, 'Watching'), Tokens.pop);
    final mark = find.byKey(const Key('rail-lit-edge'));
    expect(tester.getSize(mark).width, Tokens.litEdge);
    expect(tester.getTopLeft(mark).dy, keyTop(tester, 'Watching') + 4);
    for (final label in ['Library', 'Settings']) {
      expect(iconOf(tester, label), Tokens.inkSoft);
    }
  });

  testWidgets('the mark glides to the new page, and lands on it', (
    tester,
  ) async {
    await pumpRail(tester, libraryPath);
    final mark = find.byKey(const Key('rail-lit-edge'));
    final from = tester.getTopLeft(mark).dy;
    await pumpRail(tester, settingsPath);
    await tester.pump(const Duration(milliseconds: 100));
    final midway = tester.getTopLeft(mark).dy;
    final to = keyTop(tester, 'Settings') + 4;
    expect(midway, inExclusiveRange(from, to));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(mark).dy, closeTo(to, 0.01));
  });

  testWidgets('Library is active only on its own path', (tester) async {
    await pumpRail(tester, watchingPath);
    expect(iconOf(tester, 'Library'), Tokens.inkSoft);
    expect(iconOf(tester, 'Watching'), Tokens.pop);
  });

  testWidgets('a tap names the place', (tester) async {
    final picked = await pumpRail(tester, libraryPath);
    await tester.tap(find.bySemanticsLabel('Watching'));
    await tester.tap(find.bySemanticsLabel('Settings'));
    expect(picked, [watchingPath, settingsPath]);
  });

  testWidgets('a place names itself in a tip after a short hover', (
    tester,
  ) async {
    await pumpRail(tester, libraryPath);
    expect(find.text('Watching'), findsNothing);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.bySemanticsLabel('Watching')));
    await tester.pump(Tokens.tipDelay);
    await tester.pumpAndSettle();
    expect(find.text('Watching'), findsOneWidget);
  });

  testWidgets('each place is one flat key a control tall', (tester) async {
    await pumpRail(tester, libraryPath);
    for (final label in ['Library', 'Watching', 'Settings']) {
      final key = find.descendant(
        of: find.bySemanticsLabel(label),
        matching: find.byType(FlatKey),
      );
      expect(tester.getSize(key), const Size.square(Tokens.controlHeight));
    }
  });
}
