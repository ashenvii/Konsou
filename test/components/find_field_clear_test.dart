import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/find_field.dart';

import '../support/pump_widget.dart';

void main() {
  testWidgets('the clear key shows once there is text and empties the field', (
    tester,
  ) async {
    final typed = <String>[];
    await pumpWidget(
      tester,
      FindField(
        initial: '',
        placeholder: 'Search your library',
        onChanged: typed.add,
        onClose: () {},
      ),
    );
    expect(find.bySemanticsLabel('Clear'), findsNothing);
    await tester.enterText(find.byType(EditableText), 'fate');
    await tester.pump();
    expect(find.bySemanticsLabel('Clear'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Clear'));
    await tester.pump();
    expect(typed.last, '');
    expect(find.text('fate'), findsNothing);
    expect(find.bySemanticsLabel('Clear'), findsNothing);
  });
}
