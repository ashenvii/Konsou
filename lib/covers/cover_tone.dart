import 'dart:io';
import 'dart:math' show max, min;
import 'dart:typed_data';

import '../components/picture_crop.dart';

/// The colour a cover gives the Detail page: the most common colour in it,
/// not an average, which turns most covers brown or grey. A cover with too
/// little colour has none, and the page uses garnet.
///
/// This is the cover's own colour; how light it is drawn is the page's call.
abstract final class CoverTone {
  /// The size a cover is shrunk to before it is read, about its own shape.
  static const width = 32;
  static const height = 48;

  /// A pixel has real colour when its red, green and blue are this far apart.
  static const minSpread = 30;

  /// A colour needs this share of the cover to win, so a small logo or an
  /// eye on a grey cover does not tint the page (owner, 2026-12-11).
  static const minShare = 0.05;

  // similar colours are grouped by the top bits of each channel: 3 bits
  // makes 8 steps of 32 per channel
  static const _shift = 5;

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
      final group = (r >> _shift) << 6 | (g >> _shift) << 3 | b >> _shift;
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
}
