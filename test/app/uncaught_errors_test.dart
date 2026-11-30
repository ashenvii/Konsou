import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/net/log.dart';
import 'package:konsou/app/uncaught_errors.dart';

void main() {
  late Directory folder;
  late FlutterExceptionHandler? savedFlutterHandler;
  late ErrorCallback? savedPlatformHandler;

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('konsou_uncaught_');
    savedFlutterHandler = FlutterError.onError;
    savedPlatformHandler = PlatformDispatcher.instance.onError;
    FlutterError.onError = (_) {};
    await openLog(folder);
    logUncaughtErrors();
  });

  tearDown(() async {
    await closeLog();
    FlutterError.onError = savedFlutterHandler;
    PlatformDispatcher.instance.onError = savedPlatformHandler;
    folder.deleteSync(recursive: true);
  });

  String written() => File(
    '${folder.path}${Platform.pathSeparator}logs${Platform.pathSeparator}latest.log',
  ).readAsStringSync();

  test('a framework error is logged with its stack', () async {
    FlutterError.onError!(
      FlutterErrorDetails(
        exception: StateError('bad build'),
        stack: StackTrace.current,
      ),
    );
    await closeLog();
    expect(written(), contains('SEVERE  flutter'));
    expect(written(), contains('Bad state: bad build'));
  });

  test(
    'an error outside the framework is logged and counted handled',
    () async {
      final handled = PlatformDispatcher.instance.onError!(
        StateError('async failure'),
        StackTrace.current,
      );
      await closeLog();
      expect(handled, isTrue);
      expect(written(), contains('SEVERE  uncaught'));
      expect(written(), contains('Bad state: async failure'));
    },
  );
}
