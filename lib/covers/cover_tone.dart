import 'dart:io';
import 'dart:math' show atan2, cos, max, min, pi, pow, sin, sqrt;
import 'dart:typed_data';
import 'dart:ui' show Color;

import '../components/picture_crop.dart';
import '../design/tokens.dart';

/// The tone a Detail page draws: its colour, whether it sits near garnet's
/// hue and is drawn at half, and whether it was worked out just now, so it
/// fades in rather than being there from the start.
typedef PageTone = ({Color color, bool nearPop, bool fresh});

/// The colour a cover gives the Detail page: the most common colour in it,
/// not an average, which turns most covers brown or grey. A cover with too
/// little colour has none, and the page draws no tint.
///
/// [read] and [pick] give the cover's own colour; [forPage] evens it out for
/// the page.
abstract final class CoverTone {
  /// The size a cover is shrunk to before it is read, about its own shape.
  static const width = 32;
  static const height = 48;

  /// A pixel has real colour when its red, green and blue are this far apart.
  static const minSpread = 30;

  /// A colour needs this share of the cover to win, so a small logo or an
  /// eye on a grey cover does not tint the page (owner, 2026-12-11).
  static const minShare = 0.05;

  // similar colours are grouped by hue, in slices this many degrees wide;
  // the page keeps only a tone's hue, so lightness does not split a group
  static const _hueSlice = 30;

  /// The tone of [file], as 0xRRGGBB. Null when it has too little colour, or
  /// is not a picture.
  static Future<int?> read(File file) async {
    final cover = await shrinkPicture(file, width: width, height: height);
    return cover == null ? null : pick(cover.rgba);
  }

  /// The tone of a shrunk cover's [rgba] pixels, as 0xRRGGBB, or null.
  static int? pick(Uint8List rgba) {
    final counts = <int, int>{};
    final sums = <int, (int, int, int)>{};
    var opaque = 0;
    for (var i = 0; i + 3 < rgba.length; i += 4) {
      if (rgba[i + 3] < 128) continue;
      opaque++;
      final r = rgba[i], g = rgba[i + 1], b = rgba[i + 2];
      if (max(r, max(g, b)) - min(r, min(g, b)) < minSpread) continue;
      final group = _hueOf(r, g, b) ~/ _hueSlice;
      counts[group] = (counts[group] ?? 0) + 1;
      final (sr, sg, sb) = sums[group] ?? (0, 0, 0);
      sums[group] = (sr + r, sg + g, sb + b);
    }
    int? best;
    for (final MapEntry(key: group, value: count) in counts.entries) {
      if (best == null || count > counts[best]!) best = group;
    }
    if (best == null || counts[best]! < opaque * minShare) return null;
    final count = counts[best]!;
    final (r, g, b) = sums[best]!;
    int middle(int sum) => (sum / count).round();
    return middle(r) << 16 | middle(g) << 8 | middle(b);
  }

  // the hue of an sRGB colour with some spread, in degrees from 0 to 360
  static int _hueOf(int r, int g, int b) {
    final top = max(r, max(g, b));
    final spread = top - min(r, min(g, b));
    final double sixth;
    if (top == r) {
      sixth = (g - b) / spread;
    } else if (top == g) {
      sixth = 2 + (b - r) / spread;
    } else {
      sixth = 4 + (r - g) / spread;
    }
    return ((sixth * 60) % 360).floor();
  }

  /// The colour the page draws for a cover's [tone] (0xRRGGBB): its hue at
  /// one lightness and no more than a set chroma, so a navy cover and a pale
  /// pink one tint the page alike and none glows neon (OKLCH, the council,
  /// owner, 2026-12-11). A dull cover stays dull. Null when the tone is too
  /// grey to read as colour, for a page with no tint.
  static ({Color color, bool nearPop})? forPage(int tone) {
    final (l, c, h) = _oklch(tone);
    if (c < Tokens.toneMinChroma) return null;
    final (_, _, popHue) = _oklch(Tokens.pop.toARGB32() & 0xFFFFFF);
    final apart = ((h - popHue).abs() % 360);
    return (
      color: _fromOklch(Tokens.toneLightness, min(c, Tokens.toneMaxChroma), h),
      nearPop: min(apart, 360 - apart) < Tokens.toneNearPopDegrees,
    );
  }

  // sRGB to OKLCH, hue in degrees (Ottosson's OKLab)
  static (double, double, double) _oklch(int rgb) {
    double linear(int channel) {
      final v = channel / 255;
      return v <= 0.04045
          ? v / 12.92
          : pow((v + 0.055) / 1.055, 2.4).toDouble();
    }

    final r = linear(rgb >> 16 & 0xFF);
    final g = linear(rgb >> 8 & 0xFF);
    final b = linear(rgb & 0xFF);
    final lm = pow(
      0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b,
      1 / 3,
    );
    final mm = pow(
      0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b,
      1 / 3,
    );
    final sm = pow(
      0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b,
      1 / 3,
    );
    final l = 0.2104542553 * lm + 0.7936177850 * mm - 0.0040720468 * sm;
    final a = 1.9779984951 * lm - 2.4285922050 * mm + 0.4505937099 * sm;
    final bb = 0.0259040371 * lm + 0.7827717662 * mm - 0.8086757660 * sm;
    final hue = atan2(bb, a) * 180 / pi;
    return (l, sqrt(a * a + bb * bb), hue < 0 ? hue + 360 : hue);
  }

  static Color _fromOklch(double l, double c, double h) {
    final a = c * cos(h * pi / 180);
    final b = c * sin(h * pi / 180);
    final lm = pow(l + 0.3963377774 * a + 0.2158037573 * b, 3);
    final mm = pow(l - 0.1055613458 * a - 0.0638541728 * b, 3);
    final sm = pow(l - 0.0894841775 * a - 1.2914855480 * b, 3);
    int channel(num linear) {
      final v = linear.clamp(0, 1).toDouble();
      final out = v <= 0.0031308 ? v * 12.92 : 1.055 * pow(v, 1 / 2.4) - 0.055;
      return (out * 255).round().clamp(0, 255);
    }

    return Color.fromARGB(
      0xFF,
      channel(4.0767416621 * lm - 3.3077115913 * mm + 0.2309699292 * sm),
      channel(-1.2684380046 * lm + 2.6097574011 * mm - 0.3413193965 * sm),
      channel(-0.0041960863 * lm - 0.7034186147 * mm + 1.7076147010 * sm),
    );
  }
}
