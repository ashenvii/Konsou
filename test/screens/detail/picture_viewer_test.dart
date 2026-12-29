import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/components/pressable.dart';
import 'package:konsou/components/touch_target.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/screens/detail/picture_viewer.dart';
import 'package:konsou/screens/detail/title_picture.dart';

import '../../support/pump_widget.dart';

void main() {
  tearDown(() => TouchTarget.debugForce = null);

  Future<List<String>> open(
    WidgetTester tester, {
    int start = 0,
    bool touch = true,
  }) async {
    TouchTarget.debugForce = touch;
    final closed = <String>[];
    await pumpWidget(
      tester,
      ProviderScope(
        overrides: [coverStoreProvider.overrideWithValue(null)],
        child: SizedBox(
          width: 360,
          height: 700,
          child: PictureViewer(
            malId: 1,
            pictures: const ['a', 'b', 'c', 'd'],
            start: start,
            onClose: () => closed.add('closed'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return closed;
  }

  double leftOf(WidgetTester tester, String url) => tester
      .getCenter(
        find.byWidgetPredicate((w) => w is TitlePicture && w.url == url),
      )
      .dx;

  Finder arrow(String label) =>
      find.byWidgetPredicate((w) => w is Pressable && w.label == label);

  final viewer = find.byType(PictureViewer);

  testWidgets('a picture follows the finger, and a swipe turns one', (
    tester,
  ) async {
    final closed = await open(tester);
    final middle = leftOf(tester, 'a');
    final finger = await tester.startGesture(tester.getCenter(viewer));
    await finger.moveBy(const Offset(-30, 0));
    await finger.moveBy(const Offset(-60, 0));
    await tester.pump();
    expect(leftOf(tester, 'a'), lessThan(middle - 50));
    expect(find.text('1 / 4'), findsOneWidget);
    await finger.up();
    await tester.pumpAndSettle();
    // let go at a stand before half way, it goes back
    expect(leftOf(tester, 'a'), closeTo(middle, 0.5));

    // however hard, one at a time
    await tester.fling(viewer, const Offset(-150, 0), 6000);
    await tester.pumpAndSettle();
    expect(find.text('2 / 4'), findsOneWidget);
    expect(leftOf(tester, 'b'), closeTo(middle, 0.5));
    await tester.fling(viewer, const Offset(80, 0), 800);
    await tester.pumpAndSettle();
    expect(find.text('1 / 4'), findsOneWidget);
    expect(closed, isEmpty);

    await tester.tapAt(tester.getCenter(viewer));
    expect(closed, ['closed']);
  });

  testWidgets('a swipe past the last one comes back to it', (tester) async {
    await open(tester, start: 3);
    final middle = leftOf(tester, 'd');
    final finger = await tester.startGesture(tester.getCenter(viewer));
    await finger.moveBy(const Offset(-30, 0));
    for (var i = 0; i < 10; i++) {
      await finger.moveBy(const Offset(-10, 0));
    }
    await tester.pump();
    // it gives a little
    expect(leftOf(tester, 'd'), inExclusiveRange(middle - 99, middle - 5));
    await finger.up();
    await tester.pumpAndSettle();
    await tester.fling(viewer, const Offset(-150, 0), 2000);
    await tester.pumpAndSettle();
    expect(find.text('4 / 4'), findsOneWidget);
    expect(leftOf(tester, 'd'), closeTo(middle, 0.5));
  });

  testWidgets('quick presses of an arrow key add up, and go on from a swipe', (
    tester,
  ) async {
    await open(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump(const Duration(milliseconds: 20));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('3 / 4'), findsOneWidget);

    await tester.fling(viewer, const Offset(-150, 0), 2000);
    await tester.pumpAndSettle();
    expect(find.text('4 / 4'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('1 / 4'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(find.text('4 / 4'), findsOneWidget);
  });

  testWidgets('on a phone the picture has the width, with no arrows', (
    tester,
  ) async {
    await open(tester);
    expect(arrow('Later picture'), findsNothing);
    expect(arrow('Earlier picture'), findsNothing);
    expect(
      tester.widget<TitlePicture>(find.byType(TitlePicture).first).width,
      360 - 2 * Tokens.space5,
    );
    await open(tester, touch: false);
    expect(arrow('Later picture'), findsOneWidget);
    expect(arrow('Earlier picture'), findsOneWidget);
  });

  testWidgets('a screen reader hears which picture it is and turns them', (
    tester,
  ) async {
    final reader = tester.ensureSemantics();
    await open(tester, start: 2);
    final pictures = find.bySemanticsLabel('Picture');
    Future<void> act(SemanticsAction action) async {
      final node = tester.getSemantics(pictures);
      node.owner!.performAction(node.id, action);
      await tester.pumpAndSettle();
    }

    expect(
      tester.getSemantics(pictures),
      matchesSemantics(
        label: 'Picture',
        value: '3 of 4',
        increasedValue: '4 of 4',
        decreasedValue: '2 of 4',
        hasIncreaseAction: true,
        hasDecreaseAction: true,
      ),
    );
    await act(SemanticsAction.increase);
    // the last one has none after it
    expect(
      tester.getSemantics(pictures),
      matchesSemantics(
        label: 'Picture',
        value: '4 of 4',
        decreasedValue: '3 of 4',
        hasDecreaseAction: true,
      ),
    );
    await act(SemanticsAction.decrease);
    expect(tester.getSemantics(pictures).value, '3 of 4');
    reader.dispose();
  });

  testWidgets('a mouse does not drag them', (tester) async {
    await open(tester, touch: false);
    await tester.fling(viewer, const Offset(-150, 0), 2000);
    await tester.pumpAndSettle();
    expect(find.text('1 / 4'), findsOneWidget);
  });
}
