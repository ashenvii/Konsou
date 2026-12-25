import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/find_field.dart';

import '../support/pump_widget.dart';
import '../support/semantics_tree.dart';

void main() {
  late List<String> typed;
  late int closed;

  Future<void> pumpTyped(WidgetTester tester) async {
    typed = [];
    closed = 0;
    await pumpWidget(
      tester,
      FindField(
        initial: '',
        hint: 'Search your library',
        onChanged: typed.add,
        onClose: () => closed++,
      ),
    );
    expect(find.bySemanticsLabel('Clear'), findsNothing);
    await tester.enterText(find.byType(EditableText), 'fate');
    await tester.pump();
  }

  testWidgets('a screen reader hears what it searches, empty or typed in', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    SemanticsNode field() =>
        listNodes(tester)
            .singleWhere((node) => node.flagsCollection.isTextField);
    await pumpTyped(tester);
    expect(field().label, 'Search your library');
    expect(field().value, 'fate');
    await tester.tap(find.bySemanticsLabel('Clear'));
    await tester.pump();
    expect(field().label, 'Search your library');
    expect(nodesLabelled(tester, 'Search your library'), 1);
    handle.dispose();
  });

  testWidgets('the clear key shows once there is text and empties the field', (
    tester,
  ) async {
    await pumpTyped(tester);
    expect(find.bySemanticsLabel('Clear'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Clear'));
    await tester.pump();
    expect(typed.last, '');
    expect(find.text('fate'), findsNothing);
    expect(find.bySemanticsLabel('Clear'), findsNothing);
  });

  testWidgets(
    'Escape clears the text first, and closes only once it is empty',
    (tester) async {
      await pumpTyped(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.controller.text, '');
      expect(field.focusNode.hasFocus, isTrue);
      expect(typed.last, '');
      expect(closed, 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(closed, 1);
    },
  );
}
