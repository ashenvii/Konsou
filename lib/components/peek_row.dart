import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import '../icons/app_icons.dart';
import 'app_scroll_behavior.dart';
import 'motion.dart';
import 'solid_icon_button.dart';
import 'spring_to.dart';
import 'touch_target.dart';

/// How a peeking row fills its width: [whole] items of [itemWidth], then a
/// sliver of the next, [Tokens.peekShare] of an item wide. When every item
/// fits there is nothing to peek at.
class PeekLayout {
  const PeekLayout({
    required this.whole,
    required this.itemWidth,
    required this.gap,
    required this.count,
  });

  /// Items as wide as possible while [whole] of them and the sliver fill
  /// [width], and none narrower than [minItem]. The sliver keeps its
  /// share at every width, so it never shrinks to a hairline or grows into a
  /// whole item.
  factory PeekLayout.fit({
    required double width,
    required double minItem,
    required double gap,
    required int count,
  }) {
    final whole = math.max(
      1,
      ((width - Tokens.peekShare * minItem) / (minItem + gap)).floor(),
    );
    // an even width, so a cover two by three ends on a whole pixel; the sliver
    // takes what is over
    final itemWidth =
        ((width - whole * gap) / (whole + Tokens.peekShare) / 2).floor() * 2.0;
    return PeekLayout(
      whole: whole,
      // too narrow even for one item and its sliver: the item keeps its least
      itemWidth: itemWidth < minItem ? math.min(minItem, width) : itemWidth,
      gap: gap,
      count: count,
    );
  }

  final int whole;
  final double itemWidth;
  final double gap;
  final int count;

  double get step => itemWidth + gap;

  bool get fitsAll => count <= whole;

  /// The first item can be no later than this, so the last page ends on a
  /// whole item and no sliver shows on the left.
  int get lastFirst => math.max(0, count - whole);

  int clampFirst(int first) => first.clamp(0, lastFirst);

  /// The first item that puts [index] whole on screen, moving as little as
  /// possible from [first].
  int firstShowing(int index, int first) {
    if (index < first) return clampFirst(index);
    if (index >= first + whole) return clampFirst(index - whole + 1);
    return first;
  }
}

/// A row of items that runs sideways. As many whole items as fit, then a
/// sliver of the next on the right only. Arrows show only on a side with
/// more: the right one moves the peeking item to first place, the left one
/// pages back. The wheel and a dragging mouse never move it; on a touch screen
/// it is swiped, and comes to rest with a whole item first. Tabbing onto an
/// item off screen brings it into view.
class PeekRow extends StatefulWidget {
  const PeekRow({
    super.key,
    required this.count,
    required this.minItemWidth,
    required this.itemBuilder,
    required this.items,
    required this.arrowTop,
    this.gap = Tokens.space3,
    this.startAt = 0,
  });

  final int count;

  /// The narrowest an item may be, measured by the caller from its content.
  final double minItemWidth;
  final Widget Function(BuildContext context, int index, double width)
  itemBuilder;

  /// What the items are, for a screen reader: "Later pictures".
  final String items;

  /// Where the arrows sit, from the item width, so they centre on the
  /// pictures rather than on the whole item.
  final double Function(double itemWidth) arrowTop;
  final double gap;

  /// The item to have on screen when the row first shows.
  final int startAt;

  @override
  State<PeekRow> createState() => _PeekRowState();
}

class _PeekRowState extends State<PeekRow> {
  final _controller = ScrollController();

  // the row remembers its first item, not a pixel offset, so a resize keeps
  // the same item first
  var _first = 0;
  PeekLayout? _layout;

