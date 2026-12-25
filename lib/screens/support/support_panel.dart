import 'dart:math' show max, min, pi;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../app/panel_page.dart';
import '../../app/shortcuts.dart' show goBack;
import '../../components/smooth_scroll.dart';
import '../../components/solid_icon_button.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';
import 'nekomimi_stage.dart';
import 'support_keys.dart';
import 'support_stage.dart';
import 'support_words.dart';

/// Support on a phone: [picture] with the words scrolling over it, under a
/// foot that stays with the keys. [up], the words are under the picture;
/// otherwise beside it.
class SupportPanel extends StatelessWidget {
  const SupportPanel({super.key, required this.picture, required this.up});

  final Widget picture;
  final bool up;

  /// Whether the words go under the picture: a screen taller than wide, or too
  /// narrow for both beside each other.
  static bool isUp(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    return screen.height > screen.width ||
        screen.width < Tokens.supportFootSide;
  }

  @override
  Widget build(BuildContext context) {
    final bars = MediaQuery.paddingOf(context);
    return SupportStage(
      builder: (context, donate) => Stack(
        fit: StackFit.expand,
        children: [
          StageLeaves(child: picture),
          CustomMultiChildLayout(
            delegate: _WordsOverFoot(room: _footTop(context)),
            children: [
              LayoutId(
                id: _Part.words,
                child: up ? _UpWords(bars: bars) : _SideWords(bars: bars),
              ),
              LayoutId(
                id: _Part.foot,
                child: up
                    ? _UpFoot(
                        bars: bars,
                        top: _footTop(context),
                        donate: donate,
                      )
                    : _SideFoot(
                        bars: bars,
                        top: _footTop(context),
                        donate: donate,
                      ),
              ),
            ],
          ),
          Positioned(
            left: up ? 0 : bars.left + Tokens.supportWordsSide,
            right: 0,
            top: 0,
            height: Tokens.panelPullHeight,
            child: PanelPull(child: up ? const _Grip() : null),
          ),
          if (!up)
            // the words begin right under this line
            const Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: Tokens.space4,
              child: PanelPull(),
            ),
          Positioned(
            right: bars.right + Tokens.space1,
            top: Tokens.space1,
            child: SolidIconButton(
              icon: AppIcons.close,
              label: 'Close',
              onPressed: () => goBack(context),
            ),
          ),
        ],
      ),
    );
  }

  static double _footTop(BuildContext context) =>
      NekomimiOnKey.getRoom(context) + Tokens.space1;
}

enum _Part { words, foot }

// the foot at the bottom, and the words down to its key: a line scrolled into
// view is never left under the foot
class _WordsOverFoot extends MultiChildLayoutDelegate {
  _WordsOverFoot({required this.room});

  /// How much of the foot, over its key, the words show through.
  final double room;

  @override
  void performLayout(Size size) {
    final foot = layoutChild(_Part.foot, BoxConstraints.loose(size));
    positionChild(_Part.foot, Offset(0, size.height - foot.height));
    layoutChild(
      _Part.words,
      BoxConstraints.tightFor(
        width: size.width,
        height: min(size.height, size.height - foot.height + room),
      ),
    );
    positionChild(_Part.words, Offset.zero);
  }

  @override
  bool shouldRelayout(_WordsOverFoot old) => old.room != room;
}

class _Grip extends StatelessWidget {
  const _Grip();

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: Container(
      margin: const EdgeInsets.only(top: Tokens.space2),
      width: Tokens.panelGripWidth,
      height: Tokens.space1,
      decoration: BoxDecoration(
        color: Tokens.ink.withValues(alpha: 0.5),
        borderRadius: Tokens.coverCorners,
      ),
    ),
  );
}

class _UpWords extends StatelessWidget {
  const _UpWords({required this.bars});

  final EdgeInsets bars;

  @override
  Widget build(BuildContext context) {
    final heading =
        MediaQuery.textScalerOf(context).scale(Tokens.supportHeadingUp) *
        Tokens.lineHeightTitle;
    final room = NekomimiOnKey.getRoom(context) + Tokens.space1;
    return LayoutBuilder(
      builder: (context, place) {
        // the heading is in view whatever the size, so the words are seen to
        // go on under the foot
        final top = max(
          Tokens.panelPullHeight,
          min(Tokens.supportWordsTop, place.maxHeight - room - heading),
        );
        return SmoothScroll(
          builder: (context, controller) => SingleChildScrollView(
            controller: controller,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // the picture sinks into the dark the words stand on, which
                // goes on past the last line for a pull past the end
                Positioned(
                  left: 0,
                  right: 0,
                  top: top - _before,
                  bottom: -place.maxHeight,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: _sinks,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Tokens.supportGround.withValues(alpha: 0),
                                Tokens.supportGround.withValues(alpha: 0.9),
                                Tokens.supportGround,
                              ],
                              stops: const [0, 0.43, 1],
                            ),
                          ),
                        ),
                      ),
                      const Expanded(
                        child: ColoredBox(color: Tokens.supportGround),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    bars.left + _edge,
                    top,
                    bars.right + _edge,
                    room,
                  ),
                  child: const SupportWords(
                    headingSize: Tokens.supportHeadingUp,
                    gap: Tokens.space3,
                    namesRoute: true,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // from how far over the words to how far down it takes to go dark
  static const _before = 46.0;
  static const _sinks = 140.0;
}

const _edge = 20.0;

class _UpFoot extends StatelessWidget {
  const _UpFoot({required this.bars, required this.top, required this.donate});

  final EdgeInsets bars;
  final double top;
  final VoidCallback donate;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _FootShade(fade: 60),
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        bars.left + _edge,
        top,
        bars.right + _edge,
        bars.bottom + Tokens.space4,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // the foot takes room from the words, so its small text grows only
          // so far
          DonateBlock(onPressed: donate, noteScale: 1.25),
          const SizedBox(height: Tokens.space2),
          _freeWays,
        ],
      ),
    ),
  );
}

