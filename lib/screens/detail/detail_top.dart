import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../design/tokens.dart';
import '../../components/page_frame.dart';
import 'detail_frame.dart';
import 'hero_ground.dart';
import 'jump_bar.dart';
import '../../components/touch_target.dart';

/// The top of the Detail page: the [header] and the user's [controls] at the
/// foot of its left side, always on the page's own black, and the title's
/// picture at the right, lighting only what is beside it ([HeroGround]). The
/// back button floats above. On a phone width the picture runs across the
/// top and the rest stands centred under it. On a phone's side it fills the
/// screen down to the jump bar, the text beside the back button. With no
/// picture to show it is only as tall as its text.
class DetailTop extends StatelessWidget {
  const DetailTop({
    super.key,
    required this.malId,
    required this.header,
    this.entryId,
    this.controls,
    this.hidden = false,
    this.fills = true,
  });

  final int? malId;
  final Widget header;

  /// The Library entry the page was opened from: its cover flies into
  /// place.
  final String? entryId;

  final Widget? controls;

  /// Streamer mode on an adult title: no pictures.
  final bool hidden;

  /// Whether it fills a phone's low screen; off when what comes after it has
  /// to be seen at once.
  final bool fills;

  /// Where the top's content starts at the highest, from the top of the page:
  /// a step below the back button floating over it.
  static double get titleTop =>
      PageFrame.edge + TouchTarget.keyHeight + Tokens.space3;

  // how much of the picture the text may run over, where it has faded out
  static const _overArt = 0.2;

  // how far a phone's text stands up into the picture's faded foot
  static const _phoneLift = Tokens.space5 * 2;

  // where a phone's text starts on its side: past the back button, which
  // leaves no height to stand under; with no picture it ends short of ⋯ alike
  static const _besideBack =
      PageFrame.edge + Tokens.touchTarget + Tokens.space4;

  @override
  Widget build(BuildContext context) {
    final malId = this.malId;
    final pictures = !hidden && malId != null;
    final phone = DetailFrame.isPhone(context);
    final side = DetailFrame.sideOf(context);
    final lowHeight = DetailFrame.lowHeightOf(context);
    final onSide = lowHeight != null;
    final left = onSide ? _besideBack : side;
    final least = lowHeight == null
        ? Tokens.heroHeight
        : max(0.0, lowHeight - JumpBar.height);
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: phone
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        header,
        if (controls != null) ...[
          SizedBox(height: onSide ? Tokens.space4 : Tokens.space5),
          controls!,
        ],
      ],
    );
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final art = HeroGround.artWidthFor(width, height: least);
        final beside = pictures && !phone
            ? width - left - art * (1 - _overArt)
            : width - left - (onSide ? _besideBack : side);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            if (pictures)
              Positioned.fill(
                child: HeroGround(
                  malId: malId,
                  entryId: entryId,
                  phone: phone,
                  artWidth: phone ? width : art,
                ),
              ),
            ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: pictures && !phone && (fills || !onSide) ? least : 0,
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  left,
                  switch (pictures && phone) {
                    true => HeroGround.phoneHeightFor(width) - _phoneLift,
                    false => onSide ? PageFrame.edge : titleTop,
                  },
                  side,
                  switch (phone) {
                    true => Tokens.space5,
                    false => onSide ? Tokens.space4 : side,
                  },
                ),
                child: Align(
                  alignment: phone
                      ? Alignment.bottomCenter
                      : Alignment.bottomLeft,
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: min(Tokens.heroTextWidth, beside),
                    ),
                    child: text,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
