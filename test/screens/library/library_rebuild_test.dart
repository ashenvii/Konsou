
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/library/library_view.dart';
import 'package:konsou/screens/library/library_grid_card.dart';
import 'package:konsou/screens/library/library_list_row.dart';
import 'package:konsou/screens/library/library_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/library_screen_app.dart';

void main() {
  late FakeEdits edits;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    edits = FakeEdits();
  });

  bool isRow(Widget widget) =>
      widget is LibraryListRow || widget is LibraryGridCard;

  // The probe showed every visible row built again in the first frame of the
  // quick panel opening and closing (22 rows, up to 18 ms of layout), though
  // no row had changed.
  for (final layout in LibraryLayout.values) {
    testWidgets('opening and closing the quick panel does not build the other '
        'rows again, in $layout', (tester) async {
      await pumpLibraryScreen(tester, [
        for (var i = 0; i < 12; i++)
          listedRow('$i', 'watching', name: 'Title $i'),
      ], edits);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(LibraryScreen)),
      );
      await container.read(libraryLayoutChoiceProvider.notifier).select(layout);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      var rebuilt = 0;
      debugOnRebuildDirtyWidget = (element, builtOnce) {
        if (isRow(element.widget)) rebuilt++;
      };
      addTearDown(() => debugOnRebuildDirtyWidget = null);
      final shown = find.byWidgetPredicate(isRow).evaluate().length;
      expect(shown, greaterThan(5), reason: 'the rows are on screen');

      await tester.tap(find.text('Title 0'), buttons: kSecondaryButton);
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final opening = rebuilt;
      rebuilt = 0;
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final closing = rebuilt;
      // the row the panel belongs to may build again; the others never do
      expect(opening, lessThan(shown ~/ 2));
      expect(closing, lessThan(shown ~/ 2));
    });
  }
}
