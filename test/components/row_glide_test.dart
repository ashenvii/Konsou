import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/row_glide.dart';
import 'package:konsou/design/timings.dart';
import 'package:konsou/design/tokens.dart';

void main() {
  final lit = ValueNotifier<int?>(null);

  // three rows of 40; [resting] is the row the highlight rests on
  Widget list({bool scoped = true, int? resting, double inset = 0}) {
    final rows = ValueListenableBuilder<int?>(
      valueListenable: lit,
      builder: (context, on, _) => Column(
        children: [
          for (var i = 0; i < 3; i++)
            RowGlide(
              on: on == i,
              rests: i == resting,
              child: const SizedBox(height: 40, width: 200),
            ),
        ],
      ),
    );
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: Alignment.topLeft,
        child: scoped ? RowGlideScope(inset: inset, child: rows) : rows,
      ),
    );
  }

  Finder wash() => find.byWidgetPredicate(
    (widget) =>
        widget is DecoratedBox &&
        widget.decoration is BoxDecoration &&
        (widget.decoration as BoxDecoration).color ==
            Tokens.ink.withValues(alpha: Tokens.flatHoverAlpha),
  );

  // lights [row], or none, and lets the wash settle
  Future<void> light(WidgetTester tester, int? row) async {
    lit.value = row;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  // the same from a row already lit: the glide starts a frame later
  Future<void> glide(WidgetTester tester, int? row) async {
    lit.value = row;
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  double opacity(WidgetTester tester) =>
      tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity;

  setUp(() => lit.value = null);

  testWidgets('one highlight lights the row the pointer is on', (tester) async {
    await tester.pumpWidget(list());
    expect(wash(), findsNothing);
    await light(tester, 1);
    expect(wash(), findsOneWidget);
    expect(tester.getTopLeft(wash()).dy, 40);
    expect(tester.getTopLeft(wash()).dx, 0);
    expect(tester.getSize(wash()), const Size(200, 40));
  });

  testWidgets('it stands in from a floating panel\'s edge, and goes past words '
      'at the page\'s own', (tester) async {
    for (final inset in [RowGlideScope.panelInset, RowGlideScope.pageInset]) {
      await tester.pumpWidget(
        Center(
          child: SizedBox(width: 200, child: list(inset: inset)),
        ),
      );
      await light(tester, 1);
      final row = tester.getRect(find.byType(RowGlide).at(1));
      final lit = tester.getRect(wash());
      expect(lit.left, row.left + inset);
      expect(lit.right, row.right - inset);
      await light(tester, null);
    }
  });

  testWidgets('moving to the next row glides, and never goes dark', (
    tester,
  ) async {
    await tester.pumpWidget(list());
    await light(tester, 0);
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
    await light(tester, 0);
    lit.value = null;
    await tester.pump();
    await tester.pump(Timings.rowGlideHold ~/ 2);
    await glide(tester, 2);
    expect(wash(), findsOneWidget);
    expect(tester.getTopLeft(wash()).dy, 80);
    expect(opacity(tester), 1);
  });

  testWidgets('it fades once the pointer has left the list', (tester) async {
    await tester.pumpWidget(list());
    await light(tester, 0);
    lit.value = null;
    await tester.pump();
    await tester.pump(Timings.rowGlideHold * 2);
    await tester.pump(const Duration(milliseconds: 300));
    expect(opacity(tester), 0);
  });

  testWidgets('a row with no scope washes itself', (tester) async {
    await tester.pumpWidget(list(scoped: false));
    await light(tester, 1);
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
    await light(tester, 1);
    expect(tester.getTopLeft(wash()).dy, 40);
    controller.jumpTo(10);
    await tester.pump();
    expect(tester.getTopLeft(wash()).dy, 30);
  });

  group('a row that rests', () {
    // row 1 is the current one: the highlight sits on it until a hover takes
    // it, and goes back to it after (DECISIONS "Row hover")
    Widget resting() => list(resting: 1);

    testWidgets('the highlight is on it with no hover', (tester) async {
      await tester.pumpWidget(resting());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(wash(), findsOneWidget);
      expect(tester.getTopLeft(wash()).dy, 40);
      expect(opacity(tester), 1);
    });

    testWidgets('a hover carries it away and it comes back', (tester) async {
      await tester.pumpWidget(resting());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await glide(tester, 2);
      expect(wash(), findsOneWidget);
      expect(tester.getTopLeft(wash()).dy, 80);
      lit.value = null;
      await tester.pump();
      await tester.pump(Timings.rowGlideHold * 2);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(wash(), findsOneWidget);
      expect(tester.getTopLeft(wash()).dy, 40);
      expect(opacity(tester), 1);
    });

    testWidgets('a gap between two rows does not send it home', (tester) async {
      await tester.pumpWidget(resting());
      await light(tester, 2);
      lit.value = null;
      await tester.pump();
      await tester.pump(Timings.rowGlideHold ~/ 2);
      await glide(tester, 0);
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
