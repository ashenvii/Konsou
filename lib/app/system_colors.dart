import 'dart:io';

import 'package:flutter/services.dart';

import '../design/tokens.dart';
import '../net/log.dart';
import '../shell/maximize_button_link.dart';

/// Channel to the Android side about the colors around the app.
const systemColorsChannel = MethodChannel('konsou/colors');

/// Gives what the system draws round the app its colors: the marks in a
/// phone's bars and what stands while Konsou starts, or the frame of a window.
/// With [asDevice] a phone starts in the colors it is itself set to.
Future<void> tintSystem({bool asDevice = false}) async {
  final colors = {
    'light': Tokens.isLight,
    'asDevice': asDevice,
    'ground': Tokens.ground.toARGB32(),
    'edge': Tokens.line.toARGB32(),
  };
  try {
    if (Platform.isAndroid) {
      _setBars();
      await systemColorsChannel.invokeMethod<void>('setColors', colors);
    } else if (Platform.isWindows) {
      await windowChannel.invokeMethod<void>('setColors', colors);
    }
  } on PlatformException catch (error) {
    log('app', 'the frame kept its colors: ${error.code}');
  } on MissingPluginException {
    log('app', 'the frame kept its colors: no such call');
  }
}

void _setBars() {
  final clear = Tokens.ground.withValues(alpha: 0);
  final marks = Tokens.isLight ? Brightness.dark : Brightness.light;
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle(
      statusBarColor: clear,
      statusBarIconBrightness: marks,
      systemNavigationBarColor: clear,
      systemNavigationBarIconBrightness: marks,
      systemNavigationBarContrastEnforced: false,
    ),
  );
}
