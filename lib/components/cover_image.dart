import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'presence.dart';
import 'skeleton.dart';

/// How many device pixels tall to decode a cover drawn [drawn] tall. By height,
/// since MAL's pictures are wider than the box they fill, some far wider: by
/// width a wide still would be decoded low and blown up. It goes up in steps,
/// so a window being resized decodes a cover again only when it crosses one,
/// not on every pixel. A small cover has smaller steps: a picture over 1.39
/// times as tall as it is drawn shimmers.
int _decodeHeight(double drawn) {
  var step = 96;
  while (step > 1 && step > drawn * 0.39) {
    step ~/= 2;
  }
  return (drawn / step).ceil() * step;
}

/// A cover picture from a file, or a skeleton while it loads. Once a picture
/// is drawn it stays until the next one is ready: a new size or a new file
/// never blanks it, and only the first picture fades in. Give each title its
/// own key, so one title's picture is never kept for another.
class CoverImage extends StatefulWidget {
  const CoverImage({
    super.key,
    required this.width,
    this.height,
    this.file,
    this.loading = false,
  }) : whole = false;

  /// The picture uncropped in a box of [width] by [height], for looking at it
  /// full size. What it does not fill shows the page.
  const CoverImage.whole({
    super.key,
    required this.width,
    required double this.height,
    this.file,
    this.loading = false,
  }) : whole = true;

  final double width;

  /// A picture of another shape, such as a trailer's; a cover when null.
  final double? height;
  final File? file;
  final bool loading;
  final bool whole;

  static double heightFor(double width) => width * 3 / 2;

  /// Where a cover [width] wide lies in a [row] that centers it, [left] from
  /// the row's start.
  static Rect placeIn(Rect row, {required double left, required double width}) {
    final height = heightFor(width);
    final top = row.top + (row.height - height) / 2;
    return Rect.fromLTWH(row.left + left, top, width, height);
  }

  @override
  State<CoverImage> createState() => _CoverImageState();
}

class _CoverImageState extends State<CoverImage> {
  // a frame has been drawn, so the picture under it is kept through a change
  var _drawn = false;
  // the first frame was already in memory, so nothing fades in
  var _sync = false;
  File? _lastFile;

  @override
  Widget build(BuildContext context) {
    final width = widget.width;
    final height = widget.height ?? CoverImage.heightFor(width);
    // the file is looked up again at a new size: keep the one drawn meanwhile
    final file = widget.file ?? (widget.loading && _drawn ? _lastFile : null);
    final blankWidth = widget.whole
        ? math.min(width, height / CoverImage.heightFor(1))
        : width;
    final slab = widget.loading && !_drawn
        ? Skeleton(width: blankWidth, height: height, radius: 0)
        : ColoredBox(
            color: Tokens.keyCapSlab,
            child: SizedBox(width: blankWidth, height: height),
          );
    final blank = widget.whole ? Center(child: slab) : slab;
    if (file == null) {
      _drawn = false;
      return blank;
    }
    _lastFile = file;
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return SizedBox(
      width: width,
      height: height,
      child: Image.file(
        file,
        fit: widget.whole ? BoxFit.contain : BoxFit.cover,
        // decoded about the size it is drawn, not the file's size
        cacheHeight: _decodeHeight(height * ratio),
        gaplessPlayback: true,
        // the blank block while the first file is decoded; after that the
        // last picture stays under a new one until it is ready
        frameBuilder: (context, child, frame, sync) {
          if (frame == null && !_drawn) return blank;
          if (!_drawn) _sync = sync;
          _drawn = true;
          final picture = Presence(
            visible: true,
            startShown: _sync,
            openTime: Tokens.motionSlide,
            child: child,
          );
          return widget.whole
              ? picture
              : ColoredBox(color: Tokens.keyCapSlab, child: picture);
        },
        errorBuilder: (context, error, stack) => blank,
      ),
    );
  }
}
