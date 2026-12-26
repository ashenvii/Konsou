import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:konsou/app/panel_page.dart';
import 'package:konsou/app/quiet_page.dart';
import 'package:konsou/components/pulled_sheet.dart';

import '../support/pump_widget.dart';

void main() {
  const panel = Key('panel');
  const pull = Key('pull');
  const size = Size(360, 780);

  // the page with its panel open over it
  Future<GoRouter> open(WidgetTester tester, {bool still = false}) async {
    setWindow(tester, size);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: still);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          pageBuilder: (context, state) =>
              const QuietPage(child: Text('the page')),
        ),
        GoRoute(
          path: '/panel',
          pageBuilder: (context, state) => PanelPage(
            key: state.pageKey,
            child: const Stack(
              key: panel,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 100,
                  child: PullArea(key: pull),
                ),
              ],
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      WidgetsApp.router(color: const Color(0xFF000000), routerConfig: router),
    );
    // done only once the panel is left, so not waited for
    unawaited(router.push('/panel'));
    await tester.pump();
    await tester.pump();
    return router;
  }

  double top(WidgetTester tester) => tester.getTopLeft(find.byKey(panel)).dy;

  testWidgets('it comes up from the foot, with the page still over it', (
    tester,
  ) async {
    await open(tester);
    expect(top(tester), greaterThan(700));
    await tester.pumpAndSettle();
    expect(top(tester), inExclusiveRange(0, 100));
    expect(tester.getBottomLeft(find.byKey(panel)).dy, size.height);
    expect(find.text('the page'), findsOneWidget);
  });

  testWidgets('with animations off it is there, and gone, at once', (
    tester,
  ) async {
    await open(tester, still: true);
    expect(top(tester), lessThan(100));
    await tester.tapAt(const Offset(180, 5));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(find.byKey(panel), findsNothing);
  });

  testWidgets('a tap on the dim closes it', (tester) async {
    await open(tester);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(180, 5));
    await tester.pumpAndSettle();
    expect(find.byKey(panel), findsNothing);
  });

  testWidgets('Escape closes it', (tester) async {
    await open(tester);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(panel), findsNothing);
  });

  testWidgets('a pull moves it with the finger, and a short one springs back', (
    tester,
  ) async {
    await open(tester);
    await tester.pumpAndSettle();
    final rest = top(tester);
    final finger = await tester.startGesture(
      tester.getCenter(find.byKey(pull)),
    );
    await finger.moveBy(const Offset(0, 30));
    await tester.pump(const Duration(milliseconds: 100));
    final caught = top(tester);
    await finger.moveBy(const Offset(0, 80));
    await tester.pump(const Duration(milliseconds: 100));
    expect(top(tester) - caught, closeTo(80, 0.5));
    // up past where it rests it does not go
    await finger.moveBy(const Offset(0, -400));
    await tester.pump(const Duration(milliseconds: 100));
    expect(top(tester), rest);
    await finger.moveBy(const Offset(0, 100));
    await tester.pump(const Duration(seconds: 1));
    await finger.moveBy(const Offset(0, 1));
    await finger.up();
    await tester.pumpAndSettle();
    expect(top(tester), rest);
  });

  testWidgets('let go past half of it, it closes', (tester) async {
    await open(tester);
    await tester.pumpAndSettle();
    await tester.timedDrag(
      find.byKey(pull),
      const Offset(0, 420),
      const Duration(seconds: 2),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(panel), findsNothing);
  });

  testWidgets('a quick flick closes it, however short', (tester) async {
    await open(tester);
    await tester.pumpAndSettle();
    await tester.fling(find.byKey(pull), const Offset(0, 90), 1500);
    await tester.pumpAndSettle();
    expect(find.byKey(panel), findsNothing);
  });

  for (final far in [40.0, 500.0]) {
    testWidgets('closed under a finger that pulls it $far on, it still goes', (
      tester,
    ) async {
      final router = await open(tester);
      await tester.pumpAndSettle();
      final finger = await tester.startGesture(
        tester.getCenter(find.byKey(pull)),
      );
      await finger.moveBy(const Offset(0, 30));
      await tester.pump(const Duration(milliseconds: 16));
      router.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await finger.moveBy(Offset(0, far));
      await tester.pump(const Duration(milliseconds: 16));
      await finger.up();
      await tester.pumpAndSettle();
      expect(find.byKey(panel), findsNothing);
      expect(find.text('the page'), findsOneWidget);
    });
  }

  testWidgets('it can be caught on its way up and sent back', (tester) async {
    await open(tester);
    await tester.pump(const Duration(milliseconds: 150));
    final at = top(tester);
    expect(at, inExclusiveRange(60, 700));
    final finger = await tester.startGesture(
      tester.getCenter(find.byKey(pull)),
    );
    await finger.moveBy(const Offset(0, 25));
    await finger.moveBy(const Offset(0, 20));
    await tester.pump();
    final held = top(tester);
    await tester.pump(const Duration(milliseconds: 300));
    // the spring let go of it
    expect(top(tester), held);
    await finger.moveBy(Offset(0, 500 - held));
    await tester.pump(const Duration(seconds: 1));
    await finger.moveBy(const Offset(0, 1));
    await finger.up();
    await tester.pumpAndSettle();
    expect(find.byKey(panel), findsNothing);
  });
}