Widget get _freeWays => MediaQuery.withClampedTextScaling(
  maxScaleFactor: 1.15,
  child: const FreeWays(),
);

class _SideWords extends StatelessWidget {
  const _SideWords({required this.bars});

  final EdgeInsets bars;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, place) => Align(
      alignment: Alignment.centerLeft,
      child: SizedBox(
        // a larger text gets some of the picture's room
        width:
            bars.left +
            min(
              MediaQuery.textScalerOf(context).scale(_words),
              max(_words, place.maxWidth * 0.72 - bars.left),
            ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Tokens.supportGround.withValues(alpha: 0.97),
                Tokens.supportGround.withValues(alpha: 0.97),
                Tokens.supportGround.withValues(alpha: 0),
              ],
              stops: const [0, 0.84, 1],
            ),
          ),
          child: SmoothScroll(
            builder: (context, controller) => SingleChildScrollView(
              controller: controller,
              padding: EdgeInsets.fromLTRB(
                bars.left + Tokens.space4,
                Tokens.space4,
                _fades,
                NekomimiOnKey.getRoom(context) + Tokens.space1,
              ),
              child: const SupportWords(
                headingSize: Tokens.text3,
                textSize: Tokens.supportText,
                gap: Tokens.space2,
                namesRoute: true,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  static const _words = Tokens.supportWordsSide - Tokens.space5;
  // where the dark thins out to the picture
  static const _fades = 60.0;
}

class _SideFoot extends StatelessWidget {
  const _SideFoot({
    required this.bars,
    required this.top,
    required this.donate,
  });

  final EdgeInsets bars;
  final double top;
  final VoidCallback donate;

  static const _fades = 50.0;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: Tokens.supportFootSide - Tokens.space5 + bars.left,
    child: CustomPaint(
      painter: const _FootShade(fade: 40, side: _fades),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          bars.left + Tokens.space4,
          top,
          _fades,
          bars.bottom + Tokens.space2,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  width: Tokens.supportKeySide,
                  child: DonateKey(
                    onPressed: donate,
                    height: Tokens.touchTarget,
                    logoHeight: Tokens.supportLogoSide,
                  ),
                ),
                const SizedBox(width: Tokens.space2),
                Expanded(child: _freeWays),
              ],
            ),
            const SizedBox(height: Tokens.space1),
            const DonateAddress(
              size: Tokens.supportNote,
              align: TextAlign.start,
            ),
          ],
        ),
      ),
    ),
  );
}

// the dark under the foot's keys, thinning out over [fade] at its top and over
// [side] at its right
class _FootShade extends CustomPainter {
  const _FootShade({required this.fade, this.side = 0});

  final double fade;
  final double side;

  static final _solid = Paint()..color = Tokens.supportGround;
  static final _thin = [
    Tokens.supportGround,
    Tokens.supportGround.withValues(alpha: 0),
  ];
  // one unit long and stretched on the canvas, so no size needs its own
  static final _along = Paint()
    ..shader = ui.Gradient.linear(Offset.zero, const Offset(1, 0), _thin);
  static final _round = Paint()
    ..shader = ui.Gradient.radial(Offset.zero, 1, _thin);
  static const _unit = Rect.fromLTRB(0, 0, 1, 1);

  @override
  void paint(Canvas canvas, Size size) {
    final right = size.width - side;
    canvas
      ..drawRect(Rect.fromLTRB(0, fade, right, size.height), _solid)
      ..save()
      ..translate(right, fade)
      ..save()
      ..rotate(-pi / 2)
      ..scale(fade, -right)
      ..drawRect(_unit, _along)
      ..restore()
      ..save()
      ..scale(side, size.height - fade)
      ..drawRect(_unit, _along)
      ..restore()
      ..scale(side, -fade)
      ..drawRect(_unit, _round)
      ..restore();
  }

  @override
  bool shouldRepaint(_FootShade old) => old.fade != fade || old.side != side;
}
