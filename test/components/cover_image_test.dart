import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/cover_image.dart';
import 'package:konsou/components/skeleton.dart';
import 'package:konsou/design/tokens.dart';

import '../support/pump_widget.dart';

void main() {
  testWidgets('without a file it is a blank square, 2:3', (tester) async {
    await pumpWidget(tester, const CoverImage(width: 40));
    expect(tester.getSize(find.byType(CoverImage)), const Size(40, 60));
    expect(find.byType(Image), findsNothing);
    expect(fillOf(tester, find.byType(CoverImage)), Tokens.keyCapSlab);
  });

  testWidgets('with a file it draws that file at the same size', (
    tester,
  ) async {
    final folder = Directory.systemTemp.createTempSync('konsou_cover_image');
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = File('${folder.path}/1.webp')..writeAsBytesSync([1, 2, 3]);
    await pumpWidget(tester, CoverImage(width: 168, file: file));
    expect(tester.getSize(find.byType(CoverImage)), const Size(168, 252));
    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as ResizeImage).imageProvider, isA<FileImage>());
  });

  testWidgets('whole shows the picture uncropped', (tester) async {
    await pumpWidget(
      tester,
      CoverImage.whole(width: 300, height: 300, file: File('none.webp')),
    );
    expect(tester.widget<Image>(find.byType(Image)).fit, BoxFit.contain);
  });

  test('the height is one and a half widths', () {
    expect(CoverImage.heightFor(200), 300);
  });

  testWidgets('it decodes in steps, so a resize by a few pixels decodes '
      'nothing new', (tester) async {
    final folder = Directory.systemTemp.createTempSync('konsou_cover_step');
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = File('${folder.path}/1.webp')..writeAsBytesSync([1, 2, 3]);
    int? decodedAt(double width) {
      final image = tester.widget<Image>(find.byType(Image));
      return (image.image as ResizeImage).height;
    }

    await pumpWidget(tester, CoverImage(width: 168, file: file));
    final at168 = decodedAt(168);
    await pumpWidget(tester, CoverImage(width: 170, file: file));
    expect(decodedAt(170), at168);
    expect(at168! % 96, 0);
    expect(at168, greaterThanOrEqualTo(252));
  });

  testWidgets('it is decoded no smaller than drawn and never over 1.39 times', (
    tester,
  ) async {
    final folder = Directory.systemTemp.createTempSync('konsou_cover_sharp');
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = File('${folder.path}/1.webp')..writeAsBytesSync([1, 2, 3]);
    for (final ratio in [1.0, 1.25, 2.0, 2.625, 3.0]) {
      for (var width = 24.0; width <= 300; width += 7) {
        await pumpWidget(
          tester,
          MediaQuery(
            data: MediaQueryData(devicePixelRatio: ratio),
            child: CoverImage(width: width, file: file),
          ),
        );
        final image = tester.widget<Image>(find.byType(Image));
        // by height, so a wide still fills the box at its own sharpness too
        final decoded = (image.image as ResizeImage).height!;
        expect(
          decoded / (width * 3 / 2 * ratio),
          inInclusiveRange(1, 1.39),
          reason: '$width at $ratio',
        );
      }
    }
  });

  testWidgets('once drawn, a new size or a lookup in flight keeps the '
      'picture instead of blanking it', (tester) async {
    final folder = Directory.systemTemp.createTempSync('konsou_cover_keep');
    addTearDown(() => folder.deleteSync(recursive: true));
    // a one pixel png
    final file = File('${folder.path}/1.png')
      ..writeAsBytesSync(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhf'
          'DwAChwGA60e6kgAAAABJRU5ErkJggg==',
        ),
      );
    const key = ValueKey(1);
    bool showsPicture() => find
        .byType(RawImage)
        .evaluate()
        .any((element) => (element.widget as RawImage).image != null);

    Future<void> draw(Widget cover) async {
      await pumpWidget(tester, cover);
      for (var i = 0; i < 20 && !showsPicture(); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }
    }

    await draw(CoverImage(key: key, width: 168, file: file));
    expect(showsPicture(), isTrue);
    // a bigger card: a new decode, the old picture stays meanwhile
    await pumpWidget(tester, CoverImage(key: key, width: 400, file: file));
    expect(showsPicture(), isTrue);
    expect(find.byType(Skeleton), findsNothing);
    // the file is being looked up again at the new size
    await pumpWidget(
      tester,
      const CoverImage(key: key, width: 400, loading: true),
    );
    expect(showsPicture(), isTrue);
    expect(find.byType(Skeleton), findsNothing);
  });
}
