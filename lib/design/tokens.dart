import 'package:flutter/painting.dart';

import 'palette.dart';

/// Every color, size, space and duration the app uses.
abstract final class Tokens {
  /// The colors the app is drawn in now. Change it through the palette's
  /// controller, which also draws everything again.
  static Palette palette = Palette.dark;
  static bool get isLight => palette.isLight;

  // colors
  // black and garnet, picked by the owner 2026-11-22 from a live rig. Pop is
  // the owner's D83B55 lightened a notch to pass 4.5:1 on every fill; red is
  // a true red (orange read wrong), the usual dark-mode system red.
  // one ground on every page: a soft black (owner, 2026-12-22)
  static Color get ground => palette.ground;
  static Color get ink => palette.ink;
  static Color get inkSoft => palette.inkSoft;
  static Color get inkMuted => palette.inkMuted;
  // garnet as text, icons and lines: hover, your score, a focus ring
  static Color get pop => palette.pop;
  // garnet as a fill: a button that is on, the main action, a badge. Stronger
  // than pop, which has to read as small text (owner, 2026-12-22)
  static const Color popFill = Color(0xFFC8324F);
  // text and marks on a garnet fill, 5.2:1
  static const Color onPop = Color(0xFFFFFFFF);
  // the ordinary star gold, for MyAnimeList's score only (owner, 2026-11-21)
  static Color get star => palette.star;
  // the second hue, for what is live and what is done (owner, 2026-12-11,
  // DECISIONS "Airing is live green"): a title on the air, the Completed
  // check and Stats' Completed slice. The mint measured from the owner's
  // screenshots (notes/design/tokens.md); confirm it against the console icon
  static Color get live => palette.live;
  // the airing tag's ground, live at 16%
  static Color get liveWash => palette.liveWash;
  // a check on a live fill: ink is too light on the green
  static Color get onLive => palette.onLive;
  static Color get red => palette.red;
  // fill of secondary buttons, fields and panels
  static Color get surface => palette.surface;
  static Color get line => palette.line;
  static Color get shadow => palette.shadow;

  // the same in both palettes. The Nekomimi is always green with dark lines
  static const Color nekomimi = Color(0xFF3DD6A0);
  static const Color nekomimiLine = Color(0xFF111113);
  // the middle of the flower the Support heart opens into
  static const Color flowerCore = Color(0xFFF2B33D);
  // a mark on a picture, and the ground under it
  static const Color pictureScrim = Color(0xC7151517);
  static const Color onPicture = Color(0xFFF6F4F5);

  // live as a fill: a check, a switch, a finished bar
  static Color get liveFill => palette.liveFill;
  // MyAnimeList's score written in its gold
  static Color get starText => palette.starText;
  // the words of a red key under the pointer
  static Color get redHoverInk => palette.redHoverInk;
  // the window's close key under the pointer
  static Color get closeFill => palette.closeFill;
  // over the page behind an open layer, and what is written on it
  static Color get dim => palette.dim;
  static Color get onDim => palette.onDim;
  // the edge of a key of glass
  static Color get glassEdge => palette.glassEdge;
  // a field's edge, which only White needs
  static Color get fieldEdge => palette.fieldEdge;
  // the title bar's search field
  static Color get frameField => palette.frameField;
  static Color get frameFieldHover => palette.frameFieldHover;
  static Color get frameFieldEdge => palette.frameFieldEdge;
  // what falls through the title bar
  static Color get framePetal => palette.framePetal;
  static Color get frameSnow => palette.frameSnow;
  static Color get frameFirefly => palette.frameFirefly;
  static List<Color> get frameLeafFall => palette.frameLeafFall;

  // radius: none for anything flat; the garnet console's raised and sunk
  // parts get small corners (owner, 2026-11-22)
  static const double coverRadius = 3;
  static const double keyRadius = 5;
  static const double wellRadius = 6;
  static const BorderRadius coverCorners = BorderRadius.all(
    Radius.circular(coverRadius),
  );
  static const BorderRadius keyCorners = BorderRadius.all(
    Radius.circular(keyRadius),
  );
  static const BorderRadius wellCorners = BorderRadius.all(
    Radius.circular(wellRadius),
  );
  // the open search field and the panel hung from it meet on square edges
  static const BorderRadius wellTopCorners = BorderRadius.vertical(
    top: Radius.circular(wellRadius),
  );
  static const BorderRadius wellBottomCorners = BorderRadius.vertical(
    bottom: Radius.circular(wellRadius),
  );

