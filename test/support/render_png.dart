import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:konsou/design/palette.dart';
import 'package:konsou/design/tokens.dart';

import 'pump_widget.dart';

/// Loads the bundled fonts, so a rendered image shows the real type, and puts
/// the app in White when `shots` was asked for it.
Future<void> loadAppFonts() async {
  if (Platform.environment['KONSOU_PALETTE'] == 'white') {
    Tokens.palette = Palette.white;
  }
  const families = {
    'PlexSansJP': [
      'assets/fonts/IBMPlexSansJP-Regular.ttf',
      'assets/fonts/IBMPlexSansJP-Bold.ttf',
    ],
    'ChakraPetch': ['assets/fonts/ChakraPetch-SemiBold.ttf'],
    'ShareTechMono': ['assets/fonts/ShareTechMono-Regular.ttf'],
  };
  for (final MapEntry(:key, :value) in families.entries) {
    final loader = FontLoader(key);
    for (final path in value) {
      loader.addFont(rootBundle.load(path));
    }
    await loader.load();
  }
  // Flutter 3.50 tells the framework about new fonts a moment later, and the
  // frame that asks for would land after the test ends and fail it
  await TestWidgetsFlutterBinding.instance.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
}

/// Renders [child] at [size] and saves it at [path]. Returns the repaint
/// boundary's key, so a later state can be captured too (`capturePng`).
Future<GlobalKey> renderPng(
  WidgetTester tester, {
  required Widget child,
  required Size size,
  required String path,
}) async {
  setWindow(tester, size);
  final key = GlobalKey();
  await tester.pumpWidget(RepaintBoundary(key: key, child: child));
  await tester.pump(const Duration(seconds: 2));
  // a scrollbar shows its thumb one frame after the first layout
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await capturePng(tester, key, path);
  return key;
}

/// [child] in the app's type, left to right, inside a repaint boundary under
/// [key], ready for [capturePng].
Widget shotFrame(
  GlobalKey key,
  Widget child, {
  TextStyle style = const TextStyle(fontFamily: Tokens.sans),
}) => RepaintBoundary(
  key: key,
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: DefaultTextStyle(style: style, child: child),
  ),
);

/// Shows [child] in the app's fonts at [size], inside a [shotFrame] whose key
/// is returned, ready for [capturePng].
Future<GlobalKey> pumpShot(WidgetTester tester, Size size, Widget child) async {
  await loadAppFonts();
  setWindow(tester, size);
  final key = GlobalKey();
  await tester.pumpWidget(shotFrame(key, child));
  return key;
}

/// Saves what the repaint boundary under [key] shows as a PNG at [path].
Future<void> capturePng(WidgetTester tester, GlobalKey key, String path) async {
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

/// A camera for frame by frame shots: each call saves the next numbered
/// frame (f000.png, f001.png and on) of the boundary under [key] in [folder].
Future<void> Function() frameShooter(
  WidgetTester tester,
  GlobalKey key,
  String folder,
) {
  var n = 0;
  return () => capturePng(
    tester,
    key,
    '$folder/f${(n++).toString().padLeft(3, '0')}.png',
  );
}

/// Steps [count] frames of 16 ms, a shot after each.
Future<void> shootFrames(
  WidgetTester tester,
  Future<void> Function() shoot,
  int count,
) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 16));
    await shoot();
  }
}
