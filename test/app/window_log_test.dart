import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/design/timings.dart';
import 'package:konsou/net/log.dart';
import 'package:konsou/app/window_log.dart';

void main() {
  testWidgets(
    'the size is logged after the first frame and after a resize settles',
    (tester) async {
      final folder = Directory.systemTemp.createTempSync('konsou_window_');
      addTearDown(() => folder.deleteSync(recursive: true));
      // real file work cannot run inside the test's fake clock
      await tester.runAsync(() => openLog(folder));
      tester.view.physicalSize = const Size(1600, 900);
      tester.view.devicePixelRatio = 2;
      final windowLog = WindowLog()..start();
      addTearDown(windowLog.stop);
      await tester.pumpWidget(const SizedBox());
      tester.view.physicalSize = const Size(1000, 700);
      await tester.pump();
      await tester.pump(Timings.windowLogSettle);
      await tester.runAsync(closeLog);
      final text = File(
        '${folder.path}${Platform.pathSeparator}logs${Platform.pathSeparator}latest.log',
      ).readAsStringSync();
      expect(text, contains('window 800 x 450 at 2.0x, text 1.0x'));
      expect(text, contains('window 500 x 350 at 2.0x, text 1.0x'));
    },
  );
}
