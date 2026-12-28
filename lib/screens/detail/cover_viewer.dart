import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/lit_cover.dart';
import '../../components/cover_image.dart';
import '../../components/picture_overlay.dart';

/// A cover whole over the dimmed page, as large as the page allows. A click
/// anywhere or Escape closes it.
class CoverViewer extends ConsumerWidget {
  const CoverViewer({super.key, required this.malId, required this.onClose});

  final int malId;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final file = LitCover.watchLook(ref, malId)?.file;
    return PictureOverlay(
      onClose: onClose,
      builder: (context, room) => Center(
        // no wider than tall, so a wide still is not blown up past a cover
        child: CoverImage.whole(
          width: math.min(room.maxWidth, room.maxHeight),
          height: room.maxHeight,
          file: file,
        ),
      ),
    );
  }
}
