import 'dart:async';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/list_files.dart';
import 'package:konsou/app/settings_providers.dart';
import 'package:konsou/app/sync_account.dart';
import 'package:konsou/app/update_providers.dart';
import 'package:konsou/components/app_button.dart';
import 'package:konsou/design/palette.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/screens/settings/settings_parts.dart';
import 'package:konsou/screens/settings/settings_screen.dart';
import 'package:konsou/sync/sync_record.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/render_png.dart';
import 'support/settings_app.dart';

/// Renders the Settings page at phone, window and wide sizes, in each state of
/// sync, with a list waiting to be added, an export that left titles out, the
/// copies open, the search, and the questions before going back to a copy and
/// before deleting the library. Does nothing in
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

  LocalCopy copy(
    DateTime time,
    int titles, {
    ListChange? before,
    CopyChanges since = (added: 0, removed: 0, watched: 0, changed: 0),
  }) => (
    file: File('none'),
    savedAt: time,
    isExtra: before != null,
    before: before,
    titles: titles,
    since: since,
  );
  final copies = [
    copy(DateTime(2026, 12, 22, 9, 12), 1241, before: ListChange.add),
    copy(
      DateTime(2026, 12, 22),
      1241,
      since: (added: 1180, removed: 0, watched: 1, changed: 0),
    ),
    copy(
      DateTime(2026, 12, 21),
      1238,
      since: (added: 1183, removed: 1, watched: 14, changed: 6),
    ),
    copy(
      DateTime(2026, 12, 9),
      1,
      since: (added: 2420, removed: 0, watched: 2204, changed: 0),
    ),
    copy(
      DateTime(2025, 11, 30),
      12197,
      since: (added: 0, removed: 9776, watched: 31408, changed: 1204),
    ),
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
    UpdateStatus? update,
    bool touch = false,
    String? startAt,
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
      update: update,
      touch: touch,
      startAt: startAt,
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
        await tester.ensureVisible(find.text('Restore').at(2));
        await tester.pump();
        await tester.tap(find.text('Restore').at(2));
      },
    );
    Future<void> askDelete() async {
      final key = find.widgetWithText(AppButton, 'Delete library...');
      await tester.ensureVisible(key);
      await tester.pump();
      await tester.pump();
      await tester.tap(key);
    }

    Future<void> typeFind(String typed) =>
        tester.enterText(find.byType(EditableText), typed);
    await shoot(
      tester,
      'pc_find',
      size: pc,
      sync: synced,
      then: () => typeFind('mal list'),
    );
    await shoot(
      tester,
      'pc_find_none',
      size: pc,
      sync: synced,
      then: () => typeFind('wallpaper'),
    );
    await shoot(
      tester,
      'pc_find_keys',
      size: pc,
      sync: synced,
      then: () => typeFind('undo'),
    );
    Future<void> pointAt(String name) async {
      await tester.ensureVisible(find.text(name));
      await tester.pump();
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: tester.getCenter(find.text(name)));
    }

    // the last row, so the highlight meets the frame's corners
    await shoot(
      tester,
      'pc_hover',
      size: pc,
      sync: synced,
      then: () => pointAt('Privacy policy'),
    );
    await shoot(tester, 'tall', size: tall, sync: synced);
    await shoot(tester, 'pc_delete', size: pc, sync: synced, then: askDelete);
    await shoot(
      tester,
      'pc_end',
      size: pc,
      sync: at(SyncPhase.stopped, yesterday, StopReason.signInAgain),
      then: () => tester.tap(find.text('About').first),
    );
    for (final (name, size, update) in [
      (
        'pc_update_ready',
        pc,
        const UpdateStatus(UpdatePhase.ready, version: '1.0.12'),
      ),
      (
        'pc_update_checked',
        pc,
        UpdateStatus(
          UpdatePhase.idle,
          checkedAt: now.subtract(const Duration(minutes: 5)),
        ),
      ),
      (
        'narrow_update_failed',
        const Size(700, 600),
        const UpdateStatus(UpdatePhase.failed),
      ),
    ]) {
      await shoot(
        tester,
        name,
        size: size,
        sync: synced,
        update: update,
        then: () => tester.tap(find.text('About').first),
      );
    }
    await shoot(
      tester,
      'phone_delete',
      size: const Size(360, 740),
      sync: synced,
      textScale: 1.6,
      then: askDelete,
    );
    const two = (here: 1238, onDrive: 19, onBoth: 12, removed: 0);
    const removed = (here: 19, onDrive: 19, onBoth: 19, removed: 1141);
    for (final (name, size, lists) in const [
      ('phone_two_lists', Size(360, 740), two),
      ('phone_two_lists_side', Size(740, 360), two),
      ('pc_two_lists', pc, two),
      ('phone_removed', Size(360, 740), removed),
      ('phone_removed_side', Size(740, 360), removed),
      ('pc_removed', pc, removed),
    ]) {
      await shoot(
        tester,
        name,
        size: size,
        sync: at(SyncPhase.off, null),
        then: () async => unawaited(
          ProviderScope.containerOf(tester.element(find.byType(SettingsScreen)))
              .read(joinQuestionProvider.notifier)
              .ask(lists),
        ),
      );
    }
    await shoot(
      tester,
      'phone_find',
      size: const Size(390, 844),
      sync: synced,
      then: () => typeFind('copy'),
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

  // Auto is where the part is longest
  testWidgets('render the appearance part', (tester) async {
    addTearDown(() => Tokens.palette = Palette.dark);
    for (final (way, size, textScale, touch) in [
      ('pc', pc, 1.0, false),
      ('narrow', const Size(500, 756), 1.0, false),
      ('phone', const Size(360, 740), 1.0, true),
      ('phone_side', const Size(740, 360), 1.0, true),
      ('phone_large', const Size(360, 1000), 2.0, true),
    ]) {
      for (final picked in ['White', 'Auto']) {
        SharedPreferences.setMockInitialValues({});
        Tokens.palette = Palette.dark;
        await shoot(
          tester,
          'appearance_${way}_${picked.toLowerCase()}',
          size: size,
          textScale: textScale,
          touch: touch,
          startAt: appearancePartLabel,
          then: () async {
            await tester.pump();
            await tester.pump();
            await tester.tap(find.text(picked));
          },
        );
      }
    }
  }, skip: folder == null);
}
