import 'package:flutter/widgets.dart';

import '../design/palette.dart';
import '../design/tokens.dart';
import 'motion.dart';
import 'spring_to.dart';
import 'touch_target.dart';

/// The app's one button face; every button is drawn on it. At rest it shows
/// a faint [face], or nothing where it sits in a bar, a field or a menu. The
/// pointer deepens it and a press shrinks it a little, at once. While [on] it
/// is one solid garnet, and it lands like a stamp as it comes on. [main] is
/// the same solid garnet for a screen's main action, and never stamps.
/// [tint] and the alphas set another wash, as Close turns red.
class FlatKey extends StatefulWidget {
  const FlatKey({
    super.key,
    required this.child,
    this.face = false,
    this.on = false,
    this.main = false,
    this.overPicture = false,
    this.atNight = false,
    this.sunk = false,
    this.lit = false,
    this._tint,
    this._litAlpha,
    this._sunkAlpha,
    this.corners = Tokens.keyCorners,
    this.shrink = true,
    this.words = false,
  });

  final Widget child;

  /// Shows as a button at rest.
  final bool face;

  /// The chosen one, or its panel is open.
  final bool on;

  /// The main action of a screen.
  final bool main;

  /// Stands on a picture, so the face gets a dark ground of its own.
  final bool overPicture;

  /// Over the Support page's night, which stays dark in both palettes.
  final bool atNight;
  final bool sunk;
  final bool lit;
  Color get tint => _tint ?? Tokens.ink;
  final Color? _tint;
  double get litAlpha =>
      _litAlpha ?? (face ? _palette.faceHoverAlpha : _palette.flatHoverAlpha);
  final double? _litAlpha;
  double get sunkAlpha =>
      _sunkAlpha ?? (face ? _palette.facePressAlpha : _palette.flatPressAlpha);
  final double? _sunkAlpha;

  Palette get _palette => atNight ? Palette.dark : Tokens.palette;
  final BorderRadius corners;

  /// Shrinks while pressed. Off for a menu row, which only deepens.
  final bool shrink;

  /// Holds words, whose letters wobble as they change size: under a finger it
  /// only deepens.
  final bool words;

  @override
  State<FlatKey> createState() => _FlatKeyState();
}

class _FlatKeyState extends State<FlatKey> with SingleTickerProviderStateMixin {
  // made the first time the key comes on, so most keys never have one
  AnimationController? _stamp;

  static const _stampCurve = Cubic(0.2, 0.8, 0.3, 1);

  // down past its size, then up to it
  static final _stampScale = TweenSequence([
    TweenSequenceItem(
      tween: Tween(
        begin: Tokens.stampFrom,
        end: Tokens.stampLow,
      ).chain(CurveTween(curve: _stampCurve)),
      weight: 45,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: Tokens.stampLow,
        end: 1.0,
      ).chain(CurveTween(curve: _stampCurve)),
      weight: 55,
    ),
  ]);
  static final _stampTurn = Tween(
    begin: Tokens.stampTurn,
    end: 0.0,
  ).chain(CurveTween(curve: const Interval(0, 0.45, curve: _stampCurve)));

  @override
  void didUpdateWidget(FlatKey old) {
    super.didUpdateWidget(old);
    if (!widget.on) {
      _stamp?.value = 1;
    } else if (!old.on && !MediaQuery.disableAnimationsOf(context)) {
      (_stamp ??= AnimationController(
        vsync: this,
        duration: Tokens.motionStamp,
      )).forward(from: 0);
    }
  }

  @override
  void dispose() {
    _stamp?.dispose();
    super.dispose();
  }

  Palette get _palette => widget._palette;

  Color _fill() {
    final wash = widget.sunk
        ? widget.sunkAlpha
        : (widget.lit ? widget.litAlpha : 0.0);
    if (widget.on || widget.main) {
      return wash == 0
          ? Tokens.popFill
          : Color.alphaBlend(
              Tokens.ink.withValues(alpha: Tokens.flatHoverAlpha),
              Tokens.popFill,
            );
    }
    final alpha = wash == 0 && widget.face ? _palette.faceAlpha : wash;
    final tint = (widget.atNight ? _palette.ink : widget.tint).withValues(
      alpha: alpha,
    );
    return widget.overPicture
        ? Color.alphaBlend(
            tint,
            _palette.panelFill.withValues(alpha: _palette.facePictureAlpha),
          )
        : tint;
  }

  @override
  Widget build(BuildContext context) {
    final edge = widget.face && !widget.on && !widget.main;
    // the garnet is there at once, as ink is under a stamp; the wash comes in
    // quickly and leaves slowly
    final duration = widget.on
        ? Duration.zero
        : chooseMotionDuration(
            context,
            widget.sunk || widget.lit
                ? Tokens.motionHoverIn
                : Tokens.motionHoverOut,
          );
    final sunk =
        widget.sunk && widget.shrink && !(widget.words && TouchTarget.active);
    // the shrink is a spring, so a press let go halfway turns straight back
    return SpringTo(
      value: sunk ? Tokens.pressScale : 1,
      response: sunk ? Tokens.springPressResponse : Tokens.springLiftResponse,
      damping: sunk ? Tokens.springDamping : Tokens.springLiftDamping,
      builder: (context, press, child) => AnimatedBuilder(
        animation: _stamp ?? kAlwaysCompleteAnimation,
        builder: (context, child) {
          final stamp = _stamp;
          final landing = stamp != null && stamp.isAnimating;
          final scale = landing ? _stampScale.evaluate(stamp) : press;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.diagonal3Values(scale, scale, 1)
              ..rotateZ(landing ? _stampTurn.evaluate(stamp) : 0),
            child: child,
          );
        },
        child: child,
      ),
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOut,
        decoration: BoxDecoration(color: _fill(), borderRadius: widget.corners),
        // over the face, so the edge takes no room from what is inside
        foregroundDecoration: BoxDecoration(
          borderRadius: widget.corners,
          border: Border.all(
            color: _palette.ink.withValues(
              alpha: edge ? _palette.faceEdgeAlpha : 0,
            ),
          ),
        ),
        child: widget.child,
      ),
    );
  }
}
