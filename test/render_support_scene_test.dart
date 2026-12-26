import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/kofi_logo.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/shell/season_tones.dart';
import 'package:konsou/shell/support_scene.dart';

import 'support/pump_widget.dart';
import 'support/render_png.dart';

/// Renders the picture behind the Support page at the sizes each shape gets,
/// still, falling and opening frame by frame, and Ko-fi's logo on garnet.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];

  Future<GlobalKey> pumpScene(
    WidgetTester tester,
    SupportSceneShape shape,
    Size size, {
    required bool still,
    SceneSeason season = SceneSeason.spring,
  }) => pumpShot(
    tester,
    size,
    MediaQuery(
      data: MediaQueryData(size: size, disableAnimations: still),
      child: SupportScene(shape: shape, season: season),
    ),
  );

  for (final (shape, sizes) in const [
    (
      SupportSceneShape.up,
      [Size(320, 524), Size(360, 736), Size(412, 871), Size(480, 1000)],
    ),
    (
      SupportSceneShape.side,
      [Size(568, 276), Size(667, 331), Size(780, 316), Size(932, 386)],
    ),
    (
      SupportSceneShape.wide,
      [
        Size(912, 556),
        Size(1232, 756),
        Size(912, 1396),
        Size(2512, 556),
        Size(2512, 1396),
      ],
    ),
  ]) {
    for (final size in sizes) {
      final name = '${shape.name}_${size.width.round()}x${size.height.round()}';
      testWidgets('render the still picture, $name', (tester) async {
        final key = await pumpScene(tester, shape, size, still: true);
        await capturePng(tester, key, '$folder/scene_$name.png');
      }, skip: folder == null);
    }

    for (final season in SceneSeason.values) {
      testWidgets('render ${shape.name} in ${season.name}', (tester) async {
        final key = await pumpScene(
          tester,
          shape,
          sizes[1],
          still: false,
          season: season,
        );
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(seconds: 4));
        await capturePng(
          tester,
          key,
          '$folder/season_${shape.name}_${season.name}.png',
        );
        await tester.pumpWidget(const SizedBox.shrink());
      }, skip: folder == null);
    }

    testWidgets('render it opening, ${shape.name}', (tester) async {
      final key = await pumpScene(tester, shape, sizes[1], still: false);
      final shoot = frameShooter(tester, key, '$folder/open_${shape.name}');
      await shoot();
      for (var i = 0; i < 13; i++) {
        await tester.pump(const Duration(milliseconds: 250));
        await shoot();
      }
      await tester.pumpWidget(const SizedBox.shrink());
    }, skip: folder == null);
  }

  for (final height in [22.0, 26.0, 200.0, 202.0]) {
    testWidgets('render the logo $height high', (tester) async {
      setWindow(tester, Size(height * 738 / 202, height));
      final key = GlobalKey();
      await tester.pumpWidget(
        shotFrame(
          key,
          ColoredBox(
            color: Tokens.popFill,
            child: Center(child: KofiLogo(height: height)),
          ),
        ),
      );
      await capturePng(tester, key, '$folder/logo_${height.round()}.png');
    }, skip: folder == null);
  }
}
