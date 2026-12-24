import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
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
        child: overlayAtTopLeft(
          SizedBox(
            width: Tokens.railWidth,
            child: ValueListenableBuilder(
              valueListenable: location,
              builder: (context, path, _) =>
                  AppRail(location: path, onSelect: picked.add),
            ),
          ),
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

  Color iconOf(WidgetTester tester, String label) => tester
      .widget<AppIcon>(
        find.descendant(
          of: find.bySemanticsLabel(label),
          matching: find.byType(AppIcon),
        ),
      )
      .color;

  bool isOn(WidgetTester tester, String label) => tester
      .widget<FlatKey>(
        find.descendant(
          of: find.bySemanticsLabel(label),
          matching: find.byType(FlatKey),
        ),
      )
      .on;

  testWidgets('only the page showing is on', (tester) async {
    await pumpRail(tester, watchingPath);
    expect(isOn(tester, 'Watching'), isTrue);
    expect(iconOf(tester, 'Watching'), Tokens.onPop);
    for (final label in ['Library', 'Settings']) {
      expect(isOn(tester, label), isFalse);
      expect(iconOf(tester, label), Tokens.inkSoft);
    }
  });

  testWidgets('Library is active only on its own path', (tester) async {
    await pumpRail(tester, watchingPath);
    expect(iconOf(tester, 'Library'), Tokens.inkSoft);
    expect(iconOf(tester, 'Watching'), Tokens.onPop);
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

  testWidgets('Tab onto a place names it, as a hover does', (tester) async {
    await pumpRail(tester, libraryPath);
    expect(find.text('Library'), findsNothing);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.tab);
    focusAround(
      tester,
      find.descendant(
        of: find.bySemanticsLabel('Library'),
        matching: find.byType(AppIcon),
      ),
    );
    await tester.pump();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.tab);
    await tester.pump(Tokens.tipDelay);
    await tester.pump();
    expect(find.text('Library'), findsOneWidget);
    FocusManager.instance.primaryFocus!.unfocus();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('Library'), findsNothing);
  });
}
