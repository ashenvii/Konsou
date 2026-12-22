import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/one_line_text.dart';
import 'package:konsou/design/text_styles.dart';
import 'package:konsou/design/tokens.dart';

import '../support/pump_widget.dart';
import '../support/render_png.dart';

const _long = 'Airing TV comedies from 2020 that go on for longer than the row';

void main() {
  final style = AppText.label(Tokens.ink);

  // the line, and beside it the plain text it stands in for
  Future<void> pumpBoth(WidgetTester tester, {required double width}) async {
    await loadAppFonts();
    await pumpWidget(
      tester,
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: width,
            child: OneLineText(_long, style: style),
          ),
          Text(_long, style: style, maxLines: 1),
        ],
      ),
    );
  }

  RenderParagraph letters(WidgetTester tester, Finder of) => tester
      .renderObject(find.descendant(of: of, matching: find.byType(RichText)));

  // letters are drawn on whole pixels of their line
  double baseline(RenderParagraph text) =>
      text.localToGlobal(Offset.zero).dy +
      text
          .getDryBaseline(text.constraints, TextBaseline.alphabetic)!
          .roundToDouble();

  testWidgets('takes the height and the baseline of the plain text', (
    tester,
  ) async {
    await pumpBoth(tester, width: 120);
    final line = find.byType(OneLineText);
    final plain = find.byType(Text).last;
    expect(tester.getSize(line).height, closeTo(style.fontSize!, 0.01));
    expect(
      baseline(letters(tester, line)),
      closeTo(baseline(letters(tester, plain)), 0.01),
    );
  });

  testWidgets('text that is cut has room for the tops of its letters', (
    tester,
  ) async {
    await pumpBoth(tester, width: 120);
    final line = find.byType(OneLineText);
    final text = letters(tester, line);
    expect(text.didExceedMaxLines || text.size.width <= 120, isTrue);
    // it is clipped to this box, so the box starts over the line's top
    expect(
      text.localToGlobal(Offset.zero).dy,
      lessThan(tester.getTopLeft(line).dy - 2),
    );
  });
}
