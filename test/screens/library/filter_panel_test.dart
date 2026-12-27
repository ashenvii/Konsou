import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/panel_group.dart';
import 'package:konsou/library/library_filter.dart';
import 'package:konsou/screens/library/library_filter_key.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/library_screen_app.dart';

void main() {
  // with the real fonts, so what fits is measured as the window draws it
  testWidgets('on a phone at 150% text every filter fits', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await pumpLibraryShot(
      tester,
      rows: Future.value([
        listedRow('a', 'watching', score: 10),
        listedRow('b', 'completed', type: 'movie', startDate: '1998-01-01'),
      ]),
      size: const Size(360, 740),
      textScale: 1.5,
    );
    await tester.tap(find.byType(LibraryFilterKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    for (final field in filterGroups.expand((group) => group.fields)) {
      if (hasManyValues(field)) continue;
      final group = find.byWidgetPredicate(
        (widget) =>
            widget is PanelGroup && widget.title == formatFilterField(field),
      );
      await tester.ensureVisible(group);
      await tester.pump();
      expect(tester.getRect(group).right, lessThanOrEqualTo(360));
    }
    expect(tester.takeException(), isNull);
  });
}