  // the title bar and the rail, sunk wells, the wash on selected text, an
  // off lamp, and a faint light lip
  static Color get railFill => palette.railFill;

  // the picture behind the title bar and the rail (owner, 2026-12-23):
  // greys, blossoms and one warm light, mixed half and half with railFill,
  // the light 60 to 40. Decoration only, nothing is read from them
  static Color get sceneRoof => palette.sceneRoof;
  static Color get sceneRoofLine => palette.sceneRoofLine;
  static Color get sceneWall => palette.sceneWall;
  static Color get sceneBeam => palette.sceneBeam;
  static Color get sceneDark => palette.sceneDark;
  static Color get sceneWood => palette.sceneWood;
  static Color get scenePetalLight => palette.scenePetalLight;
  static Color get scenePetal => palette.scenePetal;
  static Color get sceneCore => palette.sceneCore;
  static Color get sceneLit => palette.sceneLit;
  // where its cherry branch starts: past the wordmark and the sync cloud
  static const double sceneBranchLeft = 176;
  static const double scenePhoneBranchLeft = 96;
  static const double sceneSideBranchLeft = 320;

  // the same picture in the other seasons (owner, 2026-12-26, look C); the
  // colors above are its spring. In order: roof, the lines on it, wall, beams
  // and wires, branch, light
  static List<Color> get sceneSummer => palette.sceneSummer;
  static List<Color> get sceneFall => palette.sceneFall;
  static List<Color> get sceneWinter => palette.sceneWinter;
  // what the branch carries, and the snow on the branch, the roof and the lamp
  static List<Color> get sceneLeafSummer => palette.sceneLeafSummer;
  static List<Color> get sceneLeafFall => palette.sceneLeafFall;
  static Color get sceneStemSummer => palette.sceneStemSummer;
  static Color get sceneSnow => palette.sceneSnow;
  static Color get sceneBranchSnow => palette.sceneBranchSnow;

  // the old house at night behind the Support page (owner, 2026-12-25)
  static const Color nightSkyTop = Color(0xFF0B0B10);
  static const Color nightSkyMiddle = Color(0xFF1C161F);
  static const Color nightSkyLow = Color(0xFF4A2735);
  static const Color nightMoon = Color(0xFFE6D6CB);
  static const Color nightMoonMark = Color(0xFFCDB8AE);
  static const Color nightMoonGlow = Color(0x57E9D3C4);
  static const Color nightMoonHaze = Color(0x1FB8798A);
  static const Color nightMoonEdge = Color(0x00B8798A);
  static const Color nightHillFar = Color(0xFF2A1D28);
  static const Color nightHillMiddle = Color(0xFF1F1820);
  static const Color nightHillNear = Color(0xFF161319);
  static const Color nightGround = Color(0xFF0F0E13);
  static const Color nightGlow = Color(0x99F0B26A);
  static const Color nightGlowHaze = Color(0x33D88A4E);
  static const Color nightGlowEdge = Color(0x00D88A4E);
  static const Color nightWindowTop = Color(0xFFFFD89A);
  static const Color nightWindowLow = Color(0xFFE39A55);
  static const Color nightWood = Color(0xFF262127);
  static const Color nightPetalLight = Color(0xFFC08A98);
  static const Color nightPetal = Color(0xFFA8707F);
  static const Color nightPetalDark = Color(0xFF8A5A68);

