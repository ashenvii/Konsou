import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/quick_search_providers.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/shell/quick_search_field.dart';
import 'package:konsou/shell/support_key.dart';
import 'package:konsou/shell/sync_cloud.dart';
import 'package:konsou/shell/window_config.dart';

import '../support/phone_app.dart';

void main() {
  // the drawn well, not the room round it
  Rect field(WidgetTester tester) => tester.getRect(
    find
        .descendant(
          of: find.byType(QuickSearchField),
          matching: find.byType(Text),
        )
        .first,
  );

  for (final width in [WindowConfig.minSize.width, 640.0, 847.0, 960.0]) {
    for (final textScale in [1.0, 1.5]) {
      testWidgets('nothing in it touches at $width wide, text at $textScale', (
        tester,
      ) async {
        final app = await pumpPhoneApp(
          tester,
          size: Size(width, 600),
          touch: false,
          textScale: textScale,
        );
        final heart = tester.getRect(find.byType(SupportKey));
        expect(
          field(tester).left,
          greaterThan(tester.getRect(find.byType(SyncCloud)).right),
        );
        expect(field(tester).right, lessThanOrEqualTo(heart.left));
        await app.container.read(quickSearchProvider.notifier).open();
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.byType(EditableText).first).right,
          lessThanOrEqualTo(heart.left),
        );
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('the field stands in the middle of a wide window', (
    tester,
  ) async {
    await pumpPhoneApp(tester, size: const Size(1280, 800), touch: false);
    expect(
      field(tester).left,
      closeTo((1280 - Tokens.quickSearchWidth) / 2, 40),
    );
  });
}
