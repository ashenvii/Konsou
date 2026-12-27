import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/appearance_setting.dart';
import 'package:konsou/design/palette.dart';
import 'package:konsou/design/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/render_png.dart';
import '../../support/settings_app.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> pump(WidgetTester tester, {bool touch = false}) async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(() => Tokens.palette = Palette.dark);
    await pumpSettings(
      tester,
      size: touch ? const Size(360, 740) : const Size(1280, 800),
      touch: touch,
      startAt: touch ? 'Appearance' : null,
      lessMotion: true,
    );
    await tester.pump();
  }

  Future<void> press(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  }

  for (final touch in [false, true]) {
    final way = touch ? 'on a phone' : 'on the pc';

    testWidgets('white is one press away $way', (tester) async {
      await pump(tester, touch: touch);
      expect(find.text('Auto goes by'), findsNothing);
      await press(tester, 'White');
      expect(Tokens.palette, Palette.white);
      expect((await readAppearance()).picked, Appearance.white);
      await press(tester, 'Dark');
      expect(Tokens.palette, Palette.dark);
      await close(tester);
    });

    testWidgets('auto shows what it goes by, and its hours by time $way', (
      tester,
    ) async {
      await pump(tester, touch: touch);
      await press(tester, 'Auto');
      expect(find.text('Auto goes by'), findsOneWidget);
      expect(find.text('White from'), findsOneWidget);
      expect(find.text('Dark from'), findsOneWidget);
      await press(tester, 'This device');
      expect(find.text('Auto goes by'), findsOneWidget);
      expect(find.text('White from'), findsNothing);
      expect((await readAppearance()).autoBy, AutoBy.device);
      await press(tester, 'Dark');
      expect(find.text('Auto goes by'), findsNothing);
      await close(tester);
    });

    testWidgets('the hour steps $way', (tester) async {
      await pump(tester, touch: touch);
      await press(tester, 'Auto');
      await tester.tap(find.bySemanticsLabel('An hour later').first);
      await tester.pump(const Duration(seconds: 1));
      expect((await readAppearance()).whiteFrom, 8);
      await tester.tap(find.bySemanticsLabel('An hour earlier').last);
      await tester.pump(const Duration(seconds: 1));
      expect((await readAppearance()).darkFrom, 18);
      await close(tester);
    });
  }
}