  // the night in the other seasons; the colors above are its spring. In order:
  // the sky from the top down (3), the hills from far to near (3), the ground,
  // the moon, its marks, its glow from the middle out (3), the window from the
  // top down (2), and the house's glow from the middle out (3)
  static const List<Color> nightSummer = [
    Color(0xFF070C12),
    Color(0xFF0E1D26),
    Color(0xFF1D4A4E),
    Color(0xFF14312F),
    Color(0xFF0F2423),
    Color(0xFF0B1817),
    Color(0xFF090F0F),
    Color(0xFFDFE6D2),
    Color(0xFFC4CAB9),
    Color(0x57DFE6D2),
    Color(0x215FA59A),
    Color(0x005FA59A),
    Color(0xFFFFE6A0),
    Color(0xFFE0B45A),
    Color(0x99E8CF7A),
    Color(0x33E0B45A),
    Color(0x00E0B45A),
  ];
  static const List<Color> nightFall = [
    Color(0xFF0D0A0D),
    Color(0xFF271519),
    Color(0xFF7A3A22),
    Color(0xFF3D1F1C),
    Color(0xFF2A1716),
    Color(0xFF1A1112),
    Color(0xFF120D0D),
    Color(0xFFF3CF9F),
    Color(0xFFD6B68C),
    Color(0x57F3CF9F),
    Color(0x21D07F48),
    Color(0x00D07F48),
    Color(0xFFFFC978),
    Color(0xFFDC7F36),
    Color(0x99F09A4A),
    Color(0x33DC7F36),
    Color(0x00DC7F36),
  ];
  static const List<Color> nightWinter = [
    Color(0xFF080B12),
    Color(0xFF141C2B),
    Color(0xFF3B506C),
    Color(0xFF283547),
    Color(0xFF1D2736),
    Color(0xFF151C28),
    Color(0xFF10151E),
    Color(0xFFEEF3F8),
    Color(0xFFD1D6DA),
    Color(0x57EEF3F8),
    Color(0x218AA6C6),
    Color(0x008AA6C6),
    Color(0xFFFFD9A0),
    Color(0xFFEBA35C),
    Color(0x99F3B878),
    Color(0x33EBA35C),
    Color(0x00EBA35C),
  ];
  static const List<Color> nightLeafSummer = [
    Color(0xFF4F8A62),
    Color(0xFF6AA377),
    Color(0xFF3F7453),
  ];
  static const List<Color> nightLeafFall = [
    Color(0xFFC2502F),
    Color(0xFFD9803A),
    Color(0xFFA83A30),
  ];
  static const Color nightSnow = Color(0xFFD5DEE8);
  static const Color nightBranchSnow = Color(0xFFC9D5E2);
  static const Color nightFirSnow = Color(0x8CA9B9CC);
  static const Color airSnow = Color(0xFFEEF3F8);
  static const Color airFirefly = Color(0xFFE6F29A);
  // Ko-fi's own colors, for its logo only
  static const Color kofiInk = Color(0xFF202020);
  static const Color kofiPaper = Color(0xFFFFFFFF);
  static const Color kofiHeart = Color(0xFFFF5A16);

  static Color get wellFill => palette.wellFill;
  static Color get popSelect => palette.popSelect;
  static Color get lampOff => palette.lampOff;
  static Color get edgeLight => palette.edgeLight;
  static const double wellPad = 6;
  // the gap inside a small display, such as the progress segments' well
  static const double displayInset = 2;
  static const double lampSize = 9;
  // the open watch order cover's ring and a caption's line
  static const double litEdge = 3;
  // a pulsing lamp's ring grows to this many lamp widths as it fades, once
  // per lampPulse (DECISIONS "Airing is live green")
  static const double lampPulseReach = 1.7;

  // space
  static const double space1 = 4;
  static const double space2 = 8;
  static const double space3 = 12;
  static const double space4 = 16;
  static const double space5 = 24;
  // the title bar's wordmark sits this far down so its capitals centre on the
  // mascot (measured, 2026-12-13)
  static const double wordmarkDrop = 5;

  // type sizes
  static const double text1 = 12;
  static const double text2 = 16;
  static const double text3 = 20;
  static const double text4 = 24;
  static const double text5 = 32;
  // a title's own name at the top of its page (owner, 2026-12-24)
  static const double text6 = 40;

  // fonts (owner, 2026-11-22): three families, one job each. sans for running
  // text and Japanese names, label for headings, titles, tabs and buttons, mono
  // for every number and key cap. Share Tech Mono has one weight.
  static const String sans = 'PlexSansJP';
  static const String label = 'ChakraPetch';
  static const String mono = 'ShareTechMono';
  // label tracking, as a share of the font size
  static const double labelTracking = 0.02;

  // shell sizes from the comp (2026-11-08); the window key size is not measured
  static const double barHeight = 44;
  // the rail is flat icon keys, each name in a hover tip (owner, 2026-12-03)
  static const double railWidth = 48;
  static const double railItemSize = 36;
  // one size for every icon (owner, 2026-11-12)
  static const double iconSize = 20;
  static const double windowButtonWidth = 44;
  // the raised key drawn inside each window button's slot
  static const double windowKeyWidth = 36;
  static const double windowKeyHeight = 36;

