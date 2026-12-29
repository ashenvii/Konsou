import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/app_button.dart';
import 'package:konsou/components/app_checkbox.dart';
import 'package:konsou/components/app_sheet.dart';
import 'package:konsou/components/tab_key.dart';
import 'package:konsou/components/key_count.dart';
import 'package:konsou/gallery/gallery_screen.dart';
import 'package:konsou/icons/app_icon.dart';

import 'support/pump_widget.dart';

void main() {
  // the gallery in a window [width] wide, tall enough for all of it
  Future<void> pumpGallery(WidgetTester tester, double width) {
    setWindow(tester, Size(width, 4000));
    return pumpWidget(
      tester,
      ProviderScope(
        child: SizedBox(
          width: width,
          height: 4000,
          child: const GalleryScreen(),
        ),
      ),
    );
  }

  // Add a line here for every component built, so the gallery cannot fall
  // behind the components folder.
  testWidgets('the gallery shows every component', (tester) async {
    await pumpGallery(tester, 1200);
    expect(find.byType(AppButton), findsWidgets);
    expect(find.byType(TabKey), findsWidgets);
    expect(find.byType(KeyCount), findsWidgets);
    expect(find.byType(AppCheckbox), findsWidgets);
    expect(find.byType(AppIcon), findsWidgets);
  });

  testWidgets('nothing overflows at phone width', (tester) async {
    await pumpGallery(tester, 360);
    // A layout overflow is reported as an exception by the test binding.
    expect(tester.takeException(), isNull);
  });

  testWidgets('the sheet opens over the gallery, and Cancel asks first', (
    tester,
  ) async {
    setWindow(tester, const Size(1200, 4000));
    await tester.pumpWidget(
      ProviderScope(
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: overlayAtTopLeft(const GalleryScreen()),
        ),
      ),
    );
    Future<void> press(String label) async {
      await tester.tap(find.text(label));
      // the gallery's skeletons never settle
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    final sheet = find.byType(AppSheet);
    Finder inSheet(String text) =>
        find.descendant(of: sheet, matching: find.text(text));
    await press('Open the sheet');
    expect(sheet, findsOneWidget);
    await tester.tap(inSheet('Cancel'));
    await tester.pump();
    expect(inSheet('Discard changes?'), findsOneWidget);
    await press('Discard');
    expect(sheet, findsNothing);
  });

  testWidgets('clicking a tab selects it', (tester) async {
    await pumpGallery(tester, 1200);
    await tester.tap(find.text('Top 10'));
    await tester.pump();
    final tab = tester.widget<TabKey>(find.widgetWithText(TabKey, 'Top 10'));
    expect(tab.selected, isTrue);
  });
}
