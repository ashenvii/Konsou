import 'dart:ui';

/// One set of the colors that change between Dark and White, and the few
/// strengths that have to change with them. What each is for is in tokens.dart.
class Palette {
  const Palette._({
    required this.isLight,
    required this.ground,
    required this.ink,
    required this.inkSoft,
    required this.inkMuted,
    required this.pop,
    required this.star,
    required this.live,
    required this.liveWash,
    required this.onLive,
    required this.red,
    required this.surface,
    required this.line,
    required this.shadow,
    required this.liveFill,
    required this.starText,
    required this.redHoverInk,
    required this.closeFill,
    required this.dim,
    required this.onDim,
    required this.glassEdge,
    required this.fieldEdge,
    required this.frameField,
    required this.frameFieldHover,
    required this.frameFieldEdge,
    required this.framePetal,
    required this.frameSnow,
    required this.frameFirefly,
    required this.frameLeafFall,
    required this.railFill,
    required this.sceneRoof,
    required this.sceneRoofLine,
    required this.sceneWall,
    required this.sceneBeam,
    required this.sceneDark,
    required this.sceneWood,
    required this.scenePetalLight,
    required this.scenePetal,
    required this.sceneCore,
    required this.sceneLit,
    required this.sceneSummer,
    required this.sceneFall,
    required this.sceneWinter,
    required this.sceneLeafSummer,
    required this.sceneLeafFall,
    required this.sceneStemSummer,
    required this.sceneSnow,
    required this.sceneBranchSnow,
    required this.wellFill,
    required this.popSelect,
    required this.lampOff,
    required this.edgeLight,
    required this.checkboxEdge,
    required this.popWash,
    required this.keyCapFace,
    required this.keyCapSlab,
    required this.greyFill,
    required this.fieldFill,
    required this.fieldHover,
    required this.panelFill,
    required this.panelEdge,
    required this.skeletonAlpha,
    required this.progressBedAlpha,
    required this.barGlassAlpha,
    required this.flatHoverAlpha,
    required this.flatPressAlpha,
    required this.faceAlpha,
    required this.faceHoverAlpha,
    required this.facePressAlpha,
    required this.faceEdgeAlpha,
    required this.facePictureAlpha,
    required this.fieldFocusAlpha,
    required this.artLightness,
    required this.artChroma,
    required this.flapShade,
  });