  // component sizes from the comp (2026-11-08); focusRing is not in it
  static const double controlHeight = 36;
  static const double keyCountSize = 16;
  // the checkbox is a flat rounded square (owner, 2026-12-10, from the Quick
  // search options): a ring in checkboxEdge when empty (3.3:1 on the row), pop
  // filled with an ink check when checked
  static const double checkboxSize = 20;
  static const double checkboxRadius = 5;
  static const BorderRadius checkboxCorners = BorderRadius.all(
    Radius.circular(checkboxRadius),
  );
  static Color get checkboxEdge => palette.checkboxEdge;
  static const double checkboxRing = 1.5;
  static const double checkboxMark = 2;
  // a switch: a sunk track with a square knob, live green when on (owner,
  // 2026-12-22, settings round 2)
  static const double switchWidth = 46;
  static const double switchHeight = 26;
  static const double switchKnob = 18;
  // the status chip (owner, 2026-12-10, option F): a square well with the
  // status icon that opens to the word beside it
  static const double statusChipHeight = 28;
  static const double statusIconSize = 16;
  // a skeleton is shaped like the text it stands for: three quarters of the
  // text's size, rounded, and dims to half at the bottom of its breath
  static const double skeletonRadius = 4;
  static const double skeletonTextShare = 0.75;
  static const double skeletonDim = 0.5;
  // a skeleton is ink this faint, so it shows on a card as on the ground
  static double get skeletonAlpha => palette.skeletonAlpha;
  static const double arriveRise = 6;
  static const double focusRing = 2;
  static const double hoverEdge = 2;
  static const double shadowBlur = 24;
  static const double shadowDrop = 8;
  // smallest area a finger can hit, on touch screens (Android guideline).
  static const double touchTarget = 48;
  static const double scrollbarWidth = 8;

  static const double resizeEdge = 8;

  // the Library, first guesses from the loading screenshot, to be tuned.
  static const double gridCardMinWidth = 168;
  static const double listRowHeight = 72;
  static const double listCoverWidth = 40;

  // the card (DECISIONS "Card, round 6" to "round 9", owner, 2026-11-25):
  // the line with the status, the quick panel's width
  static const double cardFootHeight = 28;
  // the card as one plate and the Wide view (DECISIONS "One look across the
  // app", owner, 2026-12-22): a line of small facts or of progress, the bar
  // and its bed, and in Wide the cover at the left and Auto's narrowest card
  static const double cardLineHeight = 20;
  static const double progressHeight = 6;
  static double get progressBedAlpha => palette.progressBedAlpha;
  static const double wideCardMinWidth = 360;
  // a pressed card shrinks less than a key: a big surface moves more for the
  // same share (Claude's pick, 2026-12-03)
  static const double cardPressScale = 0.98;
  static const double popoverWidth = 290;
  // the quick panel (DECISIONS "A calmer look, round 4", owner, 2026-12-24,
  // option C): five statuses with their words across, and the title's cover
  // and its light behind the name at the top
  static const double titlePanelWidth = 400;
  static const double titlePanelTop = 190;

  // a sheet over the page, as Detail's Your entry (DECISIONS "Detail, round
  // 4", owner, 2026-12-03): its width on a window with room for it
  static const double sheetWidth = 480;

  // the Detail page's section bar once stuck (DECISIONS "Detail, round 2",
  // Its ground B, owner, 2026-12-03): the rail fill at barGlassAlpha over the
  // page blurred by barBlur and saturated by barSaturate, and a fade
  // barFadeHeight tall under it from barFadeAlpha to nothing. Below
  // phoneWidth (owner, 2026-12-03, Material's compact window class) a page
  // takes its phone layout
  static double get barGlassAlpha => palette.barGlassAlpha;
  static const double barBlur = 24;
  static const double barSaturate = 1.4;
  static const double barFadeHeight = 18;
  static const double barFadeAlpha = 0.55;
  // on a phone the title and the status key come into the bar over the last
  // headingRun before the names get to it, headingRise up from under their
  // place (owner, 2026-12-29)
  static const double headingRun = 84;
  static const double headingRise = 16;
  static const double phoneWidth = 600;

  // the phone's frame (owner, 2026-12-24, round 6 of the phone page): the
  // heading, the bar with its garnet pills, the rail it becomes on its side,
  // the white search key that floats over both, and the side menu
  static const double phoneHeadingHeight = 56;
  static const double phoneSideHeading = 52;
  static const double phoneBrandMinRow = 480;
  static const double letterStripHeight = 540;
  static const double phoneBarHeight = 68;
  static const double phoneRailWidth = 80;
  static const double phoneNavHeight = 56;
  static const double phoneNavFaceWidth = 56;
  static const double phoneNavFaceHeight = 30;
  static const double phoneMarkSize = 26;
  static const double searchKeySize = 60;
  static const double searchKeyRadius = 9;
  static const double sideMenuWidth = 340;
  static const double sideMenuShare = 0.82;
  static const double sideMenuRow = 56;
  static const BorderRadius searchKeyCorners = BorderRadius.all(
    Radius.circular(searchKeyRadius),
  );

