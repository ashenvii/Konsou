import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/art_light.dart';
import 'package:konsou/components/picture_crop.dart';
import 'package:konsou/design/palette.dart';
import 'package:konsou/design/tokens.dart';

const _across = 48;
const _tall = 60;

/// A small picture, each pixel's colour given by [colorAt], as 0xRRGGBB.
Uint8List _picture(int Function(int x, int y) colorAt) {
  final bytes = Uint8List(_across * _tall * 4);
  for (var y = 0; y < _tall; y++) {
    for (var x = 0; x < _across; x++) {
      final rgb = colorAt(x, y);
      bytes.setAll((y * _across + x) * 4, [
        rgb >> 16 & 255,
        rgb >> 8 & 255,
        rgb & 255,
        255,
      ]);
    }
  }
  return bytes;
}

/// The light's average colour around a spot, given as shares of its size.
(double, double, double) _at(Uint8List light, double x, double y) {
  var r = 0.0, g = 0.0, b = 0.0;
  const reach = 5;
  final cx = (x * (ArtLight.width - 1)).round().clamp(
    reach,
    ArtLight.width - 1 - reach,
  );
  final cy = (y * (ArtLight.height - 1)).round().clamp(
    reach,
    ArtLight.height - 1 - reach,
  );
  for (var dy = -reach; dy <= reach; dy++) {
    for (var dx = -reach; dx <= reach; dx++) {
      final at = ((cy + dy) * ArtLight.width + cx + dx) * 4;
      r += light[at];
      g += light[at + 1];
      b += light[at + 2];
    }
  }
  const n = (2 * reach + 1) * (2 * reach + 1);
  return (r / n, g / n, b / n);
}

Uint8List _paint(int Function(int x, int y) colorAt) => ArtLight.paint(
  _picture(colorAt),
  _across,
  const ui.Rect.fromLTWH(0, 0, 1, 1),
);

void main() {
  // where the picture's own edge is, a little beside it
  const beside = 1 - ArtLight.artShare - 0.05;

  test('starts as the page\'s ground, so it has no edge', () {
    final light = _paint((x, y) => 0x30A040);
    for (final y in [0.0, 0.5, 1.0]) {
      final (r, g, b) = _at(light, 0, y);
      expect(r, closeTo(Tokens.ground.r * 255, 1.5));
      expect(g, closeTo(Tokens.ground.g * 255, 1.5));
      expect(b, closeTo(Tokens.ground.b * 255, 1.5));
    }
  });

  test('takes each height\'s own colour from the picture', () {
    final light = _paint((x, y) => y < _tall / 2 ? 0x2060D0 : 0x30A040);
    final (_, topGreen, topBlue) = _at(light, beside, 0.1);
    final (_, footGreen, footBlue) = _at(light, beside, 0.9);
    expect(topBlue, greaterThan(topGreen + 10));
    expect(footGreen, greaterThan(footBlue + 10));
  });

  test('a strong colour leads a grey picture', () {
    // one pixel in four is red, the rest a flat grey
    final light = _paint((x, y) => x.isEven && y.isEven ? 0xD02020 : 0x808080);
    final (r, g, b) = _at(light, beside, 0.5);
    expect(r, greaterThan(g + 40));
    expect(r, greaterThan(b + 40));
  });

  test('a white picture never makes the page bright beside it', () {
    final light = _paint((x, y) => 0xFFFFFF);
    final (r, g, b) = _at(light, beside, 0.5);
    for (final channel in [r, g, b]) {
      // white text on it keeps well over 7:1
      expect(channel, lessThan(70));
    }
  });

  test('a neon picture comes out calm', () {
    final light = _paint((x, y) => 0xFF00FF);
    final (r, g, _) = _at(light, beside, 0.5);
    expect(r - g, inInclusiveRange(10, 90));
  });

  test('nothing for a file that is not a picture', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final look = PictureLook(
      file: File('missing.png'),
      width: 10,
      height: 15,
      rows: const [],
    );
    expect(await ArtLight.read(look, 1, Palette.dark), isNull);
  });
}
