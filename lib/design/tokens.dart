import 'package:flutter/painting.dart';

/// Every color, size, space and duration the app uses.
abstract final class Tokens {
  // colors
  // black and garnet, picked by the owner 2026-11-22 from a live rig. Pop is
  // the owner's D83B55 lightened a notch to pass 4.5:1 on every fill; red is
  // a true red (orange read wrong), the usual dark-mode system red.
  // one ground on every page: a soft black (owner, 2026-12-22)
  static const Color ground = Color(0xFF111113);
  static const Color ink = Color(0xFFF6F4F5);
  static const Color inkSoft = Color(0xFFCFC9CC);
  static const Color inkMuted = Color(0xFF9A9296);
  // garnet as text, icons and lines: hover, your score, a focus ring
  static const Color pop = Color(0xFFE0526A);
  // garnet as a fill: a button that is on, the main action, a badge. Stronger
  // than pop, which has to read as small text (owner, 2026-12-22)
  static const Color popFill = Color(0xFFC8324F);
  // text and marks on a garnet fill, 5.2:1
  static const Color onPop = Color(0xFFFFFFFF);
  // the ordinary star gold, for MyAnimeList's score only (owner, 2026-11-21)
  static const Color star = Color(0xFFF2B33D);
  // the second hue, for what is live and what is done (owner, 2026-12-11,
  // DECISIONS "Airing is live green"): a title on the air, the Completed
  // check and Stats' Completed slice. The mint measured from the owner's
  // screenshots (notes/design/tokens.md); confirm it against the console icon
  static const Color live = Color(0xFF3DD6A0);
  // the airing tag's ground, live at 16%
  static const Color liveWash = Color(0x293DD6A0);
  // a check on a live fill: ink is too light on the green
  static const Color onLive = Color(0xFF09090B);
  static const Color red = Color(0xFFFF453A);
  // fill of secondary buttons, fields and panels
  static const Color surface = Color(0xFF18181B);
  static const Color line = Color(0xFF3A383B);
  static const Color shadow = Color(0x8C000000);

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
  static const Color railFill = Color(0xFF18181B);

  // the picture behind the title bar and the rail (owner, 2026-12-23): the
  // evening's colours mixed half and half with railFill, the two lights 60
  // to 40. Decoration only, nothing is read from them
  static const Color sceneSky = Color(0xFF1E191F);
  static const Color sceneSkyLow = Color(0xFF2E2027);
  static const Color sceneRoof = Color(0xFF312C33);
  static const Color sceneRoofLine = Color(0xFF28242A);
  static const Color sceneWall = Color(0xFF262228);
  static const Color sceneBeam = Color(0xFF3A333B);
  static const Color sceneDark = Color(0xFF171619);
  static const Color sceneWire = Color(0xFF3A343B);
  static const Color scenePole = Color(0xFF322D34);
  static const Color sceneWood = Color(0xFF372E34);
  static const Color scenePetalLight = Color(0xFF81636C);
  static const Color scenePetal = Color(0xFF6C4C56);
  static const Color scenePetalDeep = Color(0xFF4B333D);
  static const Color sceneCore = Color(0xFF592738);
  static const Color sceneLit = Color(0xFFA36859);
  static const Color sceneLamp = Color(0xFFA38E74);
  // where its cherry branch starts: past the wordmark and the place kept for
  // the sync cloud
  static const double sceneBranchLeft = 170;

  static const Color wellFill = Color(0xFF0A0A0C);
  static const Color popSelect = Color(0xFF8A2537);
  static const Color lampOff = Color(0xFF2A282D);
  static const Color edgeLight = Color(0x0DFFFFFF);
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
  static const Color checkboxEdge = Color(0xFF6B6569);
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
  static const double skeletonAlpha = 0.08;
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
  static const double progressBedAlpha = 0.18;
  static const double wideCardMinWidth = 360;
  // a pressed card shrinks less than a key: a big surface moves more for the
  // same share (Claude's pick, 2026-12-03)
  static const double cardPressScale = 0.98;
  static const double popoverWidth = 290;

  // a sheet over the page, as Detail's Your entry (DECISIONS "Detail, round
  // 4", owner, 2026-12-03): its width on a window with room for it
  static const double sheetWidth = 480;

