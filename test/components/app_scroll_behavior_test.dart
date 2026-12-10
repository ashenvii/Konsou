import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/app_scroll_behavior.dart';
import 'package:konsou/components/smooth_scroll.dart';
import 'package:konsou/design/tokens.dart';

void main() {
  Future<void> pumpList(WidgetTester tester) => tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: const MediaQueryData(size: Size(400, 300)),
        child: ScrollConfiguration(
          behavior: const AppScrollBehavior(),
          child: ListView(
            children: [
              for (var i = 0; i < 50; i++)
                SizedBox(height: 40, child: Text('$i')),
            ],
          ),
        ),
      ),
    ),
  );

  testWidgets('a desktop list has exactly one scrollbar, the teal one', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      await pumpList(tester);
      final bars = tester.widgetList<RawScrollbar>(find.byType(RawScrollbar));
      expect(bars, hasLength(1));
      expect(bars.single.thumbColor, Tokens.inkMuted);
      expect(bars.single.thumbVisibility, isTrue);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('a phone list has no scrollbar', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    try {
      await pumpList(tester);
      expect(find.byType(RawScrollbar), findsNothing);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('a phone list bounces past its ends, android too', (
    tester,
  ) async {
    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      debugDefaultTargetPlatformOverride = platform;
      try {
        await pumpList(tester);
        final position = tester.state<ScrollableState>(find.byType(Scrollable));
        expect(
          position.position.physics.toString(),
          contains('BouncingScrollPhysics'),
        );
        await tester.drag(find.byType(ListView), const Offset(0, 100));
        await tester.pump();
        expect(position.position.pixels, lessThan(0), reason: '$platform');
        await tester.pumpAndSettle();
        expect(position.position.pixels, 0);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    }
  });

  testWidgets('a desktop list that glides stretches past its end under the '
      'wheel, and a list inside another takes the push first', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    final outer = SmoothScrollController();
    final inner = SmoothScrollController();
    addTearDown(outer.dispose);
    addTearDown(inner.dispose);
    try {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(size: Size(400, 300)),
            child: ScrollConfiguration(
              behavior: const AppScrollBehavior(),
              child: ListView(
                controller: outer,
                children: [
                  SizedBox(
                    height: 200,
                    child: ListView(
                      controller: inner,
                      children: [
                        for (var i = 0; i < 20; i++)
                          SizedBox(height: 40, child: Text('$i')),
                      ],
                    ),
                  ),
                  for (var i = 0; i < 20; i++)
                    SizedBox(height: 40, child: Text('$i')),
                ],
              ),
            ),
          ),
        ),
      );
      expect(
        outer.position.physics.toString(),
        contains('BouncingScrollPhysics'),
      );
      final pointer = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(pointer.hover(const Offset(100, 100)));
      await tester.sendEventToBinding(pointer.scroll(const Offset(0, -100)));
      var innerPast = 0.0;
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        innerPast = math.min(innerPast, inner.offset);
        expect(outer.offset, 0);
      }
      expect(innerPast, lessThan(0));
      await tester.pumpAndSettle();
      expect(inner.offset, 0);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
