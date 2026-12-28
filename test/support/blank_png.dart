import 'dart:typed_data';
import 'dart:ui' as ui;

/// A real picture file of [width] by [height] pixels with nothing on it.
Future<Uint8List> blankPng(int width, int height) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder);
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}
