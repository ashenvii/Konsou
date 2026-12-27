import 'dart:ui';

import '../design/palette.dart';
import '../design/tokens.dart';

/// The season the pictures are drawn in.
enum SceneSeason { winter, spring, summer, fall }

/// The season of [day] on anime's own calendar: winter from January, spring
/// from April, summer from July, fall from October.
SceneSeason readSceneSeason(DateTime day) =>
    SceneSeason.values[(day.month - 1) ~/ DateTime.march];

/// The greys and the one warm light of the picture behind the bar.
class SceneTones {
  const SceneTones._({
    required this.roof,
    required this.roofLine,
    required this.wall,
    required this.beam,
    required this.wood,
    required this.lit,
  });

  SceneTones._of(List<Color> tones)
    : this._(
        roof: tones[0],
        roofLine: tones[1],
        wall: tones[2],
        beam: tones[3],
        wood: tones[4],
        lit: tones[5],
      );

  factory SceneTones.of(SceneSeason season, Palette palette) =>
      switch (season) {
        SceneSeason.winter => SceneTones._of(palette.sceneWinter),
        SceneSeason.spring => SceneTones._(
          roof: palette.sceneRoof,
          roofLine: palette.sceneRoofLine,
          wall: palette.sceneWall,
          beam: palette.sceneBeam,
          wood: palette.sceneWood,
          lit: palette.sceneLit,
        ),
        SceneSeason.summer => SceneTones._of(palette.sceneSummer),
        SceneSeason.fall => SceneTones._of(palette.sceneFall),
      };

  final Color roof;
  final Color roofLine;
  final Color wall;
  final Color beam;
  final Color wood;
  final Color lit;
}

/// The colors of the night behind the Support page. The sky goes from the top
/// down, the hills from far to near, and a glow from its middle out.
class NightTones {
  const NightTones._({
    required this.sky,
    required this.hills,
    required this.ground,
    required this.moon,
    required this.moonMark,
    required this.moonGlow,
    required this.window,
    required this.glow,
  });

  NightTones._of(List<Color> tones)
    : this._(
        sky: tones.sublist(0, 3),
        hills: tones.sublist(3, 6),
        ground: tones[6],
        moon: tones[7],
        moonMark: tones[8],
        moonGlow: tones.sublist(9, 12),
        window: tones.sublist(12, 14),
        glow: tones.sublist(14, 17),
      );

  factory NightTones.of(SceneSeason season) => _all[season]!;

  static final _all = {
    SceneSeason.winter: NightTones._of(Tokens.nightWinter),
    SceneSeason.spring: const NightTones._(
      sky: [Tokens.nightSkyTop, Tokens.nightSkyMiddle, Tokens.nightSkyLow],
      hills: [
        Tokens.nightHillFar,
        Tokens.nightHillMiddle,
        Tokens.nightHillNear,
      ],
      ground: Tokens.nightGround,
      moon: Tokens.nightMoon,
      moonMark: Tokens.nightMoonMark,
      moonGlow: [
        Tokens.nightMoonGlow,
        Tokens.nightMoonHaze,
        Tokens.nightMoonEdge,
      ],
      window: [Tokens.nightWindowTop, Tokens.nightWindowLow],
      glow: [Tokens.nightGlow, Tokens.nightGlowHaze, Tokens.nightGlowEdge],
    ),
    SceneSeason.summer: NightTones._of(Tokens.nightSummer),
    SceneSeason.fall: NightTones._of(Tokens.nightFall),
  };

  final List<Color> sky;
  final List<Color> hills;
  final Color ground;
  final Color moon;
  final Color moonMark;
  final List<Color> moonGlow;
  final List<Color> window;
  final List<Color> glow;
}