  static Color get popWash => palette.popWash;
  // the filters stand beside the page this wide; in a window narrower than
  // filterSideMinWidth they are a sheet up from the foot
  static const double filterPanelWidth = 360;
  static const double filterPageMinWidth = 280;
  static const double filterSideMinWidth = 800;
  // Auto's narrowest card in a window narrower than narrowWindowWidth
  static const double gridCardNarrowMinWidth = 150;
  static const double narrowWindowWidth = 400;
  // the Library on a phone (owner, 2026-12-24: the PC's views one to one,
  // fitted to the size): a card narrower than cardCoverOnlyWidth is its cover
  // and bar alone, none is narrower than cardFewestWidth, and Wide's Auto on a
  // phone held on its side goes down to wideCardNarrowMinWidth
  static const double cardCoverOnlyWidth = 96;
  static const double cardFewestWidth = 72;
  static const double wideCardNarrowMinWidth = 300;

  // the Support page and its panel (owner, 2026-12-25, round 8): the words'
  // two inks and their ground at night, their own text sizes between the
  // app's, how wide the words, the foot and the key stand, and where the words
  // begin under the picture
  static const Color supportGround = Color(0xFF0D0C11);
  static const Color supportInk = Color(0xFFE4DFE1);
  static const Color supportInkSoft = Color(0xFFB9B1B5);
  static const double supportHeadingWide = 36;
  static const double supportHeadingUp = 26;
  static const double supportText = 14;
  static const double supportNote = 13;
  static const double supportWordsWide = 620;
  static const double supportWordsSide = 460;
  static const double supportFootSide = 540;
  static const double supportKeyWide = 300;
  static const double supportKeySide = 184;
  static const double supportKeyHeight = 52;
  static const double supportLogo = 26;
  static const double supportLogoSide = 22;
  static const double supportWordsTop = 236;
  static const double panelPullHeight = 120;
  static const double panelGripWidth = 36;
  // how far a page that has more under its foot moves to show it
  static const double scrollPeek = 56;
  // a sheet let go faster than this, in pixels a second, closes from anywhere
  static const double sheetFlick = 700;

  // the quick panel's place and the page under it (DECISIONS "Library fixes
  // and quick panel, round 10", owner, 2026-11-26): the gap between a card and
  // its panel, and Quick search's dim, shared by both
  static const double besideGap = 6;

  // the Library top's Display panel (DECISIONS "Library top, locked", owner,
  // 2026-11-29): an on or off chip, as Properties are
  static const double chipHeight = 28;
  // every key, chip and field under a finger, one height (owner, 2026-12-27);
  // it began as the filter that is on (2026-12-25, A of the phone touch page),
  // with words between the app's sizes and a faint line before its X
  static const double touchKeyHeight = 40;
  static const double touchChipText = 14;
  static const double chipLineAlpha = 0.25;

  // the Library top's scrim (owner, 2026-12-10, F3 of the shell scratch page):
  // solid chassis over the heading, fading out topFadeHeight below it, and
  // brought in over the first topRamp pixels the rows scroll under it
  static const double topRamp = 24;
  static const double topFadeHeight = 18;

  // the list's Row height in Display, short and tall around listRowHeight
  static const double listRowShort = 56;
  static const double listRowTall = 96;

  // the toast, a first guess the owner agreed to (2026-11-12).
  static const double toastMaxWidth = 480;
  // the bar on a toast that shows its time left.
  static const double toastBarHeight = 2;
  // a control that is for another kind of device
  static const double offAlpha = 0.45;

  // the Library's Find field, a first guess for the owner to tune.
  static const double findFieldWidth = 240;

