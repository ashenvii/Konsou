import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

/// A picture on disk with what it takes to crop it well: its size and how
/// much detail each row has, read once from a small copy.
class PictureLook {
  const PictureLook({
    required this.file,
    required this.width,
    required this.height,
    required this.rows,
  });

  final File file;
  final int width;
  final int height;

  /// Its width over its height.
  double get shape => width / height;
  bool get isWide => width > height;

  /// Detail per row, top to bottom, of a [sampleWidth] wide copy.
  final List<double> rows;

  /// How wide the copy is that the rows are read from.
  static const sampleWidth = 48;

  /// Reads [file]'s size and rows. Null when it is not a picture.
  static Future<PictureLook?> read(File file) async {
    final picture = await shrinkPicture(file, width: sampleWidth);
    if (picture == null) return null;
    return PictureLook(
      file: file,
      width: picture.width,
      height: picture.height,
      rows: measureRowDetail(
        picture.rgba,
        sampleWidth,
        picture.rgba.length ~/ 4 ~/ sampleWidth,
      ),
    );
  }
}

/// [file] decoded to a small copy [width] wide, and [height] tall or to its
/// own shape, by the engine away from the UI thread: the picture's full size
/// and the copy's RGBA pixels. Null when it is not a picture.
Future<({int width, int height, Uint8List rgba})?> shrinkPicture(
  File file, {
  required int width,
  int? height,
}) async {
  final small = await decodeSmall(file, width: width, height: height);
  if (small == null) return null;
  try {
    final data = await small.image.toByteData();
    if (data == null) return null;
    return (
      width: small.width,
      height: small.height,
      rgba: data.buffer.asUint8List(),
    );
  } on Exception {
    return null;
  } finally {
    small.image.dispose();
  }
}

/// [shrinkPicture]'s copy as an image, which the caller disposes, with the
/// picture's full size.
Future<({int width, int height, ui.Image image})?> decodeSmall(
  File file, {
  required int width,
  int? height,
}) async {
  ui.ImmutableBuffer? buffer;
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  try {
    buffer = await ui.ImmutableBuffer.fromFilePath(file.path);
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    codec = await descriptor.instantiateCodec(
      targetWidth: width,
      targetHeight: height,
    );
    return (
      width: descriptor.width,
      height: descriptor.height,
      image: (await codec.getNextFrame()).image,
    );
  } on Exception {
    return null;
  } finally {
    codec?.dispose();
    descriptor?.dispose();
    buffer?.dispose();
  }
}

/// How much each row of an RGBA picture changes, across and down: busy rows
/// (faces, lettering) score high, flat sky and fills low.
List<double> measureRowDetail(Uint8List rgba, int width, int height) {
  double light(int x, int y) {
    final i = (y * width + x) * 4;
    return 0.299 * rgba[i] + 0.587 * rgba[i + 1] + 0.114 * rgba[i + 2];
  }

  return [
    for (var y = 0; y < height - 1; y++)
      () {
        var sum = 0.0;
        for (var x = 0; x < width - 1; x++) {
          final here = light(x, y);
          sum +=
              (light(x + 1, y) - here).abs() + (light(x, y + 1) - here).abs();
        }
        return sum;
      }(),
  ];
}

// a band lower down must have this much more detail to win over one at the
// top, where faces and titles usually are
const _topLean = 0.35;

/// Where a picture of [picture] size sits in a [box] it covers: the band
/// with the most detail, leaning toward the top. Centred when the picture is
/// wider than the box, since then it is cropped at the sides instead.
Alignment findCropAlignment(List<double> rows, Size picture, Size box) {
  if (rows.isEmpty || picture.isEmpty || box.isEmpty) return Alignment.center;
  final drawnHeight = box.width * picture.height / picture.width;
  final share = box.height / drawnHeight;
  if (share >= 1) return Alignment.center;
  final window = (share * rows.length).round().clamp(1, rows.length);
  var best = 0;
  var bestScore = double.negativeInfinity;
  var sum = 0.0;
  for (var i = 0; i < rows.length; i++) {
    sum += rows[i];
    if (i >= window) sum -= rows[i - window];
    if (i < window - 1) continue;
    final start = i - window + 1;
    final score = sum * (1 - _topLean * start / rows.length);
    if (score > bestScore) {
      bestScore = score;
      best = start;
    }
  }
  final room = rows.length - window;
  if (room <= 0) return Alignment.center;
  return Alignment(0, best / room * 2 - 1);
}

/// Where the whole of a picture lies when it covers [box], cropped as
/// [findCropAlignment] says.
Rect placeCropped(PictureLook look, Rect box) {
  final size = Size(look.width.toDouble(), look.height.toDouble());
  final fitted = applyBoxFit(BoxFit.cover, size, box.size).source;
  final scale = box.width / fitted.width;
  return findCropAlignment(
    look.rows,
    size,
    box.size,
  ).inscribe(size * scale, box);
}
