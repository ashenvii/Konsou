import 'dart:ui' show Tristate;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/typed_count.dart';

import '../support/render_png.dart';
import '../support/semantics_tree.dart';

void main() {
  late List<int> set;

  Future<void> pump(WidgetTester tester, {String done = '9'}) async {
    set = [];
    await loadAppFonts();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(),
          child: Center(
            child: TypedCount(
              count: (done: done, total: '28', unit: null),
              progress: 0.3,
              onSet: set.add,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('a tap makes the display a field with the number selected', (
    tester,
  ) async {
    await pump(tester);
    final before = tester.getSize(find.byType(TypedCount));
    await tester.tap(find.byType(TypedCount));
    await tester.pump();
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.controller.text, '9');
    expect(
      field.controller.selection,
      const TextSelection(baseOffset: 0, extentOffset: 1),
    );
    // it keeps its size, so nothing beside it moves
    expect(tester.getSize(find.byType(TypedCount)), before);
  });

  testWidgets('it is as wide for one episode as for the last', (tester) async {
    await pump(tester);
    final before = tester.getSize(find.byType(TypedCount));
    await pump(tester, done: '28');
    expect(tester.getSize(find.byType(TypedCount)), before);
  });

  testWidgets('typing over it and Enter sets the number', (tester) async {
    await pump(tester);
    await tester.tap(find.byType(TypedCount));
    await tester.pump();
    await tester.enterText(find.byType(EditableText), '15');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(set, [15]);
    expect(find.byType(EditableText), findsNothing);
  });

  testWidgets('Escape puts it back and sets nothing', (tester) async {
    await pump(tester);
    await tester.tap(find.byType(TypedCount));
    await tester.pump();
    await tester.enterText(find.byType(EditableText), '15');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(set, isEmpty);
    expect(find.byType(EditableText), findsNothing);
  });

  testWidgets('a click away sets it', (tester) async {
    await pump(tester);
    await tester.tap(find.byType(TypedCount));
    await tester.pump();
    await tester.enterText(find.byType(EditableText), '12');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    expect(set, [12]);
  });

  testWidgets('nothing typed, or the same number, sets nothing', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byType(TypedCount));
    await tester.pump();
    await tester.enterText(find.byType(EditableText), '');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.tap(find.byType(TypedCount));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(set, isEmpty);
  });

  testWidgets('only digits go in', (tester) async {
    await pump(tester);
    await tester.tap(find.byType(TypedCount));
    await tester.pump();
    await tester.enterText(find.byType(EditableText), '1a2');
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller.text,
      '12',
    );
  });

  testWidgets('a screen reader reaches the field while it is typed in', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    await tester.tap(find.byType(TypedCount));
    await tester.pump();
    // the focus is told a frame later
    await tester.pump();
    final field = listNodes(tester)
        .singleWhere((n) => n.flagsCollection.isTextField);
    expect(field.label, 'Type a number');
    expect(field.value, '9');
    expect(field.flagsCollection.isFocused, Tristate.isTrue);
    handle.dispose();
  });
}
