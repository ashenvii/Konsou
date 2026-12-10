import 'dart:math' as math;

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
    bool bounces = false,
  }) async {
    controller = SmoothScrollController();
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
              physics: bounces
                  ? const BouncingScrollPhysics()
                  : const ClampingScrollPhysics(),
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

  Future<List<double>> frames(WidgetTester tester, int count) async {
    final places = <double>[];
    for (var i = 0; i < count; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      places.add(controller.offset);
    }
    return places;
  }

  testWidgets('a wheel push at the top eases past it and settles back', (
    tester,
  ) async {
    await pumpList(tester, bounces: true);
    await wheel(tester, -100);
    final places = await frames(tester, 8);
    final deepest = places.reduce(math.min);
    expect(deepest, lessThan(-5));
    // it eases out, never jumping to the far point in one frame
    expect(places.first, greaterThan(deepest));
    await tester.pumpAndSettle();
    expect(controller.offset, 0);
  });

  testWidgets('a wheel push at the bottom eases past it and settles back', (
    tester,
  ) async {
    await pumpList(tester, bounces: true);
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pump();
    final end = controller.offset;
    await wheel(tester, 100);
    final places = await frames(tester, 8);
    expect(places.reduce(math.max), greaterThan(end + 5));
    await tester.pumpAndSettle();
    expect(controller.offset, end);
  });

  testWidgets('a notch while it bounces pushes further, never back', (
    tester,
  ) async {
    // the old nudge snapped back to the end on the second notch
    await pumpList(tester, bounces: true);
    await wheel(tester, -100);
    final first = await frames(tester, 4);
    await wheel(tester, -100);
    final second = await frames(tester, 6);
    expect(second.first, lessThan(first.last + 0.01));
    expect(second.reduce(math.min), lessThan(first.reduce(math.min)));
    await tester.pumpAndSettle();
    // a notch on a bounce still going out adds to its speed, as a second
    // finger push would
    await wheel(tester, -100);
    await tester.pump(const Duration(milliseconds: 16));
    final going = controller.position.activity!.velocity;
    expect(going, lessThan(0));
    await wheel(tester, -100);
    expect(controller.position.activity!.velocity, lessThan(going));
    expect(controller.offset, 0);
  });

  testWidgets('a glide that runs into an end carries on past it', (
    tester,
  ) async {
    await pumpList(tester, bounces: true);
    controller.jumpTo(150);
    await tester.pump();
    await wheel(tester, -100);
    await tester.pump(const Duration(milliseconds: 48));
    await wheel(tester, -100);
    final places = await frames(tester, 40);
    final crossing = places.indexWhere((place) => place < 0);
    expect(crossing, greaterThan(0));
    // thrown past the end by its speed, never past a tenth of the list, and
    // back at it within half a second
    expect(places.reduce(math.min), inInclusiveRange(-60, -30));
    expect(places[crossing + 30], 0);
    expect(places.reduce(math.min), lessThan(-5));
    await tester.pumpAndSettle();
    expect(controller.offset, 0);
  });

  testWidgets('a glide away from past an end leaves from there, no jump', (
    tester,
  ) async {
    await pumpList(tester, bounces: true);
    await wheel(tester, -100);
    final past = (await frames(tester, 4)).last;
    expect(past, lessThan(0));
    await wheel(tester, 100);
    final places = await frames(tester, 2);
    // the first frame moves on from where it was, not to the end at once
    expect(places.first, lessThan(past + 30));
    await tester.pumpAndSettle();
    // a notch moves the list its step from where it was
    expect(controller.offset, closeTo(past + 100, 1));
  });

  testWidgets('without bounce the end is a wall', (tester) async {
    await pumpList(tester);
    await wheel(tester, -100);
    await tester.pump(const Duration(milliseconds: 16));
    expect(controller.offset, 0);
  });
}