  // key cap C, locked by the owner 2026-11-13: a face and a slab under it
  static Color get keyCapFace => palette.keyCapFace;
  static Color get keyCapSlab => palette.keyCapSlab;
  // a plain grey fill: the status chip, Planned in Stats
  static Color get greyFill => palette.greyFill;
  static const double keyDepth = 4;
  // flat tools (owner, 2026-12-03, option B): a shape only under the pointer,
  // a white wash at hover and a deeper one pressed, the key shrinking a little
  static double get flatHoverAlpha => palette.flatHoverAlpha;
  static double get flatPressAlpha => palette.flatPressAlpha;
  static const double pressScale = 0.95;
  // the one button (owner, 2026-12-22): the ink at 10% with a faint edge, so
  // it reads as a button on any ground; over a picture it stands on the panel
  // fill at facePictureAlpha
  static double get faceAlpha => palette.faceAlpha;
  static double get faceHoverAlpha => palette.faceHoverAlpha;
  static double get facePressAlpha => palette.facePressAlpha;
  static double get faceEdgeAlpha => palette.faceEdgeAlpha;
  static double get facePictureAlpha => palette.facePictureAlpha;
  // it lands as it comes on: from stampFrom of its size and turned stampTurn
  // (3 degrees), past its size to stampLow, then home
  static const double stampFrom = 1.28;
  static const double stampLow = 0.93;
  static const double stampTurn = -0.052;
  // the Nekomimi over the status of a title: its width, how much of it shows,
  // and the room it moves in, a little over that for the bounce
  static const double peekSize = 26;
  static const double peekHeight = 20;
  static const double peekRoom = 24;
  // the Nekomimi on the Support page (owner, 2026-12-25, round 8): how wide
  // his room on the Donate key is, and on a phone held on its side; the one
  // who waves goodbye and how far he is from the right edge; the red light
  static const double nekomimiWidth = 84;
  static const double nekomimiWidthLow = 62;
  static const Size nekomimiBye = Size(112, 84);
  static const double nekomimiByeRight = 36;
  static const Color laser = Color(0xFFFF5A78);
  // fields and floating panels (owner, 2026-12-03, field B and menu B): a
  // filled field a step over the page, lighter under the pointer, a garnet
  // ring at fieldFocusAlpha while typing in it; panels lifted above the bar
  // with a faint edge
  static Color get fieldFill => palette.fieldFill;
  static Color get fieldHover => palette.fieldHover;
  static double get fieldFocusAlpha => palette.fieldFocusAlpha;
  static Color get panelFill => palette.panelFill;
  static Color get panelEdge => palette.panelEdge;
  static const double keyPadX = 6;
  static const double keyPadY = 2;

  // the quick search button in the top bar
  static const double quickSearchWidth = 280;
  static const double quickSearchHeight = 36;

  // the quick search popover, from the wireframe the owner approved 2026-11-13
  static const double quickPanelWidth = 720;
  static const double quickPanelMaxHeight = 720;
  // the panel grows from this share of its size, hanging from the field
  static const double quickPanelGrowScale = 0.97;
  static const double quickFooterHeight = 48;
  static const double quickCoverWidth = 32;
  // every row of the results is one height, so the highlight can glide to it
  // (owner, 2026-12-06)
  static const double quickRowHeight = 56;

  // the Detail page, layout A of the redo (owner, 2026-11-18)
  // its top (DECISIONS "Title page, round 3", C, Soft, owner, 2026-12-24): at
  // least heroHeight tall, a trailer's picture at the right edge, the whole
  // cover in front at the left (DECISIONS "Title page, the trailer's picture",
  // owner, 2026-12-28), titleCoverWidth wide, about half its file, on a phone
  // titleCoverPhoneWidth, and the names and keys beside it at most
  // heroTextWidth wide. The picture lights what is beside it in its own
  // colours, never lighter than artLightness nor stronger than artChroma
  // (OKLab), so white text reads on every one
  static const double heroHeight = 500;
  static const double titleCoverWidth = 226;
  static const double titleCoverPhoneWidth = 134;
  static const double heroTextWidth = 880;
  static double get artLightness => palette.artLightness;
  static double get artChroma => palette.artChroma;
  // the picture stays behind the page as it scrolls (DECISIONS "Title page, the
  // picture stays", owner, 2026-12-29): heldPictureAlpha strong, blurred by
  // softBlur of its width; a cover, which is small for that, by softCoverBlur
  // and made stronger in colour by softCoverSaturate
  static const double heldPictureAlpha = 0.28;
  static const double softBlur = 0.0035;
  static const double softCoverBlur = 0.018;
  static const double softCoverSaturate = 1.15;
  // the widest a column of running text gets, about 90 characters
  // Settings: the list of parts at the left, the column of groups beside it,
  // and the least height of a row in a group (owner, 2026-12-22, round 2, A)
  static const double settingsListWidth = 200;
  static const double settingsListItem = 44;
  static const double settingsWidth = 680;
  static const double settingsRowHeight = 60;
  static const double detailTextWidth = 720;
  // Detail body (DECISIONS "Detail body, layout A"): the title's facts in a
  // column detailFactsWidth wide at the right, beside the sections
  static const double detailFactsWidth = 300;
  // Detail Stats (DECISIONS "Detail Stats, round 34"): it fills the column;
  // under statsWidth the ring stacks over its legend; the ring is
  // statsRingSize across, its band statsRingStroke thick with statsRingGap
  // between arcs, the user's own arc statsRingYours thick; each legend line
  // has a statsKeyBar wide bar of its colour and a statsShareBar high bar of
  // its share
  static const double statsWidth = 520;
  static const double statsRingSize = 160;
  static const double statsRingStroke = 14;
  static const double statsRingYours = 20;
  static const double statsRingGap = 2;
  static const double statsKeyBar = 4;
  static const double statsShareBar = 6;
  // a row of covers that peeks: no cover narrower than this, and the next
  // cover shows this share of its width on the right
  static const double peekItemMinWidth = 112;
  static const double peekShare = 0.4;
  // Discover: the least width of a card, on the PC and on a phone, where three
  // stand across; the leading title's cover, its faint picture behind the
  // words; and a cover and the number in Top 10
  static const double foundCardMinWidth = 148;
  static const double foundCardPhoneWidth = 96;
  static const double leadCoverWidth = 160;
  static const double leadCoverPhoneWidth = 112;
  static const double leadPictureAlpha = 0.25;
  static const double rankCoverWidth = 66;
  static const double rankCoverPhoneWidth = 52;
  static const double rankNumberWidth = 36;
  // a trailer's picture in a peeking row is never narrower than this
  static const double videoMinWidth = 240;

