import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/presence.dart';

void main() {
  Widget host({required bool visible, VoidCallback? gone}) => Directionality(
    textDirection: TextDirection.ltr,
    child: Presence(
      visible: visible,
      onGone: gone,
      child: const SizedBox(key: Key('box'), width: 10, height: 10),
    ),
  );

  double opacity(WidgetTester tester) =>
      tester.widget<FadeTransition>(find.byType(FadeTransition)).opacity.value;

  testWidgets('fades in over 120 ms', (tester) async {
    await tester.pumpWidget(host(visible: true));
    expect(opacity(tester), 0);
    await tester.pump(const Duration(milliseconds: 60));
    expect(opacity(tester), inExclusiveRange(0, 1));
    await tester.pump(const Duration(milliseconds: 61));
    expect(opacity(tester), 1);
  });

  testWidgets('goes out in 80 ms, then is gone', (tester) async {
    var gone = 0;
    await tester.pumpWidget(host(visible: true, gone: () => gone++));
    await tester.pumpAndSettle();
    await tester.pumpWidget(host(visible: false, gone: () => gone++));
    await tester.pump(const Duration(milliseconds: 40));
    expect(find.byKey(const Key('box')), findsOneWidget);
    expect(opacity(tester), inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('box')), findsNothing);
    expect(gone, 1);
  });

  testWidgets('reduced motion is instant', (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: host(visible: true),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('box')), findsOneWidget);
  });

  testWidgets('startShown is in at once, and still fades out', (tester) async {
    Widget presence({required bool visible}) => Directionality(
      textDirection: TextDirection.ltr,
      child: Presence(
        visible: visible,
        startShown: true,
        child: const Text('in'),
      ),
    );
    await tester.pumpWidget(presence(visible: true));
    final fade = tester.widget<FadeTransition>(find.byType(FadeTransition));
    expect(fade.opacity.value, 1);
    await tester.pumpWidget(presence(visible: false));
    await tester.pump(const Duration(milliseconds: 40));
    expect(
      tester.widget<FadeTransition>(find.byType(FadeTransition)).opacity.value,
      inExclusiveRange(0, 1),
    );
  });

  group('spring', () {
    Widget spring({required bool visible, VoidCallback? gone}) =>
        Directionality(
          textDirection: TextDirection.ltr,
          child: Presence(
            visible: visible,
            spring: true,
            onGone: gone,
            child: Builder(
              builder: (context) => Text(
                key: const Key('box'),
                Presence.shownOf(context)!.value.toStringAsFixed(3),
              ),
            ),
          ),
        );

    double shown(WidgetTester tester) =>
        Presence.shownOf(tester.element(find.byKey(const Key('box'))))!.value;

    testWidgets('springs to 1 with no fade of its own', (tester) async {
      await tester.pumpWidget(spring(visible: true));
      expect(find.byType(FadeTransition), findsNothing);
      await tester.pump(const Duration(milliseconds: 50));
      expect(shown(tester), inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(shown(tester), moreOrLessEquals(1, epsilon: 0.01));
    });

    testWidgets('springs back to 0, then is gone once', (tester) async {
      var gone = 0;
      await tester.pumpWidget(spring(visible: true, gone: () => gone++));
      await tester.pumpAndSettle();
      await tester.pumpWidget(spring(visible: false, gone: () => gone++));
      await tester.pump(const Duration(milliseconds: 30));
      expect(shown(tester), inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('box')), findsNothing);
      expect(gone, 1);
    });

    testWidgets('a close halfway in turns back from where it is', (
      tester,
    ) async {
      await tester.pumpWidget(spring(visible: true));
      await tester.pump(const Duration(milliseconds: 40));
      final before = shown(tester);
      await tester.pumpWidget(spring(visible: false));
      await tester.pump(const Duration(milliseconds: 1));
      expect(shown(tester), moreOrLessEquals(before, epsilon: 0.05));
    });

    testWidgets('reduced motion jumps both ways', (tester) async {
      var gone = 0;
      Widget host(bool visible) => MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: spring(visible: visible, gone: () => gone++),
      );
      await tester.pumpWidget(host(true));
      expect(shown(tester), 1);
      await tester.pumpWidget(host(false));
      await tester.pump();
      expect(find.byKey(const Key('box')), findsNothing);
      expect(gone, 1);
    });
  });
}
