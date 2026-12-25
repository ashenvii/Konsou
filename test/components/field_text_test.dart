import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/app_popover.dart';
import 'package:konsou/components/back_guard.dart';
import 'package:konsou/components/field_text.dart';
import 'package:konsou/components/popover_placement.dart';
import 'package:konsou/components/text_tools.dart';
import 'package:konsou/components/touch_target.dart';
import 'package:konsou/design/text_styles.dart';
import 'package:konsou/design/tokens.dart';

import '../support/pump_widget.dart';

void main() {
  late TextEditingController text;
  late FocusNode focus;
  late String? clipboard;

  setUp(() {
    TouchTarget.debugForce = true;
    text = TextEditingController(text: 'seen with the family');
    focus = FocusNode();
    clipboard = null;
  });
  tearDown(() {
    TouchTarget.debugForce = null;
    text.dispose();
    focus.dispose();
  });

  Widget field({double top = 200}) => Padding(
    padding: EdgeInsets.only(top: top, left: 100),
    child: SizedBox(
      width: 300,
      child: FieldText(
        controller: text,
        focusNode: focus,
        hint: 'Note',
        style: AppText.label(Tokens.ink),
        onTapOutside: (_) => focus.unfocus(),
      ),
    ),
  );

  void useClipboard(WidgetTester tester) => tester
      .binding
      .defaultBinaryMessenger
      .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        switch (call.method) {
          case 'Clipboard.setData':
            clipboard = (call.arguments as Map)['text'] as String?;
          case 'Clipboard.getData':
            return clipboard == null ? null : {'text': clipboard};
          case 'Clipboard.hasStrings':
            return {'value': clipboard != null};
        }
        return null;
      });

  Future<void> pump(WidgetTester tester, Widget child) async {
    useClipboard(tester);
    await pumpInOverlay(tester, child);
    await tester.pump();
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  // the first word stands at the field's start
  Offset firstWord(WidgetTester tester) =>
      tester.getTopLeft(find.byType(EditableText)) + const Offset(20, 8);

  Future<void> holdWord(WidgetTester tester) async {
    await tester.longPressAt(firstWord(tester));
    await settle(tester);
  }

  Future<void> press(WidgetTester tester, String tool) async {
    await tester.tap(find.text(tool));
    await settle(tester);
  }

  testWidgets('a word held is selected, and the tools stand over it', (
    tester,
  ) async {
    await pump(tester, field());
    await holdWord(tester);
    expect(text.selection.textInside(text.text), 'seen');
    final tools = tester.getRect(find.text('Copy'));
    expect(
      tools.bottom,
      lessThan(tester.getTopLeft(find.byType(EditableText)).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('they go under the text where there is no room over it', (
    tester,
  ) async {
    await pump(tester, field(top: 10));
    await holdWord(tester);
    expect(
      tester.getRect(find.text('Copy')).top,
      greaterThan(
        tester.getBottomLeft(find.byType(EditableText)).dy +
            TextHandles.knobSize,
      ),
    );
  });

  testWidgets('Copy, then Paste over everything', (tester) async {
    await pump(tester, field());
    await holdWord(tester);
    await press(tester, 'Copy');
    expect(clipboard, 'seen');
    expect(find.byType(TextTools), findsNothing);

    await holdWord(tester);
    await press(tester, 'Select all');
    expect(text.selection.textInside(text.text), text.text);
    await press(tester, 'Paste');
    expect(text.text, 'seen');
    expect(focus.hasFocus, isTrue);
  });

  testWidgets('a finger on the tools leaves the keyboard up', (tester) async {
    await pump(tester, field());
    await holdWord(tester);
    final finger = await tester.startGesture(
      tester.getCenter(find.text('Copy')),
    );
    await settle(tester);
    expect(focus.hasFocus, isTrue);
    await finger.up();
    await settle(tester);
    expect(focus.hasFocus, isTrue);
  });

  testWidgets('Cut takes the word out', (tester) async {
    await pump(tester, field());
    await holdWord(tester);
    await press(tester, 'Cut');
    expect(clipboard, 'seen');
    expect(text.text, ' with the family');
  });

  testWidgets('with nothing to paste, Paste does nothing and stays in place', (
    tester,
  ) async {
    await pump(tester, field());
    await holdWord(tester);
    await press(tester, 'Paste');
    expect(text.text, 'seen with the family');
    expect(find.byType(TextTools), findsOneWidget);
  });

  testWidgets('an empty field held offers Paste', (tester) async {
    text.clear();
    clipboard = 'winter';
    await pump(tester, field());
    await holdWord(tester);
    await press(tester, 'Paste');
    expect(text.text, 'winter');
  });

  testWidgets('Back takes the tools away and nothing under them', (
    tester,
  ) async {
    var backs = 0;
    await pump(tester, BackGuard(onBack: () => backs++, child: field()));
    await holdWord(tester);
    expect(BackGuard.takeBack(), isTrue);
    await settle(tester);
    expect(find.byType(TextTools), findsNothing);
    expect(backs, 0);
    BackGuard.takeBack();
    expect(backs, 1);
  });

  testWidgets('a panel stays open under the tools and the handles', (
    tester,
  ) async {
    await pump(
      tester,
      AppPopover(
        builder: (context, handle) => GestureDetector(
          onTap: () => handle.open(),
          child: const SizedBox(width: 80, height: 36, child: Text('open')),
        ),
        popoverBuilder: (context, handle) => field(),
      ),
    );
    await tester.tap(find.text('open'));
    await settle(tester);
    await holdWord(tester);
    await press(tester, 'Select all');
    expect(find.byType(FieldText), findsOneWidget);
    expect(text.selection.end, text.text.length);

    // the square at the end of the text, which hangs under the field
    final handle = tester.getRect(
      find
          .descendant(
            of: find.byType(CompositedTransformFollower),
            matching: find.byType(CustomPaint),
          )
          .last,
    );
    final drag = await tester.startGesture(
      handle.topCenter + const Offset(0, 24),
    );
    await drag.moveBy(const Offset(-60, 0));
    await drag.moveBy(const Offset(-40, 0));
    await drag.up();
    await settle(tester);
    expect(find.byType(FieldText), findsOneWidget);
    expect(text.selection.end, lessThan(text.text.length));
    expect(text.selection.isCollapsed, isFalse);
  });

  testWidgets('on the PC a mouse selects, and no tools or handles come', (
    tester,
  ) async {
    TouchTarget.debugForce = false;
    await pump(tester, field());
    final word = firstWord(tester);
    for (var i = 0; i < 2; i++) {
      await tester.tapAt(word, kind: PointerDeviceKind.mouse);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await settle(tester);
    expect(text.selection.textInside(text.text), 'seen');
    await tester.tapAt(
      word,
      buttons: kSecondaryButton,
      kind: PointerDeviceKind.mouse,
    );
    await settle(tester);
    expect(find.byType(TextTools), findsNothing);

    final drag = await tester.startGesture(word, kind: PointerDeviceKind.mouse);
    await drag.moveBy(const Offset(60, 0));
    await drag.moveBy(const Offset(60, 0));
    await drag.up();
    await settle(tester);
    expect(text.selection.isCollapsed, isFalse);
    expect(find.byType(CompositedTransformFollower), findsNothing);
  });

  test('the tools are kept inside the window', () {
    Offset at(Rect anchor) => placeOverText(
      anchor: anchor,
      child: const Size(260, 48),
      area: const Size(344, 700),
      gap: 8,
    );
    expect(at(const Rect.fromLTRB(20, 300, 20, 330)), const Offset(0, 244));
    expect(at(const Rect.fromLTRB(330, 300, 330, 330)), const Offset(84, 244));
    // a selection taller than the window has no room on either side
    expect(at(const Rect.fromLTRB(170, 10, 170, 900)), const Offset(40, 652));
  });
}