  // line height for text that can wrap onto a second line (owner, 2026-11-13);
  // single-line labels stay at 1 inside their fixed controls.
  static const double lineHeightWrapped = 1.4;
  // a title's big name over up to three lines, and running prose, 26 px a
  // line (owner, 2026-12-24)
  static const double lineHeightTitle = 1.1;
  static const double lineHeightProse = 1.625;

  // motion: things that slide or glide (owner, 2026-11-12)
  static const Duration motionQuick = Duration(milliseconds: 160);
  static const Duration motionSlide = Duration(milliseconds: 220);

  // things appearing and going (owner, 2026-11-17): the toast, tips and other
  // fades, ease-out opening, ease-in closing (popovers grow on a spring, below)
  static const Duration motionOpen = Duration(milliseconds: 120);
  static const Duration motionClose = Duration(milliseconds: 80);
  static const Duration motionTip = Duration(milliseconds: 100);
  // one breath of a pulsing lamp: a title on the air (DECISIONS "Airing is
  // live green")
  static const Duration lampPulse = Duration(seconds: 2);
  // a flat tool's wash comes in quickly and leaves slowly (owner, 2026-12-10,
  // H2 of the shell scratch page)
  static const Duration motionHoverIn = Duration(milliseconds: 80);
  static const Duration motionHoverOut = Duration(milliseconds: 200);
  // springs, by Apple's two numbers (owner wants the Apple feel, 2026-12-03):
  // response is about the seconds to arrive, damping 1 settles with no
  // bounce. Apple's documented default is 0.5; these are quicker, and a press
  // goes down faster still so it answers the click at once (Claude's pick)
  static const double springResponse = 0.35;
  static const double springDamping = 1;
  static const double springPressResponse = 0.15;
  // a button let go comes up with a little give (owner, 2026-12-22)
  static const double springLiftResponse = 0.2;
  static const double springLiftDamping = 0.6;
  // under a finger things arrive as they do on an Android phone, in the same
  // kind of numbers, never past their end (notes/research/
  // phone-motion-numbers.md): a sheet, the side menu, a panel, a popover, then
  // a popover going. Read through Motion, which picks these or the PC's. The
  // last brings a swiped row to rest on a whole item
  static const double touchOpenResponse = 0.24;
  static const double touchCloseResponse = 0.17;
  static const double touchSnapResponse = 0.314;
  // the Support heart opening into a flower
  static const double flowerResponse = 0.35;
  static const Duration motionStamp = Duration(milliseconds: 300);
  static const Duration motionPeek = Duration(milliseconds: 420);
  static const Duration motionDuck = Duration(milliseconds: 160);
  // popovers grow out of their key on a spring and shrink back into it
  // (owner picked B on the scratch page, 2026-12-03): from 0.88 of their size,
  // faded in over the first 0.6 of the way, a little quicker going away
  static const double popoverOpenResponse = 0.3;
  static const double popoverCloseResponse = 0.2;
  static const double popoverGrowScale = 0.88;
  static const double popoverFadeShare = 0.6;
  // the card under a quick panel rises toward you on the panel's spring and
  // settles back (owner picked C on the scratch page, 2026-12-03): 4% larger,
  // never more than 12 px wider, about a point in the cover
  static const double panelRiseScale = 0.04;
  static const double panelRiseMax = 12;
  static const Alignment panelRiseAbout = Alignment(0, -0.2);
  // a title's page fades in over the Library while the cover flies into its
  // poster, and out while it flies home (owner picked C on the scratch page,
  // 2026-12-03); the times match that page's springs as they look
  static const Duration pageFadeIn = Duration(milliseconds: 420);
  static const Duration pageFadeOut = Duration(milliseconds: 360);
  // the same under a finger
  static const Duration touchPageFadeIn = Duration(milliseconds: 300);
  static const Duration touchPageFadeOut = Duration(milliseconds: 250);
  static const Duration tipDelay = Duration(milliseconds: 400);