  late final _swiped = _WholeItemPhysics(
    () => _layout!.step,
    parent: AppScrollBehavior.bounce,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _go(int first) {
    final layout = _layout;
    if (layout == null) return;
    final to = layout.clampFirst(first);
    if (to == _first) return;
    setState(() => _first = to);
    final duration = chooseMotionDuration(context, Tokens.motionSlide);
    final offset = to * layout.step;
    if (duration == Duration.zero) {
      _controller.jumpTo(offset);
    } else {
      _controller.animateTo(offset, duration: duration, curve: Curves.easeOut);
    }
  }

  // a swipe came to rest: what it left first is where the arrows go on from.
  // Read after the frame, as a row can come to rest while it is laid out
  bool _rested(ScrollEndNotification _) {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        final layout = _layout;
        if (!mounted || layout == null || !_controller.hasClients) return;
        final first = layout.clampFirst(
          (_controller.offset / layout.step).round(),
        );
        if (first != _first) setState(() => _first = first);
      })
      ..ensureVisualUpdate();
    return false;
  }

  // after a resize the same item stays first, with no slide
  void _settle(PeekLayout layout) {
    final first = layout.clampFirst(_first);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      if (first != _first) setState(() => _first = first);
      final offset = first * layout.step;
      if (_controller.offset != offset) _controller.jumpTo(offset);
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = PeekLayout.fit(
          width: constraints.maxWidth,
          minItem: widget.minItemWidth,
          gap: widget.gap,
          count: widget.count,
        );
        final before = _layout;
        _layout = layout;
        if (before == null) _first = layout.firstShowing(widget.startAt, 0);
        if (before == null ||
            before.itemWidth != layout.itemWidth ||
            before.count != layout.count) {
          _settle(layout);
        }
        final first = layout.clampFirst(_first);
        final row = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < widget.count; i++) ...[
              if (i > 0) SizedBox(width: widget.gap),
              Focus(
                canRequestFocus: false,
                skipTraversal: true,
                onFocusChange: (focused) {
                  if (focused) _go(layout.firstShowing(i, _first));
                },
                child: SizedBox(
                  width: layout.itemWidth,
                  child: widget.itemBuilder(context, i, layout.itemWidth),
                ),
              ),
            ],
            // room after the last item, so the last page starts on a whole one
            if (!layout.fitsAll)
              SizedBox(
                width:
                    widget.gap +
                    constraints.maxWidth -
                    layout.whole * layout.step,
              ),
          ],
        );
        final touch = TouchTarget.active;
        // on touch a key is hit over more than it shows, on all sides
        final arrowTop =
            widget.arrowTop(layout.itemWidth) -
            (touch ? (Tokens.touchTarget - Tokens.controlHeight) / 2 : 0);
        return Stack(
          children: [
            NotificationListener<ScrollEndNotification>(
              onNotification: _rested,
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(
                  scrollbars: false,
                  // with a mouse only the arrows move it
                  physics: touch
                      ? _swiped
                      : const NeverScrollableScrollPhysics(),
                ),
                child: SingleChildScrollView(
                  controller: _controller,
                  scrollDirection: Axis.horizontal,
                  child: row,
                ),
              ),
            ),
            if (first > 0)
              Positioned(
                left: 0,
                top: arrowTop,
                child: SolidIconButton(
                  icon: AppIcons.chevronLeft,
                  label: 'Earlier ${widget.items}',
                  onPressed: () => _go(_first - layout.whole),
                ),
              ),
            if (first + layout.whole < widget.count)
              Positioned(
                right: 0,
                top: arrowTop,
                child: SolidIconButton(
                  icon: AppIcons.chevronRight,
                  label: 'Later ${widget.items}',
                  onPressed: () => _go(_first + layout.whole),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Lets a swipe run on, then further or back to the nearest whole item, [step]
/// apart, so the sliver at the right is always the same.
class _WholeItemPhysics extends ScrollPhysics {
  const _WholeItemPhysics(this.step, {super.parent});

  final double Function() step;

  @override
  _WholeItemPhysics applyTo(ScrollPhysics? ancestor) =>
      _WholeItemPhysics(step, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    // it only picks the item: an iPhone's fling goes far enough on a small
    // flick to turn to the next one, where a list's would fall back
    final free = const BouncingScrollPhysics().createBallisticSimulation(
      position,
      velocity,
    );
    if (position.outOfRange) return free;
    final from = position.pixels;
    // where it has long stopped; asked for infinity it gives no number
    final lands = free?.x(60) ?? from;
    final to = ((lands / step()).round() * step())
        .clamp(position.minScrollExtent, position.maxScrollExtent)
        .toDouble();
    final tolerance = toleranceFor(position);
    if (free == null && (to - from).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(
      buildSpring(response: Tokens.touchSnapResponse),
      from,
      to,
      velocity,
      tolerance: tolerance,
    );
  }
}