  static const dark = Palette._(
    isLight: false,
    ground: Color(0xFF111113),
    ink: Color(0xFFF6F4F5),
    inkSoft: Color(0xFFCFC9CC),
    inkMuted: Color(0xFFA59DA1),
    pop: Color(0xFFE0526A),
    star: Color(0xFFF2B33D),
    live: Color(0xFF3DD6A0),
    liveWash: Color(0x293DD6A0),
    onLive: Color(0xFF09090B),
    red: Color(0xFFFF453A),
    surface: Color(0xFF18181B),
    line: Color(0xFF3A383B),
    shadow: Color(0x8C000000),
    liveFill: Color(0xFF3DD6A0),
    starText: Color(0xFFF2B33D),
    redHoverInk: Color(0xFFF6F4F5),
    closeFill: Color(0xFFFF453A),
    dim: Color(0xC7151517),
    onDim: Color(0xFFCFC9CC),
    glassEdge: Color(0x0DFFFFFF),
    fieldEdge: Color(0x00FFFFFF),
    frameField: Color(0xFF1C1B1F),
    frameFieldHover: Color(0xFF242328),
    frameFieldEdge: Color(0x00FFFFFF),
    framePetal: Color(0xFFA8707F),
    frameSnow: Color(0xFFEEF3F8),
    frameFirefly: Color(0xFFE6F29A),
    frameLeafFall: [Color(0xFFC2502F), Color(0xFFD9803A), Color(0xFFA83A30)],
    railFill: Color(0xFF18181B),
    sceneRoof: Color(0xFF323135),
    sceneRoofLine: Color(0xFF28272B),
    sceneWall: Color(0xFF27262A),
    sceneBeam: Color(0xFF3A393D),
    sceneDark: Color(0xFF171619),
    sceneWood: Color(0xFF363337),
    scenePetalLight: Color(0xFF81636C),
    scenePetal: Color(0xFF6C4C56),
    sceneCore: Color(0xFF592738),
    sceneLit: Color(0xFFA38167),
    sceneSummer: [
      Color(0xFF2C3536),
      Color(0xFF222A2B),
      Color(0xFF232A2B),
      Color(0xFF344041),
      Color(0xFF30383A),
      Color(0xFFB39A5C),
    ],
    sceneFall: [
      Color(0xFF383230),
      Color(0xFF2C2725),
      Color(0xFF2B2624),
      Color(0xFF423A36),
      Color(0xFF3D3430),
      Color(0xFFC08A4C),
    ],
    sceneWinter: [
      Color(0xFF31353B),
      Color(0xFF262A30),
      Color(0xFF262A2F),
      Color(0xFF3A4048),
      Color(0xFF353A41),
      Color(0xFFC0935F),
    ],
    sceneLeafSummer: [Color(0xFF41614E), Color(0xFF50745D), Color(0xFF385543)],
    sceneLeafFall: [Color(0xFF8A4433), Color(0xFF9A6238), Color(0xFF783530)],
    sceneStemSummer: Color(0xFF33463A),
    sceneSnow: Color(0xFFA9B3BF),
    sceneBranchSnow: Color(0xFF8F99A5),
    wellFill: Color(0xFF0A0A0C),
    popSelect: Color(0xFF8A2537),
    lampOff: Color(0xFF2A282D),
    edgeLight: Color(0x0DFFFFFF),
    checkboxEdge: Color(0xFF6B6569),
    popWash: Color(0x2EE0526A),
    keyCapFace: Color(0xFF2C2B2E),
    keyCapSlab: Color(0xFF222124),
    greyFill: Color(0xFF3A383D),
    fieldFill: Color(0xFF1C1B1F),
    fieldHover: Color(0xFF242328),
    panelFill: Color(0xFF1B1A1E),
    panelEdge: Color(0xFF2A282D),
    skeletonAlpha: 0.08,
    progressBedAlpha: 0.18,
    barGlassAlpha: 0.72,
    flatHoverAlpha: 0.08,
    flatPressAlpha: 0.13,
    faceAlpha: 0.10,
    faceHoverAlpha: 0.16,
    facePressAlpha: 0.21,
    faceEdgeAlpha: 0.09,
    facePictureAlpha: 0.86,
    fieldFocusAlpha: 0.55,
    artLightness: 0.35,
    artChroma: 0.075,
    flapShade: 0.55,
  );

