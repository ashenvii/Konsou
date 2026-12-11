import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/covers/cover_tone.dart';

/// A shrunk cover's pixels: [parts] colours, each filling that many pixels,
/// in order, then grey to the full size.
Uint8List _pixels(List<(int, int)> parts, {int grey = 0x808080}) {
  const count = CoverTone.width * CoverTone.height;
  final bytes = Uint8List(count * 4);
  var at = 0;
  void put(int rgb) {
    bytes
      ..[at * 4] = rgb >> 16 & 0xFF
      ..[at * 4 + 1] = rgb >> 8 & 0xFF
      ..[at * 4 + 2] = rgb & 0xFF
      ..[at * 4 + 3] = 0xFF;
    at++;
  }

  for (final (rgb, pixels) in parts) {
    for (var i = 0; i < pixels; i++) {
      put(rgb);
    }
  }
  while (at < count) {
    put(grey);
  }
  return bytes;
}

int _share(double share) =>
    (CoverTone.width * CoverTone.height * share).round();

void main() {
  group('picking the tone', () {
    test('the most common colour wins, not an average of them', () {
      // red and green averaged would be a muddy brown, which is neither
      final tone = CoverTone.pick(
        _pixels([(0xC03030, _share(0.6)), (0x30C030, _share(0.4))]),
      );
      expect(tone, 0xC03030);
    });

    test('grey pixels never win, however many there are', () {
      final tone = CoverTone.pick(_pixels([(0x2050D0, _share(0.2))]));
      expect(tone, 0x2050D0);
    });

    test('similar colours count together and give their middle', () {
      // two blues a few steps apart are one group, and outnumber the red
      final tone = CoverTone.pick(
        _pixels([
          (0x2040C0, _share(0.2)),
          (0x2848C8, _share(0.2)),
          (0xC02020, _share(0.3)),
        ]),
      );
      expect(tone, 0x2444C4);
    });

    test('a grey cover has no tone', () {
      expect(CoverTone.pick(_pixels([])), isNull);
    });

    test('a colour that barely leaves grey does not count', () {
      // a spread of 20 across red, green and blue is still grey
      final tone = CoverTone.pick(_pixels([(0x8A8076, _share(0.9))]));
      expect(tone, isNull);
    });

    test('a small spot of colour on a grey cover is not enough', () {
      // a logo or an eye: under 5% of the cover
      final tone = CoverTone.pick(_pixels([(0xD02020, _share(0.04))]));
      expect(tone, isNull);
    });

    test('a colour on 5% of the cover is enough', () {
      final tone = CoverTone.pick(_pixels([(0xD02020, _share(0.05))]));
      expect(tone, 0xD02020);
    });

    test('see-through pixels are left out', () {
      final bytes = _pixels([(0x20A040, _share(0.3))]);
      for (var i = _share(0.3); i < CoverTone.width * CoverTone.height; i++) {
        bytes[i * 4 + 3] = 0;
      }
      expect(CoverTone.pick(bytes), 0x20A040);
    });
  });

  testWidgets('a cover file is shrunk and read', (tester) async {
    await tester.runAsync(() async {
      final folder = Directory.systemTemp.createTempSync('konsou_tone');
      addTearDown(() => folder.deleteSync(recursive: true));
      final file = File('${folder.path}${Platform.pathSeparator}cover.png');
      // a large cover: orange over two thirds, black under it
      final recorder = ui.PictureRecorder();
      Canvas(recorder)
        ..drawRect(
          const Rect.fromLTWH(0, 0, 225, 220),
          Paint()..color = const Color(0xFFE07020),
        )
        ..drawRect(
          const Rect.fromLTWH(0, 220, 225, 98),
          Paint()..color = const Color(0xFF000000),
        );
      final image = await recorder.endRecording().toImage(225, 318);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      file.writeAsBytesSync(png!.buffer.asUint8List());

      expect(await CoverTone.read(file), 0xE07020);
      expect(await CoverTone.read(File('${folder.path}/missing.png')), isNull);
    });
  });
}
