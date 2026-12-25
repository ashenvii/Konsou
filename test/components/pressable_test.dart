import 'dart:ui' show SemanticsAction, Tristate;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/pressable.dart';

import '../support/pump_widget.dart';
import '../support/semantics_tree.dart';

void main() {
  testWidgets('a tap calls onPressed', (tester) async {
    var taps = 0;
    await pumpWidget(
      tester,
      Pressable(
        onPressed: () => taps++,
        builder: (_, _) => const SizedBox(width: 40, height: 40),
      ),
    );
    await tester.tap(find.byType(Pressable));
    expect(taps, 1);
  });

  testWidgets('enter and space activate it when focused', (tester) async {
    var taps = 0;
    await pumpWidget(
      tester,
      Pressable(
        autofocus: true,
        onPressed: () => taps++,
        builder: (_, _) => const SizedBox(width: 40, height: 40),
      ),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(taps, 2);
  });

  testWidgets('disabled cannot take focus and reads as disabled', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpWidget(
      tester,
      Pressable(
        autofocus: true,
        onPressed: null,
        builder: (_, _) => const SizedBox(width: 40, height: 40),
      ),
    );
    await tester.pump();
    final detector = tester.widget<FocusableActionDetector>(
      find.byType(FocusableActionDetector),
    );
    expect(detector.enabled, isFalse);
    final inside = tester.element(
      find
          .descendant(
            of: find.byType(Pressable),
            matching: find.byType(SizedBox),
          )
          .first,
    );
    expect(Focus.of(inside).hasFocus, isFalse);
    expect(
      tester.getSemantics(find.byType(Pressable)),
      matchesSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
    );
    handle.dispose();
  });

  // a 40 point Pressable that the pointer comes onto from outside; gives
  // whether its builder last saw hover, and the pointer
  Future<(bool Function(), TestGesture)> hoverOnto(
    WidgetTester tester, {
    VoidCallback? onPressed,
  }) async {
    bool? hovered;
    await pumpWidget(
      tester,
      Pressable(
        onPressed: onPressed,
        builder: (_, state) {
          hovered = state.hovered;
          return const SizedBox(width: 40, height: 40);
        },
      ),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(500, 500));
    await mouse.moveTo(const Offset(20, 20));
    await tester.pump();
    return (() => hovered!, mouse);
  }

  testWidgets('a disabled pressable does not report hover', (tester) async {
    final (hovered, _) = await hoverOnto(tester);
    expect(hovered(), isFalse);
  });

  testWidgets('hover reaches the builder', (tester) async {
    final (hovered, mouse) = await hoverOnto(tester, onPressed: () {});
    expect(hovered(), isTrue);
    await mouse.moveTo(const Offset(500, 500));
    await tester.pump();
    expect(hovered(), isFalse);
  });

  group('a stepping key in a list', () {
    late List<int> steps;
    late ScrollController scroll;

    Future<Offset> pumpKey(WidgetTester tester) async {
      steps = [];
      scroll = ScrollController();
      addTearDown(scroll.dispose);
      await pumpWidget(
        tester,
        SizedBox(
          width: 200,
          height: 200,
          child: ListView.builder(
            controller: scroll,
            itemCount: 40,
            itemExtent: 60,
            itemBuilder: (_, i) => Pressable(
              onPressed: () => steps.add(1),
              onRepeat: steps.add,
              builder: (_, _) => Text('key $i'),
            ),
          ),
        ),
      );
      return tester.getCenter(find.text('key 2'));
    }

    testWidgets('a mouse steps as the button goes down', (tester) async {
      final at = await pumpKey(tester);
      final mouse = await tester.startGesture(
        at,
        kind: PointerDeviceKind.mouse,
      );
      expect(steps, [1]);
      await mouse.up();
      expect(steps, [1]);
    });

    testWidgets('a finger steps once, as it lifts', (tester) async {
      final at = await pumpKey(tester);
      final finger = await tester.startGesture(at);
      expect(steps, isEmpty);
      await finger.up();
      expect(steps, [1]);
    });

    testWidgets('a finger that swipes scrolls and steps nothing', (
      tester,
    ) async {
      final at = await pumpKey(tester);
      final finger = await tester.startGesture(at);
      for (var i = 0; i < 6; i++) {
        await finger.moveBy(const Offset(0, -10));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await finger.up();
      await tester.pumpAndSettle();
      expect(scroll.offset, greaterThan(0));
      expect(steps, isEmpty);
    });

    testWidgets('a held finger keeps stepping, and lifting adds none', (
      tester,
    ) async {
      final at = await pumpKey(tester);
      final finger = await tester.startGesture(at);
      await tester.pump(const Duration(milliseconds: 499));
      expect(steps, isEmpty);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 150));
      expect(steps, [1, 1]);
      await finger.up();
      await tester.pump(const Duration(seconds: 2));
      expect(steps, [1, 1]);
    });
  });

  for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
    testWidgets('a key that goes off under a held ${kind.name} is up again '
        'when it comes back', (tester) async {
      var left = 1;
      var pressed = false;
      late StateSetter redraw;
      await pumpWidget(
        tester,
        StatefulBuilder(
          builder: (context, setState) {
            redraw = setState;
            return Pressable(
              onPressed: left > 0 ? () {} : null,
              onRepeat: left > 0 ? (_) => setState(() => left--) : null,
              builder: (_, state) {
                pressed = state.pressed;
                return const SizedBox(width: 40, height: 40);
              },
            );
          },
        ),
      );
      final hold = await tester.startGesture(const Offset(20, 20), kind: kind);
      // the mouse steps at once, a finger once it holds
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      expect(left, 0);
      await hold.up();
      redraw(() => left = 1);
      await tester.pump();
      expect(pressed, isFalse);
    });
  }

  testWidgets('a key that steps while held is one node, its name with the '
      'focus and the tap', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await pumpWidget(
      tester,
      Pressable(
        label: 'More',
        autofocus: true,
        onPressed: () => taps++,
        onRepeat: (_) {},
        builder: (_, _) => const SizedBox(width: 40, height: 40),
      ),
    );
    await tester.pump();
    final node = listNodes(tester).singleWhere((n) => n.label == 'More');
    expect(node.childrenCount, 0);
    expect(node.flagsCollection.isFocused, Tristate.isTrue);
    node.owner!.performAction(node.id, SemanticsAction.tap);
    expect(taps, 1);
    handle.dispose();
  });
}
