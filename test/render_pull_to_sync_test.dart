import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/sync_account.dart';
import 'package:konsou/gallery/library_rows_section.dart';

import 'support/phone_app.dart';
import 'support/render_png.dart';
import 'support/settings_app.dart';

class _EndlessSync extends FakeSyncAccount {
  _EndlessSync() : super(_synced, []);

  static const _synced = (
    status: SyncStatus(SyncPhase.synced, titles: 141),
    signingIn: false,
  );

  @override
  Future<void> syncNow() => Completer<void>().future;
}

/// Renders the Library as a finger pulls it down to sync. Does nothing in
/// `check`. Set KONSOU_SHOTS to an output folder and run this file.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];
  const frame = Duration(milliseconds: 16);

  for (final (way, size) in const [
    ('up', Size(360, 780)),
    ('side', Size(780, 360)),
  ]) {
    for (final layout in ['grid', 'list']) {
      testWidgets('render $layout $way', (tester) async {
        final app = await pumpPhoneApp(
          tester,
          size: size,
          bars: const EdgeInsets.only(top: 24, bottom: 16),
          rows: sampleRows,
          saved: {'library.layout': layout},
          textScale: way == 'up' ? 1 : 1.3,
          account: (_) => _EndlessSync(),
        );
        Future<void> shoot(String name) => capturePng(
          tester,
          app.shot,
          '$folder/pull_${layout}_${way}_$name.png',
        );
        final finger = await tester.startGesture(
          Offset(size.width / 2, size.height / 2),
        );
        Future<void> move(int steps) async {
          for (var i = 0; i < steps; i++) {
            await finger.moveBy(const Offset(0, 10));
            await tester.pump(frame);
          }
        }

        await move(9);
        await shoot('1_short');
        await move(20);
        await shoot('2_ready');
        await finger.up();
        for (var i = 0; i < 90; i++) {
          await tester.pump(frame);
        }
        await shoot('3_syncing');
      }, skip: folder == null);
    }
  }
}
