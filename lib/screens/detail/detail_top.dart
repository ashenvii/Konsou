import 'package:flutter/widgets.dart';

import '../../app/cover_view.dart';
import '../../app/providers.dart';
import '../../components/cover_hero.dart';
import '../../components/cover_well.dart';
import '../../components/fading_portal.dart';
import '../../components/page_frame.dart';
import '../../components/pressable.dart';
import '../../design/tokens.dart';
import 'cover_viewer.dart';
import 'detail_frame.dart';
import 'hero_ground.dart';

/// The top of the Detail page: the cover as a poster in a well at the left,
/// and beside it, standing on the poster's foot, the [header], then the
/// [meta] line and the user's [controls]. Behind it all, the
/// page lit by the cover ([HeroGround]). A click on the poster opens the
/// cover full size. The back button floats above. On a phone width the
/// poster sits on top, centred, and the rest centred under it.
class DetailTop extends StatelessWidget {
  const DetailTop({
    super.key,
    required this.malId,
    required this.header,
    this.entryId,
    this.meta,
    this.controls,
    this.hidden = false,
    this.loading = false,
  });

  final int? malId;
  final Widget header;

  /// The Library entry the page was opened from: its cover flies into the
  /// poster.
  final String? entryId;

  final Widget? meta;
  final Widget? controls;

  /// Streamer mode on an adult title: no pictures.
  final bool hidden;

  /// The title's details are not in yet, so the cover may still be found.
  final bool loading;

  /// Where the title's first line starts, from the top of the page: below the
  /// back button floating over it, with room to breathe.
  static const titleTop =
      Tokens.controlHeight + 2 * PageFrame.edge + Tokens.space5;

  // the gaps between the parts, from the one scale
  static const _metaGap = Tokens.space3;
  static const _controlsGap = Tokens.space4 + Tokens.space1;
  static const _posterGap = Tokens.space5 + Tokens.space2;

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
          if (meta != null) ...[const SizedBox(height: _metaGap), meta!],
          if (controls != null) ...[
            const SizedBox(height: _controlsGap),
            controls!,
          ],
        ],
      ),
    );
    return Stack(
      children: [
        if (pictures) Positioned.fill(child: HeroGround(malId: malId)),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            PageFrame.edge,
            titleTop,
            PageFrame.edge,
            Tokens.space5 + Tokens.space1,
          ),
          child: phone
              ? Column(
                  children: [
                    if (pictures) ...[
                      _Poster(malId: malId, entryId: entryId, loading: loading),
                      const SizedBox(height: _posterGap),
                    ],
                    text,
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (pictures) ...[
                      _Poster(malId: malId, entryId: entryId, loading: loading),
                      const SizedBox(width: _posterGap),
                    ],
                    Flexible(child: text),
                  ],
                ),
        ),
      ],
    );
  }
}

/// The cover in a sunk well, lifted off the picture behind by a shadow. A
/// click opens it full size in a [CoverViewer].
class _Poster extends StatefulWidget {
  const _Poster({
    required this.malId,
    required this.entryId,
    required this.loading,
  });

  final int malId;
  final String? entryId;
  final bool loading;

  @override
  State<_Poster> createState() => _PosterState();
}

class _PosterState extends State<_Poster> with FadingPortalOwner<_Poster> {
  static const _coverWidth = Tokens.detailPosterWidth - CoverWell.inset;

  @override
  Widget build(BuildContext context) {
    return FadingPortal(
      controller: portal,
      visible: portalOpen,
      overlay: (context) =>
          CoverViewer(malId: widget.malId, onClose: closePortal),
      child: Pressable(
        label: 'Open the cover full size',
        onPressed: openPortal,
        // the poster stands off the page: a drop shadow under its well
        builder: (context, state) => DecoratedBox(
          decoration: const BoxDecoration(
            borderRadius: Tokens.wellCorners,
            boxShadow: [
              BoxShadow(
                color: Tokens.shadow,
                blurRadius: Tokens.shadowBlur,
                offset: Offset(0, Tokens.shadowDrop),
              ),
            ],
          ),
          child: CoverWell(
            child: CoverHero(
              entryId: widget.entryId,
              child: CoverView(
                lane: Lane.page,
                malId: widget.malId,
                width: _coverWidth,
                loading: widget.loading,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
