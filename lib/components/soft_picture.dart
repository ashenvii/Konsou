import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../design/tokens.dart';
import 'picture_crop.dart';
import 'saturation.dart';

/// How soft a picture is made to stand behind a page.
enum Softness {
  /// Only its small detail goes, for a picture as sharp as it is drawn.
  slight,

  /// Its shapes and colours are left, for a small one drawn far larger, such
  /// as a cover across a page.
  full,
}

/// A small copy of [file], blurred once by [softness], so a page that stands
/// over it blurs nothing while it scrolls. Null when it is not a picture.
Future<ui.Image?> drawSoftPicture(File file, Softness softness) async {
  final small = await decodeSmall(file, width: _width);
  if (small == null) return null;
  final image = small.image;
  final (blur, strength) = switch (softness) {
    Softness.slight => (Tokens.softBlur, 1.0),
    Softness.full => (Tokens.softCoverBlur, Tokens.softCoverSaturate),
  };
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawImage(
    image,
    Offset.zero,
    Paint()
      ..imageFilter = ui.ImageFilter.compose(
        outer: buildSaturation(strength),
        inner: ui.ImageFilter.blur(
          sigmaX: blur * _width,
          sigmaY: blur * _width,
          tileMode: TileMode.clamp,
        ),
      ),
  );
  final drawn = recorder.endRecording();
  try {
    return await drawn.toImage(image.width, image.height);
  } finally {
    drawn.dispose();
    image.dispose();
  }
}

// it is soft, so it is drawn far larger than this
const _width = 320;
