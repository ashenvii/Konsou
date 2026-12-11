import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/hairline.dart';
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DetailSection(
                title: 'Songs',
                count: '4 songs',
                child: SizedBox(key: Key('content'), height: 40),
              ),
              SizedBox(key: Key('next'), height: 10),
            ],
          ),
        ),
      ),
    ),
  );

  testWidgets('a hairline runs across the section under its name', (
    tester,
  ) async {
    await pumpSection(tester);
    final line = tester.getRect(find.byType(Hairline));
    final name = tester.getRect(find.text('Songs'));
    final content = tester.getRect(find.byKey(const Key('content')));
    expect(line.width, 800);
    expect(line.top - name.bottom, Tokens.space2);
    expect(content.top - line.bottom, Tokens.space3);
  });

  testWidgets('parts sit a short step apart', (tester) async {
    await pumpSection(tester);
    final next = tester.getRect(find.byKey(const Key('next')));
    final content = tester.getRect(find.byKey(const Key('content')));
    expect(next.top - content.bottom, DetailSection.gap);
    expect(DetailSection.gap, Tokens.space5 + Tokens.space1);
  });
}
