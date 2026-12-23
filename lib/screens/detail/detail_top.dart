import 'package:flutter/widgets.dart';

import '../../app/cover_view.dart';
import '../../app/providers.dart';
import '../../components/cover_hero.dart';
import '../../components/fading_portal.dart';
import '../../components/page_frame.dart';
import '../../components/pressable.dart';
import '../../design/tokens.dart';
import 'cover_viewer.dart';
import 'detail_frame.dart';
import 'expand_mark.dart';
import 'hero_ground.dart';
import 'tone_light.dart';

/// The top of the Detail page: the cover, lifted off the page, at the left,
/// and beside it, standing on the cover's foot, the [header], then the
/// user's [controls]. Behind it all, the
/// page lit by the cover with one of MAL's pictures as a banner across it
/// ([HeroGround]), and the cover's tone glowing behind it; the top
/// stands a step lower to show the banner. A click on the cover opens it
/// full size. The back button floats above. On a phone width the
/// cover sits on top, centred, and the rest centred under it.
class DetailTop extends StatelessWidget {
  const DetailTop({
    super.key,
    required this.malId,
    required this.header,
    this.entryId,
    this.bannerUrl,
    this.controls,
    this.hidden = false,
    this.loading = false,
  });

  final int? malId;
  final Widget header;

  /// The Library entry the page was opened from: its cover flies into
  /// place.
  final String? entryId;

  /// One of MAL's pictures of the title, for the banner; the cover stands in
  /// without one.
  final String? bannerUrl;

  final Widget? controls;

  /// Streamer mode on an adult title: no pictures.
  final bool hidden;

  /// The title's details are not in yet, so the cover may still be found.
  final bool loading;

  /// Where the top's content starts, from the top of the page: a step below
  /// the back button floating over it.
  static const titleTop = PageFrame.edge + Tokens.controlHeight + Tokens.space3;

  /// How much lower the content starts when the banner shows, so it reads as
  /// a band above the cover.
  static double bannerDrop({required bool phone}) =>
      phone ? Tokens.heroBannerDropPhone : Tokens.heroBannerDrop;

  // the gaps between the parts, from the one scale
  static const _controlsGap = Tokens.space4 + Tokens.space1;
  static const _coverGap = Tokens.space5 + Tokens.space2;

  @override
  Widget build(BuildContext context) {
    final malId = this.malId;
    final pictures = !hidden && malId != null;
    final phone = DetailFrame.isPhone(context);
    final text = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: Tokens.detailTextWidth),
      child: Column(
        crossAxisAlignment: phone
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          header,
          if (controls != null) ...[
            const SizedBox(height: _controlsGap),
            controls!,
          ],
        ],
      ),
    );
    final liftedCover = pictures
        ? _LiftedCover(malId: malId, entryId: entryId, loading: loading)
        : const SizedBox.shrink();
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (pictures)
          Positioned.fill(
            child: HeroGround(malId: malId, bannerUrl: bannerUrl),
          ),
        // the cover's glow ends at the top's foot
        ClipRect(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              PageFrame.edge,
              titleTop + (pictures ? bannerDrop(phone: phone) : 0),
              PageFrame.edge,
              Tokens.space5 + Tokens.space1,
            ),
            child: phone
                ? Column(
                    // as wide as the page, or a short name leaves it at the left
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (pictures) ...[
                        Center(child: liftedCover),
                        const SizedBox(height: _coverGap),
                      ],
                      Center(child: text),
                    ],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (pictures) ...[
                        liftedCover,
                        const SizedBox(width: _coverGap),
                      ],
                      Flexible(child: text),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

/// The cover with rounded corners, lifted off the picture behind by a shadow,
/// with the cover's tone glowing behind it as light off the art. A click
/// opens it full size in a [CoverViewer].
class _LiftedCover extends StatefulWidget {
  const _LiftedCover({
    required this.malId,
    required this.entryId,
    required this.loading,
  });

  final int malId;
  final String? entryId;
  final bool loading;

  @override
  State<_LiftedCover> createState() => _LiftedCoverState();
}

class _LiftedCoverState extends State<_LiftedCover>
    with FadingPortalOwner<_LiftedCover> {
  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned(
        left: -ToneGlow.reach,
        top: -ToneGlow.reach,
        right: -ToneGlow.reach,
        bottom: -ToneGlow.reach,
        child: IgnorePointer(
          child: ToneLight(
            malId: widget.malId,
            builder: (context, tone, strength, _) =>
                ToneGlow(tone: tone, strength: strength),
          ),
        ),
      ),
      _framed(),
    ],
  );

  Widget _framed() {
    return FadingPortal(
      controller: portal,
      visible: portalOpen,
      ownLayer: true,
      overlay: (context) =>
          CoverViewer(malId: widget.malId, onClose: closePortal),
      child: Pressable(
        label: 'Open the cover full size',
        onPressed: openPortal,
        // the cover stands off the page on a drop shadow
        builder: (context, state) => DecoratedBox(
          decoration: const BoxDecoration(
            borderRadius: Tokens.coverCorners,
            boxShadow: [
              BoxShadow(
                color: Tokens.shadow,
                blurRadius: Tokens.shadowBlur,
                offset: Offset(0, Tokens.shadowDrop),
              ),
            ],
          ),
          child: ExpandMark(
            lit: state.hovered || state.focused,
            child: ClipRRect(
              borderRadius: Tokens.coverCorners,
              child: CoverHero(
                entryId: widget.entryId,
                child: CoverView(
                  lane: Lane.page,
                  malId: widget.malId,
                  width: Tokens.detailCoverWidth,
                  loading: widget.loading,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
