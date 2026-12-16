import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/app_button.dart';
import 'package:konsou/components/app_checkbox.dart';
import 'package:konsou/components/app_tab.dart';
import 'package:konsou/components/count_badge.dart';
import 'package:konsou/gallery/gallery_screen.dart';
import 'package:konsou/icons/app_icon.dart';

import 'support/pump_widget.dart';

void main() {
  // the gallery in a window [width] wide, tall enough for all of it
  Future<void> pumpGallery(WidgetTester tester, double width) {
    setWindow(tester, Size(width, 4000));
    return pumpWidget(
      tester,
      SizedBox(width: width, height: 4000, child: const GalleryScreen()),
    );
  }

  // Add a line here for every component built, so the gallery cannot fall
  // behind the components folder.
  testWidgets('the gallery shows every component', (tester) async {
    await pumpGallery(tester, 1200);
    expect(find.byType(AppButton), findsWidgets);
    expect(find.byType(AppTab), findsWidgets);
    expect(find.byType(CountBadge), findsWidgets);
    expect(find.byType(AppCheckbox), findsWidgets);
    expect(find.byType(AppIcon), findsWidgets);
  });

  testWidgets('nothing overflows at phone width', (tester) async {
    await pumpGallery(tester, 360);
    // A layout overflow is reported as an exception by the test binding.
    expect(tester.takeException(), isNull);
  });

  testWidgets('clicking a tab selects it', (tester) async {
    await pumpGallery(tester, 1200);
    await tester.tap(find.text('Top 10'));
    await tester.pump();
    final tab = tester.widget<AppTab>(find.widgetWithText(AppTab, 'Top 10'));
    expect(tab.selected, isTrue);
  });
}
