import 'dart:typed_data';
import 'dart:ui' as ui;

/// The two cover sizes MAL serves.
enum CoverSize { medium, large }

/// How many pixels wide MAL's medium file is.
const _mediumCoverWidth = 225;

/// The smallest file that is still sharp where the cover is drawn: medium
/// while it fits, large once the screen needs more pixels.
CoverSize chooseCoverSize({
  required double drawnWidth,
  required double pixelRatio,
}) => drawnWidth * pixelRatio > _mediumCoverWidth
    ? CoverSize.large
    : CoverSize.medium;

// a cover is about 1.4 times as tall as it is wide, a trailer still 0.56
const _leastCoverShape = 1.2;

/// Whether a picture is too low to fill a cover's box without being blown up.
/// MAL gives a title with no poster yet a wide still, whose medium file is
/// only 127 pixels tall. False when [bytes] are not a picture.
Future<bool> isTooLowForCover(Uint8List bytes) async {
  ui.ImmutableBuffer? buffer;
  ui.ImageDescriptor? picture;
  try {
    buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    picture = await ui.ImageDescriptor.encoded(buffer);
    return picture.height < picture.width * _leastCoverShape;
  } on Exception {
    return false;
  } finally {
    picture?.dispose();
    buffer?.dispose();
  }
}

/// Whether two of MAL's links lead to the same picture. MAL gives one as jpg on
/// one day and as webp on another, and its large file has an l after the
/// number.
bool isSamePicture(String url, String other) =>
    _dropEnding(url) == _dropEnding(other);

// [malCoverJoin] drops the same letters
String _dropEnding(String url) => url.replaceFirst(RegExp(r'[a-z.]+$'), '');
