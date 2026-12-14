import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/row_glide.dart';
import 'package:konsou/design/timings.dart';
import 'package:konsou/design/tokens.dart';

void main() {
  final lit = ValueNotifier<int?>(null);

  Widget list({bool scoped = true}) {
    final rows = ValueListenableBuilder<int?>(
      valueListenable: lit,
      builder: (context, on, _) => Column(
        children: [
          for (var i = 0; i < 3; i++)
            RowGlide(
              on: on == i,
              child: const SizedBox(height: 40, width: 200),
            ),
        ],
      ),
    );
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: Alignment.topLeft,
        child: scoped ? RowGlideScope(child: rows) : rows,
      ),
    );
  }

  Finder wash() => find.byWidgetPredicate(
    (widget) =>
        widget is DecoratedBox &&
        widget.decoration is BoxDecoration &&
        (widget.decoration as BoxDecoration).color == Tokens.popWash,
  );

  setUp(() => lit.value = null);

  testWidgets('one highlight lights the row the pointer is on', (tester) async {
    await tester.pumpWidget(list());
    expect(wash(), findsNothing);
    lit.value = 1;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(wash(), findsOneWidget);
    expect(tester.getTopLeft(wash()).dy, 40);
    expect(tester.getTopLeft(wash()).dx, Tokens.space2);
    expect(tester.getSize(wash()).height, 40);
  });

  testWidgets('moving to the next row glides, and never goes dark', (
    tester,
  ) async {
    await tester.pumpWidget(list());
    lit.value = 0;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    lit.value = 1;
    await tester.pump();
    // the glide starts on the next frame
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    // part way: still one highlight, between the two rows
    expect(wash(), findsOneWidget);
    final y = tester.getTopLeft(wash()).dy;
    expect(y, greaterThan(0));
    expect(y, lessThan(40));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.getTopLeft(wash()).dy, 40);
  });

  testWidgets('a gap between two rows does not turn it off', (tester) async {
    await tester.pumpWidget(list());
    lit.value = 0;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    lit.value = null;
    await tester.pump();
    await tester.pump(Timings.rowGlideHold ~/ 2);
    lit.value = 2;
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(wash(), findsOneWidget);
    expect(tester.getTopLeft(wash()).dy, 80);
    final opacity = tester.widget<AnimatedOpacity>(
      find.byType(AnimatedOpacity),
    );
    expect(opacity.opacity, 1);
  });

  testWidgets('it fades once the pointer has left the list', (tester) async {
    await tester.pumpWidget(list());
    lit.value = 0;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    lit.value = null;
    await tester.pump();
    await tester.pump(Timings.rowGlideHold * 2);
    await tester.pump(const Duration(milliseconds: 300));
    final opacity = tester.widget<AnimatedOpacity>(
      find.byType(AnimatedOpacity),
    );
    expect(opacity.opacity, 0);
  });

  testWidgets('a row with no scope washes itself', (tester) async {
    await tester.pumpWidget(list(scoped: false));
    lit.value = 1;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(wash(), findsOneWidget);
  });

  testWidgets('a row under RowGlideOff washes itself inside a scope', (
    tester,
  ) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RowGlideScope(
          child: const RowGlideOff(
            child: RowGlide(on: true, child: SizedBox(height: 40, width: 200)),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(AnimatedOpacity), findsNothing);
    expect(wash(), findsOneWidget);
  });

  testWidgets('it rides its row while the list scrolls', (tester) async {
    final controller = ScrollController();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox(
          height: 100,
          child: RowGlideScope(
            child: SingleChildScrollView(
              controller: controller,
              child: ValueListenableBuilder<int?>(
                valueListenable: lit,
                builder: (context, on, _) => Column(
                  children: [
                    for (var i = 0; i < 6; i++)
                      RowGlide(
                        on: on == i,
                        child: const SizedBox(height: 40, width: 200),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    lit.value = 1;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.getTopLeft(wash()).dy, 40);
    controller.jumpTo(10);
    await tester.pump();
    expect(tester.getTopLeft(wash()).dy, 30);
  });

  group('a row that rests', () {
    // row 1 is the current one: the highlight sits on it until a hover takes
    // it, and goes back to it after (DECISIONS "Row hover")
    Widget resting() => Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: Alignment.topLeft,
        child: RowGlideScope(
          child: ValueListenableBuilder<int?>(
            valueListenable: lit,
            builder: (context, on, _) => Column(
              children: [
                for (var i = 0; i < 3; i++)
                  RowGlide(
                    on: on == i,
                    rests: i == 1,
                    child: const SizedBox(height: 40, width: 200),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    testWidgets('the highlight is on it with no hover', (tester) async {
      await tester.pumpWidget(resting());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(wash(), findsOneWidget);
      expect(tester.getTopLeft(wash()).dy, 40);
      expect(
        tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
        1,
      );
    });

    testWidgets('a hover carries it away and it comes back', (tester) async {
      await tester.pumpWidget(resting());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      lit.value = 2;
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(wash(), findsOneWidget);
      expect(tester.getTopLeft(wash()).dy, 80);
      lit.value = null;
      await tester.pump();
      await tester.pump(Timings.rowGlideHold * 2);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(wash(), findsOneWidget);
      expect(tester.getTopLeft(wash()).dy, 40);
      expect(
        tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
        1,
      );
    });

    testWidgets('a gap between two rows does not send it home', (tester) async {
      await tester.pumpWidget(resting());
      lit.value = 2;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      lit.value = null;
      await tester.pump();
      await tester.pump(Timings.rowGlideHold ~/ 2);
      lit.value = 0;
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.getTopLeft(wash()).dy, 0);
    });

    testWidgets('with no scope it washes itself', (tester) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: RowGlide(
            on: false,
            rests: true,
            child: SizedBox(height: 40, width: 200),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(wash(), findsOneWidget);
    });
  });
}
