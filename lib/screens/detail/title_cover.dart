import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/lit_cover.dart';
import '../../components/cover_hero.dart';
import '../../components/cover_image.dart';
import '../../design/tokens.dart';
import 'cover_opener.dart';
import 'detail_shape.dart';

/// The title's cover in front of the picture of the Detail top, whole and
/// smaller than its file, so it is sharp on every screen. The cover of the
/// card the page was opened from flies here. A click opens it full size.
/// Nothing for a cover that is a wide picture: that one is drawn behind.
class TitleCover extends ConsumerWidget {
  const TitleCover({
    super.key,
    required this.malId,
    required this.width,
    required this.maxHeight,
    this.entryId,
    this.gap = 0,
  });

  final int malId;
  final double width;
  final double maxHeight;

  /// The Library entry the page was opened from.
  final String? entryId;

  /// The space after it, gone when it is.
  final double gap;

  /// How wide it is on a page [width] wide. The names have the least room
  /// beside it on a phone's side.
  static double widthFor(double width, DetailShape shape) => switch (shape) {
    DetailShape.phone => min(Tokens.titleCoverPhoneWidth, width * _phoneShare),
    DetailShape.low => min(Tokens.titleCoverWidth, width * _lowShare),
    DetailShape.wide => min(Tokens.titleCoverWidth, width * _share),
  };
  static const _share = 0.18;
  static const _lowShare = 0.14;
  static const _phoneShare = 0.35;

  // MAL's usual cover, 425 by 600, until its own size is known
  static const _usualShape = 425 / 600;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = LitCover.watchBestLook(ref, malId);
    if (look != null && look.isWide) return const SizedBox.shrink();
    final shape = look?.shape ?? _usualShape;
    final drawn = min(width, maxHeight * shape);
    return Padding(
      padding: EdgeInsets.only(right: gap),
      child: CoverHero.landing(
        entryId: entryId,
        child: CoverOpener(
          malId: malId,
          ready: look != null,
          child: ClipRRect(
            borderRadius: Tokens.coverCorners,
            child: CoverImage(
              width: drawn,
              height: drawn / shape,
              file: look?.file,
            ),
          ),
        ),
      ),
    );
  }
}
