import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/soft_picture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory folder;

  setUp(() => folder = Directory.systemTemp.createTempSync('konsou_soft'));
  tearDown(() => folder.deleteSync(recursive: true));

  // upright stripes, 16 of them light and 16 dark
  Future<File> drawStripes() async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)
      ..drawColor(const ui.Color(0xFF000000), ui.BlendMode.src);
    for (var i = 0; i < 16; i++) {
      canvas.drawRect(
        ui.Rect.fromLTWH(i * 40, 0, 20, 360),
        ui.Paint()..color = const ui.Color(0xFFFFFFFF),
      );
    }
    final image = await recorder.endRecording().toImage(640, 360);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return File('${folder.path}/stripes.png')
      ..writeAsBytesSync(png!.buffer.asUint8List());
  }

  // the lightest less the darkest along its middle
  Future<int> readContrast(ui.Image image) async {
    final data = (await image.toByteData())!;
    final row = [
      for (var x = 40; x < image.width - 40; x++)
        data.getUint8((image.height ~/ 2 * image.width + x) * 4),
    ]..sort();
    return row.last - row.first;
  }

  test(
    'a cover loses its shapes, and a sharp picture only its small detail',
    () async {
      final file = await drawStripes();
      final slight = (await drawSoftPicture(file, Softness.slight))!;
      final full = (await drawSoftPicture(file, Softness.full))!;
      for (final image in [slight, full]) {
        expect((image.width, image.height), (320, 180));
      }
      expect(await readContrast(slight), greaterThan(200));
      expect(await readContrast(full), lessThan(90));
    },
  );

  test('a file that is no picture gives none', () async {
    final file = File('${folder.path}/no.png')
      ..writeAsBytesSync(Uint8List.fromList([1, 2, 3]));
    expect(await drawSoftPicture(file, Softness.slight), isNull);
  });
}