  // the Detail page's section bar once stuck (DECISIONS "Detail, round 2",
  // Its ground B, owner, 2026-12-03): the rail fill at barGlassAlpha over the
  // page blurred by barBlur and saturated by barSaturate, and a fade
  // barFadeHeight tall under it from barFadeAlpha to nothing. Below
  // phoneWidth (owner, 2026-12-03, Material's compact window class) a page
  // takes its phone layout
  static const double barGlassAlpha = 0.72;

  // the Detail action row's groups (DECISIONS "Detail, round 8", Action row
  // C, owner, 2026-12-04): the episode count and your score each stand on a
  // plate of the ground at 45% over the lit top
  static const Color actionPlate = Color(0x73111113);
  static const double barBlur = 24;
  static const double barSaturate = 1.4;
  static const double barFadeHeight = 18;
  static const double barFadeAlpha = 0.55;
  static const double phoneWidth = 600;

  static const Color popWash = Color(0x2EE0526A);
  // the filters stand beside the page this wide; in a window narrower than
  // filterSideMinWidth they are a sheet up from the foot
  static const double filterPanelWidth = 360;
  static const double filterSideMinWidth = 800;
  // Auto's narrowest card in a window narrower than narrowWindowWidth
  static const double gridCardNarrowMinWidth = 150;
  static const double narrowWindowWidth = 400;

  // the quick panel's place and the page under it (DECISIONS "Library fixes
  // and quick panel, round 10", owner, 2026-11-26): the gap between a card and
  // its panel, and Quick search's dim, shared by both
  static const double besideGap = 6;
  static const double dimAlpha = 0.78;

  // the Library top's Display panel (DECISIONS "Library top, locked", owner,
  // 2026-11-29): an on or off chip, as Properties are
  static const double chipHeight = 28;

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

  // the Library's Find field, a first guess for the owner to tune.
  static const double findFieldWidth = 240;

  // key cap C, locked by the owner 2026-11-13: a face and a slab under it
  static const Color keyCapFace = Color(0xFF2C2B2E);
  static const Color keyCapSlab = Color(0xFF222124);
  // a plain grey fill: the status chip, Planned in Stats
  static const Color greyFill = Color(0xFF3A383D);
  static const double keyDepth = 4;
  // flat tools (owner, 2026-12-03, option B): a shape only under the pointer,
  // a white wash at hover and a deeper one pressed, the key shrinking a little
  static const double flatHoverAlpha = 0.08;
  static const double flatPressAlpha = 0.13;
  static const double pressScale = 0.95;
  // the one button (owner, 2026-12-22): the ink at 10% with a faint edge, so
  // it reads as a button on any ground; over a picture it stands on the panel
  // fill at facePictureAlpha
  static const double faceAlpha = 0.10;
  static const double faceHoverAlpha = 0.16;
  static const double facePressAlpha = 0.21;
  static const double faceEdgeAlpha = 0.09;
  static const double facePictureAlpha = 0.86;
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
  // fields and floating panels (owner, 2026-12-03, field B and menu B): a
  // filled field a step over the page, lighter under the pointer, a garnet
  // ring at fieldFocusAlpha while typing in it; panels lifted above the bar
  // with a faint edge
  static const Color fieldFill = Color(0xFF1C1B1F);
  static const Color fieldHover = Color(0xFF242328);
  static const double fieldFocusAlpha = 0.55;
  static const Color panelFill = Color(0xFF1B1A1E);
  static const Color panelEdge = Color(0xFF2A282D);
  static const double keyPadX = 6;
  static const double keyPadY = 2;

