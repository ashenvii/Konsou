import 'dart:math';

import 'package:flutter/rendering.dart';

import '../design/tokens.dart';

/// Puts a popover under its anchor, else above, else as low as fits.
Offset placePopover({
  required Rect anchor,
  required Size child,
  required Size area,
  double gap = 0,
}) {
  final fitsLeftAligned = anchor.left + child.width <= area.width;
  final x = max(
    0.0,
    min(
      fitsLeftAligned ? anchor.left : anchor.right - child.width,
      area.width - child.width,
    ),
  );
  final below = anchor.bottom + gap;
  final double y;
  if (below + child.height <= area.height) {
    y = below;
  } else if (anchor.top - gap - child.height >= 0) {
    y = anchor.top - gap - child.height;
  } else {
    y = max(0.0, area.height - child.height);
  }
  return Offset(x, y);
}

/// Over the middle of the anchor, else under it, kept inside the area: the row
/// of tools over the text held in a field.
Offset placeOverText({
  required Rect anchor,
  required Size child,
  required Size area,
  double gap = 0,
}) {
  final over = anchor.top - gap - child.height;
  final y = over >= 0 ? over : anchor.bottom + gap;
  return Offset(
    (anchor.center.dx - child.width / 2).clamp(
      0.0,
      max(0.0, area.width - child.width),
    ),
    min(y, max(0.0, area.height - child.height)),
  );
}

/// Along the foot of the area, its full width: a sheet up from the bottom
/// of a phone. The anchor is not used.
Offset placeAtFoot({
  required Rect anchor,
  required Size child,
  required Size area,
  double gap = 0,
}) => Offset(0, max(0.0, area.height - child.height));

/// [place] kept clear of the system [bars] at the area's edges.
Placer placeWithin(EdgeInsets bars, Placer place) =>
    ({
      required Rect anchor,
      required Size child,
      required Size area,
      double gap = 0,
    }) =>
        bars.topLeft +
        place(
          anchor: anchor.shift(-bars.topLeft),
          child: child,
          area: bars.deflateSize(area),
          gap: gap,
        );

/// Under the anchor with the right edges lined up, else above it, else as low
/// as fits; kept inside the area from side to side. A panel that opens from
/// a control at a row's end, such as its status well.
Offset placeUnderEnd({
  required Rect anchor,
  required Size child,
  required Size area,
  double gap = 0,
}) => placePopover(
  // an anchor as wide as the child, ending where the anchor ends
  anchor: Rect.fromLTRB(
    anchor.right - child.width,
    anchor.top,
    anchor.right,
    anchor.bottom,
  ),
  child: child,
  area: area,
  gap: gap,
);

/// A placer that puts the child right of the anchor, or left of it when there
/// is no room on the right, at the height [top] gives, kept inside the area
/// up and down.
Placer _beside(double Function(Rect anchor, Size child, Size area) top) =>
    ({
      required Rect anchor,
      required Size child,
      required Size area,
      double gap = 0,
    }) {
      final x = anchor.right + gap + child.width <= area.width
          ? anchor.right + gap
          : max(0.0, anchor.left - gap - child.width);
      final y = top(anchor, child, area);
      return Offset(x, y.clamp(0.0, max(0.0, area.height - child.height)));
    };

/// Beside the anchor, on its right, centred on it; on its left when there is
/// no room on the right. Kept inside the area up and down.
final Placer placeBeside = _beside(
  (anchor, child, area) => anchor.center.dy - child.height / 2,
);

/// A submenu beside the row that opens it: on its right, its first row level
/// with that row, on its left when there is no room on the right. Kept
/// inside the area up and down.
final Placer placeSubmenu = _beside(
  (anchor, child, area) => anchor.top - Tokens.space1,
);

/// How far down a cover the quick panel starts, and how far up from its foot
/// it ends at the second spot.
const coverDrop = 0.2;

/// Beside a card's cover: on its right, on its left when there is no room on
/// the right, the top [coverDrop] of the way down the cover and never where
/// the pointer was. When that runs past the bottom, the second spot: the
/// bottom [coverDrop] of the way up from the cover's foot. Held inside the
/// area if it still does not fit.
final Placer placeBesideCover = _beside((anchor, child, area) {
  final drop = anchor.height * coverDrop;
  final first = anchor.top + drop;
  return first + child.height > area.height
      ? anchor.bottom - drop - child.height
      : first;
});

/// Places a popover; [placePopover] is the default.
typedef Placer = Offset Function({
  required Rect anchor,
  required Size child,
  required Size area,
  double gap,
});

/// Lays a floating child out next to an anchor, by one of the placers above.
/// A popover that grows out of its anchor uses `AnchoredGrow` instead.
class AnchoredLayout extends SingleChildLayoutDelegate {
  AnchoredLayout(this.anchor, this.gap, this.place);

  final Rect anchor;
  final double gap;
  final Placer place;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) =>
      place(anchor: anchor, child: childSize, area: size, gap: gap);

  @override
  bool shouldRelayout(AnchoredLayout oldDelegate) =>
      oldDelegate.anchor != anchor ||
      oldDelegate.gap != gap ||
      oldDelegate.place != place;
}
