import 'dart:ui';

import '../design/tokens.dart';
import 'scene_shapes.dart';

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

final _roof = buildFill(Tokens.sceneRoof);
final _roofEdge = buildFill(Tokens.sceneRoofLine);
final _roofLine = buildLine(Tokens.sceneRoofLine, 0.8);
final _wall = buildFill(Tokens.sceneWall);
final _beam = buildFill(Tokens.sceneBeam);
final _dark = buildFill(Tokens.sceneDark);
final _lit = buildFill(Tokens.sceneLit);

/// The old house, standing on the canvas's own zero, 86 wide and 36 high.
/// [lit] lights its large window. [near] is for a large picture that lays its
/// own light in the windows: their bars show in the dark, and the step at the
/// house's corner, only a hint in a small one, is left out.
void drawOldHouse(Canvas canvas, {required bool lit, bool near = false}) {
  void box(double x, double y, double width, double height, Paint paint) =>
      canvas.drawRect(Rect.fromLTWH(x, y, width, height), paint);

  canvas.drawPath(_leanRoof, _roof);
  box(81, -6, 1.7, 6, _beam);
  box(66, -5.8, 14, 5.8, _dark);
  canvas.drawPath(_front, _wall);
  box(12, -11, 26, 8.6, lit ? _lit : _dark);
  if (lit || near) {
    for (final x in const [18.2, 24.6, 31.0]) {
      box(x, -11, 1.1, 8.6, _wall);
    }
    box(12, -7, 26, 0.9, _wall);
  }
  box(43, -11, 9, 11, _dark);
  canvas.drawPath(_curtain, _roofEdge);
  box(56, -10, 5.5, 5, _dark);
  canvas.drawPath(_mainRoof, _roof);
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
      _roofLine,
    );
  }
  canvas.drawPath(_ridge, _roofEdge);
  box(3, -2.4, 66, 1.7, _beam);
  for (final x in const [8.0, 39.5, 63.0]) {
    box(x, -13, 1.5, 13, _beam);
  }
  if (!near) box(-1, -1, 3, 1.5, _beam);
}