  // the quick search button in the top bar
  static const Color wellEdge = Color(0xFF151517);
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
  // the poster at the left of the Detail top (B1, owner, 2026-11-22), and
  // the top lit by its own cover: blurred this much, darkened to this share
  // and saturated by this, then fading into the bar from this share of its
  // height (Light B, owner, 2026-12-03)
  static const double detailCoverWidth = 200;
  static const double heroBlur = 60;
  static const double heroBrightness = 0.5;
  static const double heroSaturate = 1.4;
  static const double heroFadeFrom = 0.35;
  // over it, one of MAL's pictures as a soft banner across the top: this
  // tall, blurred, darkened and saturated this much, solid down to this share
  // of its height and gone at its foot; the poster and title stand this much
  // lower to show it, less on a phone width (Detail top, round 10, owner,
  // 2026-12-11)
  static const double heroBannerHeight = 270;
  static const double heroBannerBlur = 40;
  static const double heroBannerBrightness = 0.85;
  static const double heroBannerSaturate = 1.4;
  static const double heroBannerFadeFrom = 0.28;
  static const double heroBannerDrop = 56;
  static const double heroBannerDropPhone = 28;
  // the cover's tone on the Detail page (the council, owner, 2026-12-11):
  // drawn at one lightness and at most this chroma (OKLCH); a tone under the
  // least chroma is grey and gets no tint. It glows behind the poster at this
  // alpha in its middle, reaching this share of the poster's width past its
  // edge, and washes the facts band from this alpha at its top to nothing at
  // this share of its height. A tone this close to garnet's hue is drawn at
  // half, so it never competes with the keys
  static const double toneLightness = 0.62;
  static const double toneMaxChroma = 0.09;
  static const double toneMinChroma = 0.035;
  static const double toneGlow = 0.16;
  static const double toneGlowReach = 0.8;
  static const double toneWash = 0.06;
  static const double toneWashTo = 0.5;
  static const double toneNearPopDegrees = 25;
  // the widest a column of running text gets, about 90 characters
  // Settings: the list of parts at the left, the column of groups beside it,
  // and the least height of a row in a group (owner, 2026-12-22, round 2, A)
  static const double settingsListWidth = 200;
  static const double settingsListItem = 44;
  static const double settingsWidth = 680;
  static const double settingsRowHeight = 60;
  static const double detailTextWidth = 720;
  // Detail body (DECISIONS "Detail body, layout A"): the title's facts in a
  // column detailFactsWidth wide at the left, beside the sections
  static const double detailFactsWidth = 260;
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
  // a trailer's picture in a peeking row is never narrower than this
  static const double videoMinWidth = 240;

  // line height for text that can wrap onto a second line (owner, 2026-11-13);
  // single-line labels stay at 1 inside their fixed controls.
  static const double lineHeightWrapped = 1.4;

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
  // bounce. Apple's own default for moving things is 1 and 0.3 to 0.4; a
  // press goes down faster so it answers the click at once (Claude's pick)
  static const double springResponse = 0.35;
  static const double springDamping = 1;
  static const double springPressResponse = 0.15;
  // a button let go comes up with a little give (owner, 2026-12-22)
  static const double springLiftResponse = 0.2;
  static const double springLiftDamping = 0.6;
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
  static const Duration tipDelay = Duration(milliseconds: 400);

  // feedback on the Detail top (owner, 2026-11-22): a progress segment lights
  // or goes dark; a picture fades in the first time and fades over the one
  // before on a change, never swapped in place
  static const Duration motionSegment = Duration(milliseconds: 120);
  static const Duration motionFirstFade = Duration(milliseconds: 200);
  static const Duration motionPictureChange = Duration(milliseconds: 400);

  // the wordmark takes turns with the load count while the background work
  // loads (owner, 2026-11-22): a split flap with a small bounce and a shade on
  // the turning half; each digit flaps on its own as it changes; "All loaded"
  // holds a moment before Konsou comes back
  static const Duration motionFlap = Duration(milliseconds: 360);
  static const Duration motionFlapTick = Duration(milliseconds: 240);
  static const Duration countTurn = Duration(seconds: 4);
  static const Duration wordmarkTurn = Duration(seconds: 4);
  static const Duration allLoadedHold = Duration(seconds: 2);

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
  static const Duration buttonSweep = Duration(milliseconds: 720);
  static const Duration buttonSweepFirst = Duration(milliseconds: 600);
  static const Duration buttonSweepGap = Duration(seconds: 6);
  static const Duration hoverOpenDelay = Duration(milliseconds: 60);
  // long enough to cross from the anchor onto the popover, no longer
  static const Duration hoverCloseDelay = Duration(milliseconds: 100);
  // a Library row Undo changed fades from lit to rest (owner, 2026-12-22)
  static const Duration litFade = Duration(seconds: 1);
  static const Duration toastMessageTime = Duration(seconds: 4);
  static const Duration toastActionTime = Duration(seconds: 6);
  static const double flapShade = 0.55;
  static const double flapBounce = 8;
  // a lamp waiting on something is an empty ring
  static const double lampRing = 2;
}
