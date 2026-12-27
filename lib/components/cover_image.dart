import 'dart:io';

import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'presence.dart';
import 'skeleton.dart';

/// How many device pixels wide to decode a cover drawn [drawn] wide. It goes
/// up in steps, so a window being resized decodes a cover again only when it
/// crosses one, not on every pixel. A small cover has smaller steps: a picture
/// over 1.39 times as wide as it is drawn shimmers.
int _decodeWidth(double drawn) {
  var step = 64;
  // MAL's covers are a little wider than the box they fill, which cuts their
  // sides, so the whole picture is wider than it is drawn
  final whole = drawn * _coverOverhang;
  while (step > 1 && step > whole * 0.39) {
    step ~/= 2;
  }
  return (whole / step).ceil() * step;
}

// 225 by 318, MAL's widest, in a box of 2 by 3
const _coverOverhang = 1.07;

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
  });

  final double width;

  /// A picture of another shape, such as a trailer's; a cover when null.
  final double? height;
  final File? file;
  final bool loading;

  static double heightFor(double width) => width * 3 / 2;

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
    final blank = widget.loading && !_drawn
        ? Skeleton(width: width, height: height, radius: 0)
        : ColoredBox(
            color: Tokens.keyCapSlab,
            child: SizedBox(width: width, height: height),
          );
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
        fit: BoxFit.cover,
        // decoded about the size it is drawn, not the file's size
        cacheWidth: _decodeWidth(width * ratio),
        gaplessPlayback: true,
        // the blank block while the first file is decoded; after that the
        // last picture stays under a new one until it is ready
        frameBuilder: (context, child, frame, sync) {
          if (frame == null && !_drawn) return blank;
          if (!_drawn) _sync = sync;
          _drawn = true;
          return ColoredBox(
            color: Tokens.keyCapSlab,
            child: Presence(
              visible: true,
              startShown: _sync,
              openTime: Tokens.motionSlide,
              child: child,
            ),
          );
        },
        errorBuilder: (context, error, stack) => blank,
      ),
    );
  }
}