  // White page, light grey ground and a white frame: look D (owner,
  // 2026-12-27)
  static const white = Palette._(
    isLight: true,
    ground: Color(0xFFF4F2F3),
    ink: Color(0xFF1B191C),
    inkSoft: Color(0xFF443E42),
    inkMuted: Color(0xFF645D61),
    pop: Color(0xFFB02A46),
    star: Color(0xFFA87000),
    live: Color(0xFF0A7151),
    liveWash: Color(0x26088D64),
    onLive: Color(0xFFFFFFFF),
    red: Color(0xFFC4261D),
    surface: Color(0xFFFFFFFF),
    line: Color(0xFFD8D2D6),
    shadow: Color(0x331B191C),
    liveFill: Color(0xFF088D64),
    starText: Color(0xFF855900),
    redHoverInk: Color(0xFF1B191C),
    closeFill: Color(0xFFD2322A),
    dim: Color(0x9917151A),
    onDim: Color(0xFFFFFFFF),
    glassEdge: Color(0x1F1B191C),
    fieldEdge: Color(0xFFD3CCD0),
    frameField: Color(0xFFF4F2F3),
    frameFieldHover: Color(0xFFEDEAEC),
    frameFieldEdge: Color(0xFFCFC8CC),
    framePetal: Color(0xFFE592A7),
    frameSnow: Color(0xFFA5B7CB),
    frameFirefly: Color(0xFFD9A62E),
    frameLeafFall: [Color(0xFFDC836B), Color(0xFFE8A773), Color(0xFFCA746B)],
    railFill: Color(0xFFFFFFFF),
    sceneRoof: Color(0xFFC7C1C5),
    sceneRoofLine: Color(0xFFB8B2B6),
    sceneWall: Color(0xFFE6E1E3),
    sceneBeam: Color(0xFFBFB9BD),
    sceneDark: Color(0xFFC4BDC2),
    sceneWood: Color(0xFFBFB6BA),
    scenePetalLight: Color(0xFFF6BECB),
    scenePetal: Color(0xFFE9A5B6),
    sceneCore: Color(0xFFCB8696),
    sceneLit: Color(0xFFEEB16D),
    sceneSummer: [
      Color(0xFFBCCAC8),
      Color(0xFFADBCBA),
      Color(0xFFDDE6E4),
      Color(0xFFB3C3C1),
      Color(0xFFB9C2BC),
      Color(0xFFE2BC62),
    ],
    sceneFall: [
      Color(0xFFCDC0B8),
      Color(0xFFBFB0A8),
      Color(0xFFECE3DD),
      Color(0xFFC4B6AF),
      Color(0xFFC3B4AD),
      Color(0xFFE8A768),
    ],
    sceneWinter: [
      Color(0xFFBEC7D1),
      Color(0xFFB1BAC6),
      Color(0xFFE0E5EC),
      Color(0xFFB6BFCB),
      Color(0xFFBBC2C9),
      Color(0xFFEEB16D),
    ],
    sceneLeafSummer: [Color(0xFF85B395), Color(0xFF9AC4A7), Color(0xFF79A589)],
    sceneLeafFall: [Color(0xFFDC836B), Color(0xFFE8A773), Color(0xFFCA746B)],
    sceneStemSummer: Color(0xFF9EB9A7),
    sceneSnow: Color(0xFFD5DEE8),
    sceneBranchSnow: Color(0xFFD5DEE8),
    wellFill: Color(0xFFE6E1E4),
    popSelect: Color(0xFFF2BECA),
    lampOff: Color(0xFFBDB5BA),
    edgeLight: Color(0xCCFFFFFF),
    checkboxEdge: Color(0xFF7F767C),
    popWash: Color(0x1FC8324F),
    keyCapFace: Color(0xFFEFECEE),
    keyCapSlab: Color(0xFFC6BFC3),
    greyFill: Color(0xFFD6D0D4),
    fieldFill: Color(0xFFFBFAFB),
    fieldHover: Color(0xFFFFFFFF),
    panelFill: Color(0xFFFFFFFF),
    panelEdge: Color(0xFFDED8DC),
    skeletonAlpha: 0.09,
    progressBedAlpha: 0.14,
    barGlassAlpha: 0.82,
    flatHoverAlpha: 0.07,
    flatPressAlpha: 0.12,
    faceAlpha: 0.07,
    faceHoverAlpha: 0.12,
    facePressAlpha: 0.17,
    faceEdgeAlpha: 0.12,
    facePictureAlpha: 0.92,
    fieldFocusAlpha: 0.75,
    artLightness: 0.90,
    artChroma: 0.055,
    flapShade: 0.35,
  );

  final bool isLight;
  final Color ground;
  final Color ink;
  final Color inkSoft;
  final Color inkMuted;
  final Color pop;
  final Color star;
  final Color live;
  final Color liveWash;
  final Color onLive;
  final Color red;
  final Color surface;
  final Color line;
  final Color shadow;
  final Color liveFill;
  final Color starText;
  final Color redHoverInk;
  final Color closeFill;
  final Color dim;
  final Color onDim;
  final Color glassEdge;
  final Color fieldEdge;
  final Color frameField;
  final Color frameFieldHover;
  final Color frameFieldEdge;
  final Color framePetal;
  final Color frameSnow;
  final Color frameFirefly;
  final List<Color> frameLeafFall;
  final Color railFill;
  final Color sceneRoof;
  final Color sceneRoofLine;
  final Color sceneWall;
  final Color sceneBeam;
  final Color sceneDark;
  final Color sceneWood;
  final Color scenePetalLight;
  final Color scenePetal;
  final Color sceneCore;
  final Color sceneLit;
  final List<Color> sceneSummer;
  final List<Color> sceneFall;
  final List<Color> sceneWinter;
  final List<Color> sceneLeafSummer;
  final List<Color> sceneLeafFall;
  final Color sceneStemSummer;
  final Color sceneSnow;
  final Color sceneBranchSnow;
  final Color wellFill;
  final Color popSelect;
  final Color lampOff;
  final Color edgeLight;
  final Color checkboxEdge;
  final Color popWash;
  final Color keyCapFace;
  final Color keyCapSlab;
  final Color greyFill;
  final Color fieldFill;
  final Color fieldHover;
  final Color panelFill;
  final Color panelEdge;
  final double skeletonAlpha;
  final double progressBedAlpha;
  final double barGlassAlpha;
  final double flatHoverAlpha;
  final double flatPressAlpha;
  final double faceAlpha;
  final double faceHoverAlpha;
  final double facePressAlpha;
  final double faceEdgeAlpha;
  final double facePictureAlpha;
  final double fieldFocusAlpha;
  final double artLightness;
  final double artChroma;
  final double flapShade;
}
