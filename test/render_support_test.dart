import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/scene_look.dart';
import 'package:konsou/app/open_support.dart';
import 'package:konsou/gallery/library_rows_section.dart';
import 'package:konsou/screens/support/nekomimi_stage.dart';

import 'support/nekomimi_page.dart';
import 'support/phone_app.dart';
import 'support/render_png.dart';

/// Renders Support: the panel on phones of several sizes, upright and on
/// their side, the way in from the menu, and the page on the PC. Does nothing
/// in `check`. Set KONSOU_SHOTS to an output folder and run this file.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];

  Future<void> wait(WidgetTester tester, int tenths) async {
    for (var i = 0; i < tenths; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  void shot(
    String name,
    Size size, {
    EdgeInsets bars = EdgeInsets.zero,
    bool touch = true,
    double textScale = 1,
    // null for the one of today
    SceneSeason? season,
    // where the words are scrolled to
    double scrolled = 0,
    // in the page, after it opened
    Future<void> Function(WidgetTester tester, PhoneApp app)? act,
  }) => testWidgets('render $name', (tester) async {
    final app = await pumpPhoneApp(
      tester,
      size: size,
      bars: bars,
      touch: touch,
      textScale: textScale,
      rows: sampleRows,
      saved: const {'library.layout': 'grid'},
      more: [
        nekomimiLuckProvider.overrideWithValue(SetLuck()),
        if (season != null) sceneSeasonProvider.overrideWithValue(season),
      ],
    );
    unawaited(app.router.push(supportPath));
    await wait(tester, 45);
    if (scrolled > 0) {
      tester
          .widget<SingleChildScrollView>(
            find.byType(SingleChildScrollView).last,
          )
          .controller!
          .jumpTo(scrolled);
      await tester.pump();
    }
    await act?.call(tester, app);
    await capturePng(tester, app.shot, '$folder/support_$name.png');
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: folder == null);

  const upBars = EdgeInsets.only(top: 24, bottom: 16);
  const sideBars = EdgeInsets.only(left: 24, top: 24, bottom: 16);

  shot('up', const Size(360, 780), bars: upBars);
  shot('up_end', const Size(360, 780), bars: upBars, scrolled: 200);
  shot(
    'up412',
    const Size(412, 915),
    bars: const EdgeInsets.only(top: 40, bottom: 24),
  );
  shot('up320', const Size(320, 568), bars: upBars);
  shot('up_large', const Size(360, 780), bars: upBars, textScale: 2);
  shot('up320_large', const Size(320, 568), bars: upBars, textScale: 2);
  shot('side', const Size(780, 360), bars: sideBars);
  shot('side_end', const Size(780, 360), bars: sideBars, scrolled: 120);
  shot('side640', const Size(640, 320), bars: sideBars);
  shot('side_large', const Size(780, 360), bars: sideBars, textScale: 2);

  shot('pc960', const Size(960, 600), touch: false);
  shot('pc1280', const Size(1280, 800), touch: false);
  shot('pc1920', const Size(1920, 1080), touch: false);
  shot('pc2560', const Size(2560, 1440), touch: false);
  shot('pc_large', const Size(1280, 800), touch: false, textScale: 2);
  shot('pc960_large', const Size(960, 600), touch: false, textScale: 2);

  // the brightest under the words
  const winter = SceneSeason.winter;
  shot('up_winter', const Size(360, 780), bars: upBars, season: winter);
  shot('side_winter', const Size(780, 360), bars: sideBars, season: winter);
  shot('pc_winter', const Size(1280, 800), touch: false, season: winter);

  Future<void> leave(WidgetTester tester, PhoneApp app) async {
    app.router.pop();
    await wait(tester, 12);
  }

  shot('bye', const Size(360, 780), bars: upBars, act: leave);
  shot('bye_pc', const Size(1280, 800), touch: false, act: leave);

  Future<void> openMenu(WidgetTester tester, PhoneApp app) async {
    app.router.pop();
    await wait(tester, 60);
    await tester.tap(find.bySemanticsLabel('Menu'));
    await wait(tester, 12);
  }

  shot('menu', const Size(360, 780), bars: upBars, act: openMenu);
  shot(
    'menu_large',
    const Size(360, 780),
    bars: upBars,
    textScale: 2,
    act: openMenu,
  );
}
