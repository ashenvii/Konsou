import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/lit_cover.dart';
import '../../components/cover_hero.dart';
import '../../components/fading_portal.dart';
import '../../components/pressable.dart';
import '../../design/tokens.dart';
import 'cover_viewer.dart';
import 'expand_mark.dart';

/// The picture of the Detail top. The page stays the ground's black; the
/// title's cover stands at the right edge about as large as MAL has it, and
/// lights only what is beside it ([LitCover]). A click opens the whole cover.
/// On a phone width it runs across the top with no light. It moves with the
/// page and never changes size.
class HeroGround extends ConsumerWidget {
  const HeroGround({
    super.key,
    required this.malId,
    required this.artWidth,
    this.entryId,
    this.phone = false,
  });

  final int malId;

  /// The Library entry the page was opened from: its cover flies here.
  final String? entryId;
  final bool phone;

  /// How wide the picture is.
  final double artWidth;

  /// How wide the picture is on a page [width] wide whose top is [height]
  /// tall: the same shape however low the top is.
  static double artWidthFor(double width, {required double height}) => min(
    Tokens.heroArtWidth * height / Tokens.heroHeight,
    width * _artMostShare,
  );

  // on a narrow window the picture leaves the names their room
  static const _artMostShare = 0.4;

  /// How tall the picture is on a phone page [width] wide.
  static double phoneHeightFor(double width) => width * _phoneShare;
  static const _phoneShare = 0.9;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final drawn = LitCover.watchLook(ref, malId) != null;
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final height = phone ? phoneHeightFor(width) : box.maxHeight;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: height,
              child: LitCover(malId: malId, artWidth: artWidth, lit: !phone),
            ),
            Positioned(
              right: 0,
              top: 0,
              width: artWidth,
              height: height,
              child: _Art(malId: malId, entryId: entryId, drawn: drawn),
            ),
          ],
        );
      },
    );
  }
}

// the picture's place: where the cover flies to, and what opens it full size
// once it is drawn
class _Art extends StatefulWidget {
  const _Art({required this.malId, required this.entryId, required this.drawn});

  final int malId;
  final String? entryId;
  final bool drawn;

  @override
  State<_Art> createState() => _ArtState();
}

class _ArtState extends State<_Art> with FadingPortalOwner<_Art> {
  @override
  Widget build(BuildContext context) {
    final place = CoverHero.melting(entryId: widget.entryId);
    return FadingPortal(
      controller: portal,
      visible: portalOpen,
      ownLayer: true,
      overlay: (context) =>
          CoverViewer(malId: widget.malId, onClose: closePortal),
      child: !widget.drawn
          ? place
          : Pressable(
              label: 'Open the cover full size',
              onPressed: openPortal,
              builder: (context, state) =>
                  ExpandMark(lit: state.hovered || state.focused, child: place),
            ),
    );
  }
}
