import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/load_progress.dart';
import 'package:konsou/app/load_wordmark.dart';
import 'package:konsou/app/sync_account.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/screens/settings/sync_words.dart';
import 'package:konsou/shell/app_rail.dart';
import 'package:konsou/shell/app_shell.dart';
import 'package:konsou/shell/nekomimi_logo.dart';
import 'package:konsou/shell/shell_scene.dart';
import 'package:konsou/shell/support_key.dart';
import 'package:konsou/shell/sync_cloud.dart';

import 'support/pump_widget.dart';
import 'support/render_png.dart';

/// Renders the picture behind the title bar and the rail: the smallest and a
/// wide window, unlit, while the library loads, and the heart opening and
/// closing frame by frame.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];

  Future<GlobalKey> pumpShell(
    WidgetTester tester,
    Size size, {
    required bool lit,
    LoadProgress progress = const LoadProgress(),
    SceneSeason season = SceneSeason.spring,
    bool moves = false,
    SyncCue cue = SyncCue.synced,
  }) async {
    await loadAppFonts();
    setWindow(tester, size);
    final key = GlobalKey();
    await tester.pumpWidget(
      shotFrame(
        key,
        MediaQuery(
          data: MediaQueryData(size: size),
          child: Overlay(
            initialEntries: [
              OverlayEntry(
                builder: (_) => AppShell(
                  openSupport: () {},
                  scene: ShellScene(
                    look: SceneLook(season: season, lit: lit, moves: moves),
                  ),
                  wordmark: LoadWordmark(
                    progress: progress,
                    updates: const Stream.empty(),
                  ),
                  cloud: SyncCloud(
                    cue: cue,
                    label: formatSyncTip(
                      cue,
                      SyncStatus(
                        SyncPhase.synced,
                        lastSyncedAt: DateTime(2026),
                      ),
                      DateTime(2026, 1, 1, 0, 2),
                    ),
                    keys: 'F5',
                    onPressed: () {},
                  ),
                  rail: AppRail(location: libraryPath, onSelect: (_) {}),
                  child: const SizedBox.expand(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    return key;
  }

  for (final (name, size, lit) in const [
    ('960', Size(960, 600), true),
    ('1280', Size(1280, 800), true),
    ('1600', Size(1600, 660), true),
    ('2560', Size(2560, 660), true),
    ('unlit_960', Size(960, 600), false),
  ]) {
    testWidgets('render the shell, $name', (tester) async {
      final key = await pumpShell(tester, size, lit: lit);
      await capturePng(tester, key, '$folder/shell_$name.png');
    }, skip: folder == null);
  }

  for (final season in SceneSeason.values) {
    testWidgets('render the bar in ${season.name}', (tester) async {
      final key = await pumpShell(
        tester,
        const Size(1280, 300),
        lit: true,
        season: season,
        moves: true,
      );
      await capturePng(tester, key, '$folder/season_pc_${season.name}.png');
    }, skip: folder == null);

    for (final (name, size, house) in const [
      ('up', Size(360, 80), true),
      ('side', Size(740, 48), false),
    ]) {
      testWidgets('render the heading $name in ${season.name}', (tester) async {
        final key = await pumpShot(
          tester,
          size,
          MediaQuery(
            data: MediaQueryData(size: size),
            child: PhoneScene(
              look: SceneLook(season: season, moves: true),
              house: house,
              branch: house
                  ? Tokens.scenePhoneBranchLeft
                  : Tokens.sceneSideBranchLeft,
            ),
          ),
        );
        await capturePng(
          tester,
          key,
          '$folder/season_phone_${name}_${season.name}.png',
        );
      }, skip: folder == null);
    }
  }

  testWidgets('render the shell while it loads', (tester) async {
    final key = await pumpShell(
      tester,
      const Size(960, 600),
      lit: true,
      progress: const LoadProgress(
        job: LoadJob.details,
        details: (done: 12345, total: 12999),
      ),
    );
    await capturePng(tester, key, '$folder/shell_loading.png');
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: folder == null);

  for (final cue in SyncCue.values) {
    for (final width in [960.0, 1600.0]) {
      testWidgets('render the cloud, ${cue.name} at $width', (tester) async {
        final key = await pumpShell(
          tester,
          Size(width, 300),
          lit: cue != SyncCue.lost && cue != SyncCue.stopped,
          cue: cue,
        );
        final mouse = await hoverMouse(tester);
        await mouse.moveTo(tester.getCenter(find.byType(SyncCloud)));
        // past the three breaths, with the tip open
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(seconds: 1));
        }
        await capturePng(
          tester,
          key,
          '$folder/cloud_${cue.name}_${width.round()}.png',
        );
        await tester.pumpWidget(const SizedBox.shrink());
      }, skip: folder == null);
    }
  }

  testWidgets('render the cloud in every state, small and large', (
    tester,
  ) async {
    await loadAppFonts();
    setWindow(tester, const Size(1100, 264));
    final key = GlobalKey();
    Widget row(double scale) => Row(
      children: [
        for (final cue in SyncCue.values)
          SizedBox.square(
            dimension: Tokens.barHeight * scale,
            child: FittedBox(
              child: SyncCloud(cue: cue, label: cue.name, onPressed: () {}),
            ),
          ),
      ],
    );
    await tester.pumpWidget(
      shotFrame(
        key,
        ColoredBox(
          color: Tokens.railFill,
          child: Column(children: [row(1), row(5)]),
        ),
      ),
    );
    await capturePng(tester, key, '$folder/cloud_all.png');
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: folder == null);

  testWidgets('render the logo, played with', (tester) async {
    final key = await pumpShell(tester, const Size(960, 600), lit: true);
    final shoot = frameShooter(tester, key, '$folder/logo');
    final logo = tester.getCenter(find.byType(NekomimiLogo));
    final mouse = await hoverMouse(tester);
    for (final at in const [Offset(90, 60), Offset(0, 90), Offset(60, -10)]) {
      await mouse.moveTo(logo + at);
      await tester.pump(const Duration(milliseconds: 400));
      await shoot();
    }
    await mouse.moveTo(logo);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 400));
    await shoot();
    // each of his acts, as they come
    for (var i = 0; i < 6; i++) {
      await mouse.down(logo);
      await tester.pump();
      await mouse.up();
      await tester.pump();
      for (var frame = 0; frame < 8; frame++) {
        await tester.pump(const Duration(milliseconds: 150));
        await shoot();
      }
    }
  }, skip: folder == null);

  testWidgets('render the heart opening and closing', (tester) async {
    await loadAppFonts();
    setWindow(tester, const Size.square(176));
    final key = GlobalKey();
    await tester.pumpWidget(
      shotFrame(
        key,
        ColoredBox(
          color: Tokens.railFill,
          child: FittedBox(child: SupportKey(onPressed: () {})),
        ),
      ),
    );
    final shoot = frameShooter(tester, key, '$folder/heart');
    await shoot();
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: const Offset(88, 88));
    await tester.pump();
    await shootFrames(tester, shoot, 24);
    await mouse.moveTo(const Offset(-50, -50));
    await tester.pump();
    await shootFrames(tester, shoot, 24);
  }, skip: folder == null);
}
