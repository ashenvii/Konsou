import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/components/app_menu.dart';
import 'package:konsou/components/back_guard.dart';
import 'package:konsou/components/typed_count.dart';
import 'package:konsou/screens/library/library_grid_card.dart';
import 'package:konsou/screens/library/library_heading.dart';
import 'package:konsou/screens/library/quick_panel.dart';

import '../../support/library_screen_app.dart';
import '../../support/phone_app.dart';

void main() {
  const upright = Size(360, 780);
  const onSide = Size(780, 360);
  late FakeEdits edits;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<void> pump(WidgetTester tester, Size size) async {
    edits = FakeEdits();
    await pumpPhoneApp(
      tester,
      size: size,
      bars: const EdgeInsets.only(top: 24, bottom: 16),
      rows: [listedRow('a', 'watching')],
      saved: {'library.layout': 'grid'},
      titlePages: [entryActionsProvider.overrideWithValue(edits)],
    );
    await settle(tester);
  }

  // more than what stands under the number in the sheet, upright
  double keyboardOf(Size size) => size == upright ? 300 : 200;

  // the quick panel with its number open to type and the keyboard up
  Future<void> type(WidgetTester tester, Size size, String number) async {
    await tester.longPress(find.byType(LibraryGridCard).first);
    await settle(tester);
    await tester.tap(find.byType(TypedCount));
    await tester.pump();
    tester.view.viewInsets = FakeViewPadding(bottom: keyboardOf(size));
    await settle(tester);
    await tester.enterText(find.byType(EditableText), number);
    await tester.pump();
  }

  for (final (way, size) in [('upright', upright), ('on its side', onSide)]) {
    testWidgets('$way the number typed stands over the keyboard', (
      tester,
    ) async {
      await pump(tester, size);
      await type(tester, size, '7');
      final field = tester.getRect(find.byType(TypedCount));
      expect(field.bottom, lessThanOrEqualTo(size.height - keyboardOf(size)));
      expect(field.top, greaterThanOrEqualTo(24));
      expect(find.byType(TypedCount).hitTestable(), findsOneWidget);
    });

    testWidgets('$way the number is set however the panel closes', (
      tester,
    ) async {
      await pump(tester, size);
      await type(tester, size, '7');
      BackGuard.takeBack();
      await settle(tester);
      expect(find.byType(QuickPanel), findsNothing);
      expect(edits.calls, ['episodes a 7']);

      tester.view.resetViewInsets();
      await settle(tester);
      await type(tester, size, '9');
      // the dim, over the sheet and past the popover
      await tester.tapAt(Offset(size.width - 5, 30));
      await settle(tester);
      expect(edits.calls, ['episodes a 7', 'episodes a 9']);
    });
  }

  for (final size in [upright, onSide, const Size(568, 320)]) {
    testWidgets('the status menu fits a phone of $size, with no word on keys', (
      tester,
    ) async {
      await pump(tester, size);
      await tester.tap(
        find.descendant(
          of: find.byType(LibraryHeading),
          matching: find.text('All'),
        ),
      );
      await settle(tester);
      expect(find.textContaining('Alt +'), findsNothing);
      final menu = tester.getRect(find.byType(AppMenu));
      expect(menu.top, greaterThanOrEqualTo(24));
      expect(menu.bottom, lessThanOrEqualTo(size.height - 16));
      await tester.ensureVisible(find.text('Dropped').last);
      await settle(tester);
      expect(find.text('Dropped').hitTestable(), findsOneWidget);
    });
  }
}
