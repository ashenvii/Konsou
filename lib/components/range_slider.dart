import 'package:flutter/widgets.dart';

import 'slider_track.dart';
import 'tap_room.dart';
import 'touch_target.dart';

/// A slider with two thumbs over [stops] steps, for a From and To: a tap or
/// a drag moves the nearer thumb, and the two never cross. It is the
/// pointer's way in; the From and To fields beside it are the keyboard's and
/// a screen reader's, so it is left out of both.
class RangeStepSlider extends StatefulWidget {
  const RangeStepSlider({
    super.key,
    required this.stops,
    required this.from,
    required this.to,
    required this.onChanged,
  });

  /// How many stops, the ends included.
  final int stops;
  final int from;
  final int to;
  final void Function(int from, int to) onChanged;

  @override
  State<RangeStepSlider> createState() => _RangeStepSliderState();
}

class _RangeStepSliderState extends State<RangeStepSlider> {
  // the handle held, 0 for From and 1 for To. With both on one stop it is To
  // until the drag goes the other way
  int? _held;

  int get _last => widget.stops - 1;
  int get from => widget.from;
  int get to => widget.to;

  int _stopAt(double dx, double width) =>
      (SliderTrack.shareAt(dx, width) * _last).round();

  int _nearest(int stop) =>
      stop < from || (stop - from).abs() < (stop - to).abs() ? 0 : 1;

  void _drag(int stop) {
    if (from == to && stop != from) {
      final side = _nearest(stop);
      if (side != _held) setState(() => _held = side);
    }
    _move(_held ?? _nearest(stop), stop);
  }

  void _move(int side, int stop) {
    if (_last <= 0) return;
    if (side == 0) {
      final next = stop > to ? to : stop;
      if (next != from) widget.onChanged(next, to);
    } else {
      final next = stop < from ? from : stop;
      if (next != to) widget.onChanged(from, next);
    }
  }

  void _letGo() => setState(() => _held = null);

  @override
  Widget build(BuildContext context) {
    final low = _last <= 0 ? 0.0 : from / _last;
    final high = _last <= 0 ? 1.0 : to / _last;
    return TapRoom(
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            void pickAt(Offset at) {
              final stop = _stopAt(at.dx, width);
              _move(_nearest(stop), stop);
            }

            return MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragDown: (details) => setState(
                  () => _held = _nearest(
                    _stopAt(details.localPosition.dx, width),
                  ),
                ),
                // a finger resting on it may be about to scroll the panel
                onTapDown: TouchTarget.active
                    ? null
                    : (details) => pickAt(details.localPosition),
                onTapUp: TouchTarget.active
                    ? (details) => pickAt(details.localPosition)
                    : null,
                onHorizontalDragUpdate: (details) =>
                    _drag(_stopAt(details.localPosition.dx, width)),
                onHorizontalDragEnd: (_) => _letGo(),
                onHorizontalDragCancel: _letGo,
                child: SliderTrack(
                  thumbs: [low, high],
                  held: _held,
                  unset: low == 0 && high == 1,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
