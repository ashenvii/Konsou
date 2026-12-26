import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../shell/shell_scene.dart';
import 'sync_account.dart';

export '../shell/shell_scene.dart' show SceneLook, SceneSeason;

part 'scene_look.g.dart';

/// The season the pictures are in today. Read again whenever the app comes back
/// to the front, so one left open turns with the year.
@Riverpod(keepAlive: true)
SceneSeason sceneSeason(Ref ref) {
  final season = readSceneSeason(DateTime.now());
  final life = AppLifecycleListener(
    onResume: () {
      if (readSceneSeason(DateTime.now()) != season) ref.invalidateSelf();
    },
  );
  ref.onDispose(life.dispose);
  return season;
}

/// How the picture behind the bar and a phone's heading looks now.
@Riverpod(keepAlive: true)
SceneLook sceneLook(Ref ref) => SceneLook(
  season: ref.watch(sceneSeasonProvider),
  lit: ref.watch(sceneLitProvider),
  moves: true,
);
