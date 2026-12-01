import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/card_foot.dart';
import 'package:konsou/components/count_display.dart';
import 'package:konsou/components/mal_score_line.dart';
import 'package:konsou/components/season_cap.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/library/row_labels.dart';

import '../support/pump_widget.dart';
import '../support/render_png.dart';

void main() {
  // the real fonts, so what fits is measured as the window draws it
  Future<void> pumpFoot(
    WidgetTester tester,
    CardFoot foot, {
    double width = Tokens.gridCardMinWidth,
  }) async {
    await loadAppFonts();
    await pumpWidget(tester, SizedBox(width: width, child: foot));
  }

  String spoken(WidgetTester tester) =>
      tester.getSemantics(find.byType(CountDisplay)).label;

  final year = Text('2019', key: const ValueKey('year'));
  const mal = MalScoreLine(score: 8.79);

  CardFoot grid({
    CardCount? count,
    int? season,
    double? progress,
    List<Widget> facts = const [],
  }) => CardFoot(
    stretch: true,
    countSize: Tokens.text1,
    count: count,
    season: season,
    progress: progress,
    facts: facts,
  );

  // a fact shows when it lies on the facts' one line, not wrapped onto the
  // clipped line below it
  bool showing(WidgetTester tester, Finder fact) =>
      tester.getTopLeft(fact).dy - tester.getTopLeft(find.byType(Wrap)).dy <
      MalScoreLine.heightFor(TextScaler.noScaling);

  testWidgets('it is the footer height', (tester) async {
    await pumpFoot(
      tester,
      CardFoot(count: countCard(onList: false, total: 12)),
    );
    expect(tester.getSize(find.byType(CardFoot)).height, Tokens.cardFootHeight);
  });

  testWidgets('facts at the left, the count at the right', (tester) async {
    await pumpFoot(
      tester,
      grid(
        count: countCard(onList: true, watched: 9, total: 28),
        facts: [year, mal],
      ),
      width: 240,
    );
    final foot = tester.getRect(find.byType(CardFoot));
    expect(tester.getTopLeft(find.byKey(const ValueKey('year'))).dx, foot.left);
    expect(tester.getTopRight(find.byType(CountDisplay)).dx, foot.right);
    expect(showing(tester, find.byType(MalScoreLine)), isTrue);
    expect(spoken(tester), '9 of 28 episodes');
  });

  testWidgets('the count alone spans the row', (tester) async {
    await pumpFoot(
      tester,
      grid(count: countCard(onList: true, watched: 9, total: 28)),
    );
    final foot = tester.getRect(find.byType(CardFoot));
    final count = tester.getRect(find.byType(CountDisplay));
    expect(count.left, foot.left);
    expect(count.right, foot.right);
  });

  testWidgets('with a season the cap sits at the left and the count fills '
      'the rest', (tester) async {
    await pumpFoot(
      tester,
      grid(count: countCard(onList: true, watched: 5, total: 13), season: 2),
    );
    final foot = tester.getRect(find.byType(CardFoot));
    final cap = tester.getRect(find.byType(SeasonCap));
    final count = tester.getRect(find.byType(CountDisplay));
    expect(find.text('s2'), findsOneWidget);
    expect(cap.left, foot.left);
    expect(count.left - cap.right, Tokens.space2);
    expect(count.right, foot.right);
  });

  testWidgets('a narrow row drops the year first and keeps MAL score and the '
      'count whole', (tester) async {
    await pumpFoot(
      tester,
      grid(
        count: countCard(onList: true, watched: 5, total: 13),
        season: 2,
        facts: [year, mal],
      ),
      width: Tokens.gridCardNarrowMinWidth,
    );
    expect(tester.takeException(), isNull);
    expect(showing(tester, find.byKey(const ValueKey('year'))), isFalse);
    expect(showing(tester, find.byType(MalScoreLine)), isTrue);
    expect(
      tester.getRect(find.byType(CountDisplay)).right,
      tester.getRect(find.byType(CardFoot)).right,
    );
  });

  testWidgets('the grid count is 12 and fills by progress over a base', (
    tester,
  ) async {
    await pumpFoot(
      tester,
      grid(count: countCard(onList: true, total: 1), progress: 0),
    );
    final text = tester.widget<RichText>(
      find.descendant(
        of: find.byType(CountDisplay),
        matching: find.byType(RichText),
      ),
    );
    expect(text.text.style?.fontSize ?? _firstSize(text.text), Tokens.text1);
    final base = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(CountDisplay),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    expect((base.decoration as BoxDecoration).color, Tokens.keyCapSlab);
  });

  testWidgets('not on your list: the total in episodes', (tester) async {
    await pumpFoot(
      tester,
      CardFoot(count: countCard(onList: false, total: 12)),
    );
    expect(spoken(tester), '12 ep');
  });

  testWidgets('no total from MAL reads "?"', (tester) async {
    await pumpFoot(tester, CardFoot(count: countCard(onList: true)));
    expect(spoken(tester), '0 of ? episodes');
  });

  testWidgets('long counts stay whole, never overflow', (tester) async {
    await pumpFoot(
      tester,
      CardFoot(count: countCard(onList: true, watched: 1071, total: 1100)),
      width: Tokens.gridCardMinWidth - Tokens.space5,
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.byType(CountDisplay)).right,
      lessThanOrEqualTo(tester.getRect(find.byType(CardFoot)).right),
    );
  });
}

double? _firstSize(InlineSpan span) {
  double? size;
  span.visitChildren((child) {
    if (child is TextSpan && child.text != null) {
      size = child.style?.fontSize;
      return false;
    }
    return true;
  });
  return size;
}