  // feedback on the Detail top (owner, 2026-11-22): a progress segment lights
  // or goes dark; a picture fades in the first time and fades over the one
  // before on a change, never swapped in place
  static const Duration motionSegment = Duration(milliseconds: 120);
  static const Duration motionFirstFade = Duration(milliseconds: 200);
  static const Duration motionPictureChange = Duration(milliseconds: 400);

  // the wordmark takes turns with the load count while the background work
  // loads (owner, 2026-11-22): a split flap with a small bounce and a shade on
  // the turning half; each digit flaps on its own as it changes; "Loaded"
  // holds a moment before Konsou comes back
  static const Duration motionFlap = Duration(milliseconds: 360);
  static const Duration motionFlapTick = Duration(milliseconds: 240);
  static const Duration countTurn = Duration(seconds: 4);
  static const Duration wordmarkTurn = Duration(seconds: 4);
  static const Duration allLoadedHold = Duration(seconds: 2);

  // one full turn of the sync cloud's arrows (owner, 2026-12-24)
  static const Duration cloudTurn = Duration(milliseconds: 1600);

  // the Support picture: how long it moves in, how long the house waits
  // before its lights come on, and how long they flicker
  static const Duration nightOpen = Duration(milliseconds: 3200);
  static const Duration nightLampWait = Duration(milliseconds: 700);
  static const Duration nightLampTime = Duration(milliseconds: 1500);
  // the page coming back after a long scene, and the wave goodbye
  static const Duration motionPageBack = Duration(milliseconds: 450);
  static const Duration motionGoodbye = Duration(milliseconds: 2500);

  // timings of things that run on their own, not of a slide or a fade
  // (owner, 2026-11-30, moved here from the files that held them): a sweep
  // across a button or a skeleton, how long a hover waits, how long a key is
  // held, how long a toast stays
  // a skeleton breathes, every one in step, and waits before it shows so a
  // quick answer never flashes it (owner, 2026-12-10, option E)
  static const Duration skeletonBreath = Duration(milliseconds: 1600);
  static const Duration skeletonWait = Duration(milliseconds: 150);
  // rows that replace a skeleton rise into place, the top row first
  static const Duration arriveStagger = Duration(milliseconds: 30);
  // the lines of the Support page come up slower and from further down
  static const double supportRise = 14;
  static const Duration supportRiseWait = Duration(milliseconds: 350);
  static const Duration supportRiseStagger = Duration(milliseconds: 150);
  static const Duration buttonSweep = Duration(milliseconds: 720);
  static const Duration buttonSweepFirst = Duration(milliseconds: 600);
  static const Duration buttonSweepGap = Duration(seconds: 6);
  // long enough to cross from the anchor onto the popover, no longer
  static const Duration hoverCloseDelay = Duration(milliseconds: 100);
  // a Library row Undo changed fades from lit to rest (owner, 2026-12-22)
  static const Duration litFade = Duration(seconds: 1);
  static const Duration motionPeekDown = Duration(milliseconds: 380);
  static const Duration motionPeekBack = Duration(milliseconds: 520);
  static const Duration toastMessageTime = Duration(seconds: 4);
  static const Duration toastActionTime = Duration(seconds: 6);
  static double get flapShade => palette.flapShade;
  static const double flapBounce = 8;
  // a lamp waiting on something is an empty ring
  static const double lampRing = 2;
}
