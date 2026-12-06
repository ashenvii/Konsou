import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/pressable.dart';
import 'package:konsou/components/smooth_scroll.dart';

void main() {
  late SmoothScrollController controller;

  Future<void> pumpList(
    WidgetTester tester, {
    bool still = false,
    double nudge = 0,
  }) async {
    controller = SmoothScrollController(edgeNudge: nudge);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData(disableAnimations: still),
          child: Listener(
            onPointerSignal: controller.onWheel,
            child: ListView.builder(
              controller: controller,
              physics: nudge > 0 ? const BouncingScrollPhysics() : null,
              itemExtent: 50,
              itemCount: 200,
              itemBuilder: (context, index) => Text('$index'),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> wheel(WidgetTester tester, double dy) async {
    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(pointer.hover(const Offset(100, 100)));
    await tester.sendEventToBinding(pointer.scroll(Offset(0, dy)));
  }

  testWidgets('a wheel notch glides there instead of jumping', (tester) async {
    await pumpList(tester);
    await wheel(tester, 200);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(controller.offset, inInclusiveRange(1, 199));
    await tester.pumpAndSettle();
    expect(controller.offset, 200);
  });

  testWidgets('notches during a glide add up', (tester) async {
    await pumpList(tester);
    await wheel(tester, 200);
    await tester.pump(const Duration(milliseconds: 50));
    await wheel(tester, 200);
    await tester.pump();
    await tester.pumpAndSettle();
    expect(controller.offset, 400);
  });

  testWidgets('a notch mid-glide keeps the speed instead of restarting', (
    tester,
  ) async {
    await pumpList(tester);
    await wheel(tester, 200);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final before = controller.offset;
    await wheel(tester, 200);
    await tester.pump(const Duration(milliseconds: 16));
    // still moving forward, never pulled back or stopped by the new notch
    expect(controller.offset, greaterThan(before));
    await tester.pumpAndSettle();
    expect(controller.offset, 400);
  });

  testWidgets('a drag stops the glide', (tester) async {
    await pumpList(tester);
    await wheel(tester, 400);
    await tester.pump(const Duration(milliseconds: 16));
    controller.jumpTo(100);
    await tester.pumpAndSettle();
    expect(controller.offset, 100);
  });

  testWidgets('a click during the glide is a click on the row', (tester) async {
    var tapped = 0;
    controller = SmoothScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ListView.builder(
          controller: controller,
          itemExtent: 50,
          itemCount: 200,
          itemBuilder: (context, index) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => tapped++,
            child: Text('$index'),
          ),
        ),
      ),
    );
    await wheel(tester, 400);
    await tester.pump(const Duration(milliseconds: 16));
    expect(controller.position.activity?.shouldIgnorePointer, isFalse);
    await tester.tapAt(const Offset(100, 100));
    await tester.pump();
    expect(tapped, 1);
    // pressing down holds the glide where it is, as it does any scroll
    final held = controller.offset;
    await tester.pumpAndSettle();
    expect(controller.offset, held);
  });

  testWidgets('a long spin is not cut short', (tester) async {
    await pumpList(tester);
    // one notch every 50 ms for 5 s
    for (var i = 0; i < 100; i++) {
      await wheel(tester, 20);
      await tester.pump(const Duration(milliseconds: 50));
    }
    final spinning = controller.offset;
    expect(spinning, lessThan(100 * 20));
    await tester.pumpAndSettle();
    expect(controller.offset, 100 * 20);
    expect(spinning, greaterThan(100 * 20 * 0.8));
  });

  testWidgets('every glide lands and the list takes clicks after it', (
    tester,
  ) async {
    // the notches of a real wheel run, which once left the glide two pixels
    // short of its stop for good, ignoring every click
    for (final ratio in [1.0, 1.25, 1.5]) {
      var tapped = 0;
      controller = SmoothScrollController();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: MediaQueryData(devicePixelRatio: ratio),
            child: ListView.builder(
              controller: controller,
              itemExtent: 50,
              itemCount: 400,
              itemBuilder: (context, index) => GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => tapped++,
                child: Text('$index'),
              ),
            ),
          ),
        ),
      );
      for (final dy in [60.0, 60.0, 120.0, -60.0, 60.0, 180.0]) {
        await wheel(tester, dy);
        for (var f = 0; f < 3; f++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
      }
      for (var f = 0; f < 200; f++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final position = controller.position;
      expect(
        position.activity?.shouldIgnorePointer,
        isFalse,
        reason: 'still gliding at $ratio, at ${position.pixels}',
      );
      expect(position.pixels, closeTo(420, 1 / ratio));
      expect((position.pixels * ratio) % 1, closeTo(0, 1e-6));
      await tester.tapAt(const Offset(100, 100));
      expect(tapped, 1, reason: 'a click after the glide at $ratio');
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    }
  });

  testWidgets('a notch glides over 0.2 s, then lands', (tester) async {
    await pumpList(tester);
    await wheel(tester, 100);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // halfway through the ease-in-out, about halfway there
    expect(controller.offset, inInclusiveRange(30, 70));
    await tester.pump(const Duration(milliseconds: 110));
    expect(controller.offset, 100);
    expect(controller.position.activity?.isScrolling, isFalse);
  });

  testWidgets('hover holds still while a glide runs, then lights the row '
      'under the pointer', (tester) async {
    controller = SmoothScrollController();
    addTearDown(controller.dispose);
    final hovered = <int>{};
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ListView.builder(
          controller: controller,
          itemExtent: 50,
          itemCount: 200,
          itemBuilder: (context, index) => Pressable(
            onPressed: () {},
            builder: (context, state) {
              if (state.hovered) {
                hovered.add(index);
              } else {
                hovered.remove(index);
              }
              return Text('$index');
            },
          ),
        ),
      ),
    );
    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(pointer.hover(const Offset(100, 125)));
    await tester.pump();
    expect(hovered, {2});
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, 300)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(hovered, isEmpty);
    for (var f = 0; controller.position.activity!.isScrolling; f++) {
      expect(hovered, isEmpty, reason: 'frame $f of the glide');
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pumpAndSettle();
    expect(controller.offset, 300);
    expect(hovered, {8});
  });

  testWidgets("a frame that comes early still moves a whole frame's step", (
    tester,
  ) async {
    await pumpList(tester);
    await wheel(tester, 400);
    await tester.pump();
    final steps = <double>[];
    var last = controller.offset;
    // frames 16.7 ms apart, but one comes 5 ms after the last
    for (final ms in [17, 17, 17, 5, 17, 17]) {
      await tester.pump(Duration(milliseconds: ms));
      steps.add(controller.offset - last);
      last = controller.offset;
    }
    // the early frame moves at least as far as the frame before it
    expect(steps[3], greaterThanOrEqualTo(steps[2] * 0.8));
  });

  testWidgets('a page whose end is off a whole pixel glides back up from it', (
    tester,
  ) async {
    // 1287.3 at 1.5 is 1930.95 device pixels: the first frame away from the
    // end rounded past it, and every glide up stopped where it began
    controller = SmoothScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(devicePixelRatio: 1.5),
          child: CustomScrollView(
            controller: controller,
            slivers: const [
              SliverToBoxAdapter(child: SizedBox(height: 1887.3)),
            ],
          ),
        ),
      ),
    );
    final end = controller.position.maxScrollExtent;
    expect((end * 1.5) % 1, isNot(closeTo(0, 1e-6)));
    controller.jumpTo(end);
    await tester.pump();
    await wheel(tester, -100);
    await tester.pumpAndSettle();
    expect(controller.offset, closeTo(end - 100, 1));
  });

  testWidgets('it jumps when the system turns animations off', (tester) async {
    await pumpList(tester, still: true);
    await wheel(tester, 200);
    await tester.pump();
    expect(controller.offset, 200);
  });

  testWidgets('a wheel push at the top moves past it and settles back', (
    tester,
  ) async {
    await pumpList(tester, nudge: 18);
    await wheel(tester, -100);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(controller.offset, lessThan(0));
    expect(controller.offset, greaterThanOrEqualTo(-18));
    await tester.pumpAndSettle();
    expect(controller.offset, 0);
  });

  testWidgets('a wheel push at the bottom moves past it and settles back', (
    tester,
  ) async {
    await pumpList(tester, nudge: 18);
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pump();
    final end = controller.offset;
    await wheel(tester, 100);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(controller.offset, greaterThan(end));
    await tester.pumpAndSettle();
    expect(controller.offset, end);
  });

  testWidgets('with no nudge the end is a wall', (tester) async {
    await pumpList(tester);
    await wheel(tester, -100);
    await tester.pump(const Duration(milliseconds: 16));
    expect(controller.offset, 0);
  });
}
