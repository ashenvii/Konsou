import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../design/tokens.dart';
import '../../components/height_report.dart';
import '../../components/page_frame.dart';
import 'detail_frame.dart';
import 'hero_ground.dart';
import 'title_cover.dart';
import 'jump_bar.dart';
import '../../components/touch_target.dart';

/// The top of the Detail page: the [header] and the user's [controls] at the
/// foot of its left side beside the whole cover ([TitleCover]). What is behind
/// them, a trailer's picture at the right, does not scroll and is the page's
/// own ([HeroGround]). The back button floats above. On a phone width the picture
/// runs across the top, the cover hangs out of its foot, and the rest stands
/// centred under it. On a phone's side it fills the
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
    this.bannerUrls = const [],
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

  /// See [HeroGround.bannerUrls].
  final List<String>? bannerUrls;

  /// Whether it fills a phone's low screen; off when what comes after it has
  /// to be seen at once.
  final bool fills;

  /// Where the top's content starts at the highest, from the top of the page:
  /// a step below the back button floating over it.
  static double get titleTop =>
      PageFrame.edge + TouchTarget.keyHeight + Tokens.space3;

  // how much of the picture the text may run over, where it is faint
  static const _overArt = 0.55;
  static const _overLowArt = 0.8;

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
    final content = LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final banner = HeroGround.bannerSizeFor(
          width,
          height: least,
          phone: phone,
          low: onSide,
        );
        final beside = pictures && !phone
            ? width -
                  left -
                  banner.width * (1 - (onSide ? _overLowArt : _overArt))
            : width - left - (onSide ? _besideBack : side);
        final coverWidth = TitleCover.widthFor(
          width,
          phone: phone,
          low: onSide,
        );
        final pictureHeight = HeroGround.phoneHeightFor(width);
        final words = ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: Tokens.heroTextWidth),
          child: text,
        );
        return Stack(
          clipBehavior: Clip.none,
          children: [
            if (pictures)
              Positioned.fill(
                child: WideCoverSpot(
                  malId: malId,
                  entryId: entryId,
                  phone: phone,
                  low: onSide,
                  bannerUrls: bannerUrls,
                ),
              ),
            if (pictures && phone)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: pictureHeight,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: TitleCover(
                    malId: malId,
                    entryId: entryId,
                    width: coverWidth,
                    maxHeight: pictureHeight - titleTop,
                  ),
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
                    true => pictureHeight + Tokens.space4,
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
                    constraints: BoxConstraints(maxWidth: max(0, beside)),
                    child: pictures && !phone
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              TitleCover(
                                malId: malId,
                                entryId: entryId,
                                width: coverWidth,
                                maxHeight: least - titleTop - Tokens.space4,
                                gap: onSide ? Tokens.space4 : Tokens.space5,
                              ),
                              Flexible(child: words),
                            ],
                          )
                        : words,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
    // the picture behind it is as tall
    final tell = DetailFrame.pictureHeightOf(context);
    return tell == null
        ? content
        : HeightReport(onHeight: tell, child: content);
  }
}
