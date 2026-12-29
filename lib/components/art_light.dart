import 'dart:async';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../design/palette.dart';
import '../design/tokens.dart';
import 'picture_crop.dart';

/// The light a title's picture throws on the page beside it: the picture's own
/// strong colours, row by row, falling into the ground. Its right part,
/// [artShare], lies under the picture, so there is no seam where the picture
/// fades out.
///
/// Colours are mixed in OKLab, where halfway between two colours is not grey,
/// and a spot is led by its strong colours, not the average, which most covers
/// turn brown.
abstract final class ArtLight {
  /// The size it is painted at. It is soft, so it is drawn larger than this.
  static const width = 560;
  static const height = 260;

  /// How much of its width lies under the picture.
  static const artShare = 1 / (1 + _reach);

  // how far it reaches past the picture's edge, in widths of the picture
  static const _reach = 1.36;

  // the grid the picture's colours are read into, and the one the light is
  // worked out on before it is drawn out smooth
  static const _across = 24;
  static const _down = 28;
  static const _columns = 72;
  static const _rows = 36;

  /// The light of [look]'s picture as it is cropped to a box of [shape]
  /// (width over height), in [palette]. Null when the file is not a picture.
  static Future<ui.Image?> read(
    PictureLook look,
    double shape,
    Palette palette,
  ) async {
    final small = await shrinkPicture(look.file, width: _across * 4);
    if (small == null) return null;
    final rgba = small.rgba;
    final crop = _cropOf(look, shape);
    final pixels = await Isolate.run(() {
      // an isolate starts with statics of its own
      Tokens.palette = palette;
      return paint(rgba, _across * 4, crop);
    });
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      pixels,
      width,
      height,
      ui.PixelFormat.rgba8888,
      done.complete,
    );
    return done.future;
  }

  // the part of the picture that shows, as shares of its size
  static ui.Rect _cropOf(PictureLook look, double shape) {
    final own = look.width / look.height;
    if (own >= shape) {
      final share = shape / own;
      return ui.Rect.fromLTWH((1 - share) / 2, 0, share, 1);
    }
    final share = own / shape;
    final at = findCropAlignment(
      look.rows,
      ui.Size(look.width.toDouble(), look.height.toDouble()),
      ui.Size(shape, 1),
    );
    return ui.Rect.fromLTWH(0, (1 - share) * (at.y + 1) / 2, 1, share);
  }

  /// The light's pixels, [width] by [height], for the part [crop] of a small
  /// copy [across] wide.
  static Uint8List paint(Uint8List rgba, int across, ui.Rect crop) {
    final ground = Tokens.ground.toARGB32();
    final spots = _readSpots(rgba, across, crop);
    final base = _toLab(ground >> 16 & 255, ground >> 8 & 255, ground & 255);
    final field = [
      for (var i = 0; i < _columns; i++)
        ..._lightColumn(
          spots,
          i / (_columns - 1) * (1 + _reach) - _reach,
          base,
        ),
    ];
    return _drawSmooth(field);
  }

  // the picture's colours on a grid, each cell led by its strongest
  static List<_Lab> _readSpots(Uint8List rgba, int across, ui.Rect crop) {
    final tall = rgba.length ~/ 4 ~/ across;
    const each = 3;
    return [
      for (var j = 0; j < _down; j++)
        for (var i = 0; i < _across; i++)
          () {
            var l = 0.0, a = 0.0, b = 0.0, sum = 0.0;
            for (var s = 0; s < each * each; s++) {
              final u =
                  crop.left + crop.width * (i + (s % each) / each) / _across;
              final v =
                  crop.top + crop.height * (j + (s ~/ each) / each) / _down;
              final x = (u * across).floor().clamp(0, across - 1);
              final y = (v * tall).floor().clamp(0, tall - 1);
              final at = (y * across + x) * 4;
              final p = _toLab(rgba[at], rgba[at + 1], rgba[at + 2]);
              final weight = 0.004 + pow(p.chroma, 1.5);
              l += p.l * weight;
              a += p.a * weight;
              b += p.b * weight;
              sum += weight;
            }
            return _Lab(l / sum, a / sum, b / sum);
          }(),
    ];
  }

  // one column of the light, top to bottom, [e] widths of the picture from
  // its edge: below 0 beside it, above 0 under it. The further off, the more
  // of the picture it mixes
  static List<_Lab> _lightColumn(List<_Lab> spots, double e, _Lab base) {
    final radius = max(1.0, (0.17 + max(0.0, -e) * 0.3) * _across);
    final middle = e.abs() * _across - 0.5;
    double near(double apart) => exp(-apart * apart / (2 * radius * radius));
    // across first, then down
    final rows = [
      for (var j = 0; j < _down; j++)
        () {
          var l = 0.0, a = 0.0, b = 0.0, sum = 0.0;
          for (var i = 0; i < _across; i++) {
            final p = spots[j * _across + i];
            final weight = near(i - middle) * (0.02 + p.chroma);
            l += p.l * weight;
            a += p.a * weight;
            b += p.b * weight;
            sum += weight;
          }
          return (l, a, b, sum);
        }(),
    ];
    // where it starts, and full just under the picture's edge
    final strength = easeFlat((e + _reach) / (_reach + 0.26));
    return [
      for (var y = 0; y < _rows; y++)
        () {
          final at = y / (_rows - 1) * _down - 0.5;
          var l = 0.0, a = 0.0, b = 0.0, sum = 0.0;
          for (var j = 0; j < _down; j++) {
            final weight = near(j - at);
            final (rl, ra, rb, rs) = rows[j];
            l += rl * weight;
            a += ra * weight;
            b += rb * weight;
            sum += rs * weight;
          }
          final own = _Lab(l / sum, a / sum, b / sum);
          // words lie on it, so in Dark it stays dark and in White it stays
          // light
          final lit = own.at(
            Tokens.isLight
                ? max(0.8 + own.l * 0.2, Tokens.artLightness)
                : min(own.l * 0.8, Tokens.artLightness),
          );
          return base.mix(lit, strength);
        }(),
    ];
  }

  // the grid drawn out smooth, with a fine grain that keeps slow fades on a
  // dark ground from showing steps
  static Uint8List _drawSmooth(List<_Lab> field) {
    final out = Uint8List(width * height * 4);
    final grain = Random(7);
    var n = 0;
    for (var y = 0; y < height; y++) {
      final down = y / (height - 1) * (_rows - 1);
      final j = min(_rows - 2, down.floor());
      for (var x = 0; x < width; x++) {
        final along = x / (width - 1) * (_columns - 1);
        final i = min(_columns - 2, along.floor());
        final top = field[i * _rows + j].mix(
          field[(i + 1) * _rows + j],
          along - i,
        );
        final foot = field[i * _rows + j + 1].mix(
          field[(i + 1) * _rows + j + 1],
          along - i,
        );
        final (r, g, b) = top.mix(foot, down - j).toRgb();
        final speck = (grain.nextDouble() + grain.nextDouble() - 1) * 2.2;
        out[n++] = (r + speck).round().clamp(0, 255);
        out[n++] = (g + speck).round().clamp(0, 255);
        out[n++] = (b + speck).round().clamp(0, 255);
        out[n++] = 255;
      }
    }
    return out;
  }

  /// [x] from 0 to 1 eased so it starts and ends flat: a fade that sets off at
  /// once shows its start as a line.
  static double easeFlat(double x) {
    final t = x.clamp(0.0, 1.0);
    return t * t * t * (t * (6 * t - 15) + 10);
  }

  static _Lab _toLab(int red, int green, int blue) {
    double linear(int channel) {
      final v = channel / 255;
      return v <= 0.04045
          ? v / 12.92
          : pow((v + 0.055) / 1.055, 2.4).toDouble();
    }

    double root(double v) => pow(v, 1 / 3).toDouble();
    final r = linear(red), g = linear(green), b = linear(blue);
    final l = root(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
    final m = root(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
    final s = root(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
    return _Lab(
      0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
      1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
      0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
    );
  }
}

// a colour in OKLab (Ottosson)
class _Lab {
  const _Lab(this.l, this.a, this.b);

  final double l;
  final double a;
  final double b;

  double get chroma => sqrt(a * a + b * b);

  _Lab mix(_Lab to, double t) =>
      _Lab(l + (to.l - l) * t, a + (to.a - a) * t, b + (to.b - b) * t);

  // the same hue at another lightness, calmer, and never neon
  _Lab at(double lightness) {
    final own = max(chroma, 1e-6);
    final by = min(own * 0.75, Tokens.artChroma) / own;
    return _Lab(lightness, a * by, b * by);
  }

  (double, double, double) toRgb() {
    double cube(double v) => v * v * v;
    final lm = cube(l + 0.3963377774 * a + 0.2158037573 * b);
    final mm = cube(l - 0.1055613458 * a - 0.0638541728 * b);
    final sm = cube(l - 0.0894841775 * a - 1.2914855480 * b);
    double channel(double linear) {
      final v = linear.clamp(0.0, 1.0);
      return 255 *
          (v <= 0.0031308 ? v * 12.92 : 1.055 * pow(v, 1 / 2.4) - 0.055);
    }

    return (
      channel(4.0767416621 * lm - 3.3077115913 * mm + 0.2309699292 * sm),
      channel(-1.2684380046 * lm + 2.6097574011 * mm - 0.3413193965 * sm),
      channel(-0.0041960863 * lm - 0.7034186147 * mm + 1.7076147010 * sm),
    );
  }
}
