import 'dart:ui';

import '../design/palette.dart';
import '../design/tokens.dart';
import 'scene_shapes.dart';
import 'season_tones.dart';

final _leanRoof = buildPath('M64,-12L85,-7.6V-5.8H64Z');
final _front = buildPath('M7,-13.5H65V0H7Z');
final _curtain = buildPath(
  'M42,-11.5H53V-7.2L50.3,-7.8L47.5,-7.2L44.7,-7.8L42,-7.2Z',
);
final _mainRoof = buildPath(
  'M-1,-14.8C8,-16.5 15,-23 19,-31H53C57,-23 64,-16.5 73,-14.8V-12.8H-1Z',
);
final _ridge = buildPath(
  'M16,-33.4H56V-30.6H16Z'
  'M16,-33.4L13.5,-36L19,-33.4ZM56,-33.4L58.5,-36L53,-33.4Z',
);

// on the ridge, the eaves at both sides and the lean roof
final _snow = buildPath(
  'M15,-33.2C18.33,-35.33 22.33,-36 27,-35.2C31.67,-34.4 36.67,-34.47 42,-35.4'
  'C47.33,-36.33 52.33,-35.6 57,-33.2L55.5,-30.5C51.83,-28.83 48.67,-28.53 '
  '46,-29.6C43.33,-30.67 39.67,-30.3 35,-28.5C30.33,-26.7 27,-27 25,-29.4'
  'C23,-31.8 20.33,-31.43 17,-28.3Z'
  'M-1.5,-14.6C5.5,-16.2 10.33,-18.5 13,-21.5L15.5,-20.5C16.5,-17.83 '
  '14.33,-16.13 9,-15.4C3.67,-14.67 0.17,-13.93 -1.5,-13.2Z'
  'M73.5,-14.6C66.5,-16.2 61.67,-18.5 59,-21.5L56.5,-20.5C55.5,-17.83 '
  '57.67,-16.13 63,-15.4C68.33,-14.67 71.83,-13.93 73.5,-13.2Z'
  'M64,-12.4L85.5,-8.2L85,-6.8C78.33,-7.93 71.33,-9.2 64,-10.6Z',
);

/// The old house, standing on the canvas's own zero, 86 wide and 36 high.
/// [lit] lights its large window. [near] is for a large picture that lays its
/// own light in the windows: their bars show in the dark, and the step at the
/// house's corner, only a hint in a small one, is left out. In winter snow lies
/// on its roofs.
void drawOldHouse(
  Canvas canvas, {
  required SceneSeason season,
  required bool lit,
  bool near = false,
}) {
  // near, it stands in the night, which is the same in both palettes
  final palette = near ? Palette.dark : Tokens.palette;
  final tones = SceneTones.of(season, palette);
  final roof = buildFill(tones.roof);
  final roofEdge = buildFill(tones.roofLine);
  final roofLine = buildLine(tones.roofLine, 0.8);
  final wall = buildFill(tones.wall);
  final beam = buildFill(tones.beam);
  final dark = buildFill(palette.sceneDark);
  void box(double x, double y, double width, double height, Paint paint) =>
      canvas.drawRect(Rect.fromLTWH(x, y, width, height), paint);

  canvas.drawPath(_leanRoof, roof);
  box(81, -6, 1.7, 6, beam);
  box(66, -5.8, 14, 5.8, dark);
  canvas.drawPath(_front, wall);
  box(12, -11, 26, 8.6, lit ? buildFill(tones.lit) : dark);
  if (lit || near) {
    for (final x in const [18.2, 24.6, 31.0]) {
      box(x, -11, 1.1, 8.6, wall);
    }
    box(12, -7, 26, 0.9, wall);
  }
  box(43, -11, 9, 11, dark);
  canvas.drawPath(_curtain, roofEdge);
  box(56, -10, 5.5, 5, dark);
  canvas.drawPath(_mainRoof, roof);
  for (final (a, b) in const [
    (25.0, 17.0),
    (31.0, 26.5),
    (37.0, 36.0),
    (43.0, 45.5),
    (49.0, 55.0),
  ]) {
    canvas.drawPath(
      Path()
        ..moveTo(a, -30)
        ..cubicTo(a - 1, -23, b + 2, -18, b, -15.2),
      roofLine,
    );
  }
  canvas.drawPath(_ridge, roofEdge);
  box(3, -2.4, 66, 1.7, beam);
  for (final x in const [8.0, 39.5, 63.0]) {
    box(x, -13, 1.5, 13, beam);
  }
  if (!near) box(-1, -1, 3, 1.5, beam);
  if (season == SceneSeason.winter) {
    canvas.drawPath(
      _snow,
      buildFill(near ? Tokens.nightSnow : Tokens.sceneSnow),
    );
  }
}
