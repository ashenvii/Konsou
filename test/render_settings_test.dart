import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/list_files.dart';
import 'package:konsou/app/settings_providers.dart';
import 'package:konsou/app/sync_account.dart';
import 'package:konsou/sync/sync_record.dart';

import 'support/render_png.dart';
import 'support/settings_app.dart';

/// Renders the Settings page at phone, window and wide sizes, in each state of
/// sync, with a list waiting to be added, an export that left titles out, the
/// copies open and the question before going back to one. Does nothing in
/// `check`. Set KONSOU_SHOTS to an output folder and run this file.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];
  final now = DateTime(2026, 12, 22, 14, 5);
  const pc = Size(1232, 756);
  const tall = Size(1232, 2000);
  const phone = Size(390, 2500);

  SyncAccountState at(SyncPhase phase, DateTime? last, [StopReason? reason]) =>
      (
        status: SyncStatus(phase, lastSyncedAt: last, stopReason: reason),
        signingIn: false,
      );
  final synced = at(SyncPhase.synced, now.subtract(const Duration(minutes: 2)));

  LocalCopy copy(DateTime time, int titles, {bool extra = false}) =>
      (file: File('none'), savedAt: time, isExtra: extra, titles: titles);
  final copies = [
    copy(DateTime(2026, 12, 22, 9, 12), 1241, extra: true),
    copy(DateTime(2026, 12, 22), 1241),
    copy(DateTime(2026, 12, 21), 1238),
    copy(DateTime(2026, 12, 9), 1),
    copy(DateTime(2025, 11, 30), 12197),
  ];

  final chosen = (
    job: null,
    chosen: (
      fileName: 'animelist_1766412345_-_a_rather_long_account_name.xml',
      file: (record: SyncRecord(), names: const <String, String>{}, unread: 0),
      counts: (added: 1180, kept: 24, unread: 0),
    ),
    saved: null,
  );
  final saved = (
    job: null,
    chosen: null,
    saved: (
      path: 'none',
      written: 1238,
      leftOut: [
        (name: 'Yoru no Kissaten', reason: LeftOutReason.notLinked),
        (
          name: 'Kidou Senkan Nadesico: The Movie - Prince of Darkness (fan edit)',
          reason: LeftOutReason.samePage,
        ),
        for (var i = 0; i < 1300; i++)
          (name: 'Untitled import $i', reason: LeftOutReason.notLinked),
      ],
    ),
  );

  Future<void> shoot(
    WidgetTester tester,
    String name, {
    required Size size,
    SyncAccountState? sync,
    ListFilesState files = noFiles,
    double textScale = 1,
    bool streamer = false,
    bool canSave = true,
    Future<void> Function()? then,
  }) => withClock(Clock.fixed(now), () async {
    await loadAppFonts();
    final page = await pumpSettings(
      tester,
      size: size,
      sync: sync,
      files: files,
      copies: copies,
      textScale: textScale,
      streamer: streamer,
      canSave: canSave,
    );
    await then?.call();
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await capturePng(tester, page.shot, '$folder/settings_$name.png');
    // the page's clock stops with it
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('render the settings', (tester) async {
    Future<void> openCopies() async {
      await tester.ensureVisible(find.text('Show'));
      await tester.pump();
      await tester.tap(find.text('Show'));
      await tester.pump();
    }

    final yesterday = DateTime(2026, 12, 21, 21, 14);
    await shoot(tester, 'pc', size: pc, sync: synced, streamer: true);
    await shoot(
      tester,
      'pc_ask',
      size: pc,
      sync: synced,
      then: () async {
        await openCopies();
        await tester.ensureVisible(find.text('Go back to this').at(2));
        await tester.pump();
        await tester.tap(find.text('Go back to this').at(2));
      },
    );
    await shoot(
      tester,
      'tall_import',
      size: tall,
      sync: at(SyncPhase.off, null),
      files: chosen,
      then: openCopies,
    );
    await shoot(
      tester,
      'wide',
      size: const Size(2512, 1300),
      sync: at(SyncPhase.waiting, yesterday),
      files: saved,
    );
    await shoot(
      tester,
      'phone',
      size: phone,
      sync: at(SyncPhase.waiting, yesterday),
      files: saved,
      then: openCopies,
    );
    await shoot(
      tester,
      'phone_stopped',
      size: phone,
      sync: at(SyncPhase.stopped, yesterday, StopReason.signInAgain),
      files: chosen,
      canSave: false,
    );
    await shoot(
      tester,
      'phone_large_text',
      size: const Size(360, 3600),
      sync: at(SyncPhase.off, null),
      files: saved,
      textScale: 1.6,
      then: openCopies,
    );
  }, skip: folder == null);
}
