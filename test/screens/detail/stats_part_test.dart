import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/status_chip.dart';
import 'package:konsou/detail/title_details.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/screens/detail/detail_band.dart';
import 'package:konsou/screens/detail/stats_part.dart';

import '../../support/pump_widget.dart';

const _details = TitleDetails(
  malId: 1,
  name: 'A Title',
  isFull: true,
  fetchedAt: 0,
  scoredBy: 950000,
  listUsers: 1100000,
  listCounts: ListCounts(
    watching: 100000,
    completed: 800000,
    onHold: 50000,
    dropped: 2000,
    planned: 148000,
  ),
);

final _ring = find.byWidgetPredicate(
  (w) => w is CustomPaint && w.painter is StatsRingPainter,
);

Future<void> _pump(
  WidgetTester tester,
  double width, {
  double textScale = 1,
  TitleDetails details = _details,
  EntryStatus? yours,
}) async {
  setWindow(tester, Size(width, 900));
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 900),
          textScaler: TextScaler.linear(textScale),
          disableAnimations: true,
        ),
        child: Align(
          alignment: Alignment.topLeft,
          child: SingleChildScrollView(
            child: StatsPart(details: details, yours: yours),
          ),
        ),
      ),
    ),
  );
}

void main() {
  test('rewatching counts as watching, off the list as none', () {
    expect(StatsPart.countedAs(EntryStatus.rewatching), EntryStatus.watching);
    expect(StatsPart.countedAs(EntryStatus.dropped), EntryStatus.dropped);
    expect(StatsPart.countedAs(null), isNull);
  });

  testWidgets('a share under one percent reads <1% in the band too', (
    tester,
  ) async {
    await _pump(
      tester,
      1600,
      details: const TitleDetails(
        malId: 1,
        name: 'A Title',
        isFull: true,
        fetchedAt: 0,
        listUsers: 100000,
        listCounts: ListCounts(
          watching: 99700,
          completed: 300,
          onHold: 0,
          dropped: 0,
          planned: 0,
        ),
      ),
    );
    expect(
      find.descendant(of: find.byType(DetailBand), matching: find.text('<1%')),
      findsOneWidget,
    );
  });

  testWidgets('the numbers sit over the ring', (tester) async {
    await _pump(tester, 1600);
    expect(
      tester.getRect(find.byType(DetailBand)).bottom,
      lessThan(tester.getRect(_ring).top),
    );
  });

  testWidgets("the ring's middle says how many share the user's status", (
    tester,
  ) async {
    await _pump(tester, 1600, yours: EntryStatus.watching);
    final middle = find.descendant(of: _ring, matching: find.byType(Text));
    expect(tester.widgetList<Text>(middle).map((t) => t.data), [
      '100,000',
      'WATCHING',
      'like you',
    ]);
    final painter =
        tester.widget<CustomPaint>(_ring).painter! as StatsRingPainter;
    expect(painter.yours, EntryStatus.watching);
    // YOU marks the Watching line, and only it
    expect(find.text('YOU'), findsOneWidget);
    expect(
      tester.getCenter(lineOf(find.text('YOU'))).dy,
      closeTo(tester.getCenter(find.text('Watching')).dy, 1),
    );
  });

  testWidgets('off the list the middle says the largest status', (
    tester,
  ) async {
    await _pump(tester, 1600);
    final middle = find.descendant(of: _ring, matching: find.byType(Text));
    expect(tester.widgetList<Text>(middle).map((t) => t.data), [
      '800,000',
      'COMPLETED',
    ]);
    expect(find.text('YOU'), findsNothing);
  });

  testWidgets('a status nobody has on MAL is not told as like you', (
    tester,
  ) async {
    await _pump(
      tester,
      1600,
      yours: EntryStatus.planned,
      details: const TitleDetails(
        malId: 1,
        name: 'A Title',
        isFull: true,
        fetchedAt: 0,
        listCounts: ListCounts(
          watching: 10,
          completed: 80,
          onHold: 5,
          dropped: 2,
          planned: 0,
        ),
      ),
    );
    expect(find.text('like you'), findsNothing);
    expect(find.text('YOU'), findsNothing);
    final middle = find.descendant(of: _ring, matching: find.byType(Text));
    expect(tester.widgetList<Text>(middle).map((t) => t.data), [
      '80',
      'COMPLETED',
    ]);
  });

  testWidgets('a title off the list marks no line', (tester) async {
    await _pump(tester, 1600, yours: null);
    expect(find.text('YOU'), findsNothing);
    expect(find.text('like you'), findsNothing);
  });

  testWidgets('each legend line carries its status chip, share and count', (
    tester,
  ) async {
    await _pump(tester, 1600);
    final legend = find.byType(Table);
    expect(
      find.descendant(of: legend, matching: find.byType(StatusChip)),
      findsNWidgets(5),
    );
    expect(
      find.descendant(of: legend, matching: find.text('73%')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: legend, matching: find.text('800,000')),
      findsOneWidget,
    );
  });

  testWidgets('on a wide page the ring and legend fill the column', (
    tester,
  ) async {
    await _pump(tester, 1600);
    final ring = tester.getRect(_ring);
    final legend = tester.getRect(find.byType(Table));
    expect(ring.left, 0);
    expect(legend.left, greaterThan(ring.right));
    expect(legend.right, 1600);
  });

  testWidgets('with less room the ring sits centred over the legend', (
    tester,
  ) async {
    await _pump(tester, 400);
    final ring = tester.getRect(_ring);
    final legend = tester.getRect(find.byType(Table));
    expect(legend.top, greaterThan(ring.bottom));
    expect(ring.center.dx, closeTo(legend.center.dx, 1));
    expect(legend.width, 400);
    expect(tester.takeException(), isNull);
  });

  testWidgets('larger text and huge counts never overflow', (tester) async {
    const huge = TitleDetails(
      malId: 1,
      name: 'A Title',
      isFull: true,
      fetchedAt: 0,
      listUsers: 340000000,
      listCounts: ListCounts(
        watching: 340000000,
        completed: 340000000,
        onHold: 340000000,
        dropped: 340000000,
        planned: 340000000,
      ),
    );
    await _pump(tester, 600, textScale: 2, details: huge);
    expect(tester.takeException(), isNull);
    await _pump(tester, 800, textScale: 1.5, yours: EntryStatus.planned);
    expect(tester.takeException(), isNull);
    // a phone's width at twice the text, with YOU on the longest word
    await _pump(tester, 360, textScale: 2, yours: EntryStatus.onHold);
    expect(tester.takeException(), isNull);
  });
}
