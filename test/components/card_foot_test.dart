import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/card_foot.dart';
import 'package:konsou/components/count_display.dart';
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

  testWidgets('it is the footer height', (tester) async {
    await pumpFoot(
      tester,
      CardFoot(count: countCard(onList: false, total: 12)),
    );
    expect(tester.getSize(find.byType(CardFoot)).height, Tokens.cardFootHeight);
  });

  testWidgets('the count is at the right', (tester) async {
    await pumpFoot(
      tester,
      CardFoot(count: countCard(onList: true, watched: 9, total: 28)),
      width: 240,
    );
    expect(
      tester.getTopRight(find.byType(CountDisplay)).dx,
      tester.getRect(find.byType(CardFoot)).right,
    );
    expect(spoken(tester), '9 of 28 episodes');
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
