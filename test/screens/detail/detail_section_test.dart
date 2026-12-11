import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/screens/detail/detail_section.dart';

void main() {
  Future<void> pumpSection(WidgetTester tester) => tester.pumpWidget(
    const Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 800,
          child: DetailSection(
            title: 'Songs',
            count: '4 songs',
            child: SizedBox(key: Key('content'), height: 40),
          ),
        ),
      ),
    ),
  );

  testWidgets('a section name has no line under it', (tester) async {
    await pumpSection(tester);
    final lines = find.descendant(
      of: find.byType(DetailSection),
      matching: find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).border != null,
      ),
    );
    expect(lines, findsNothing);
  });

  testWidgets('the content starts a step under the name', (tester) async {
    await pumpSection(tester);
    final name = tester.getRect(find.text('Songs'));
    final content = tester.getRect(find.byKey(const Key('content')));
    expect(content.top - name.bottom, Tokens.space4);
  });
}
