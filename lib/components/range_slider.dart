import 'package:flutter/widgets.dart';

import 'slider_track.dart';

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
  // the thumb a drag starts nearest keeps the drag, even past the other
  bool? _dragging;

  int get _last => widget.stops - 1;
  int get from => widget.from;
  int get to => widget.to;

  void _move(double dx, double width, {required bool? fromThumb}) {
    if (_last <= 0) return;
    final stop = (SliderTrack.shareAt(dx, width) * _last).round();
    final moveFrom =
        fromThumb ?? (stop - from).abs() <= (stop - to).abs() && stop <= to;
    if (moveFrom) {
      if (stop != from) widget.onChanged(stop > to ? to : stop, to);
    } else if (stop != to) {
      widget.onChanged(from, stop < from ? from : stop);
    }
  }

  @override
  Widget build(BuildContext context) {
    final low = _last <= 0 ? 0.0 : from / _last;
    final high = _last <= 0 ? 1.0 : to / _last;
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (details) =>
                  _move(details.localPosition.dx, width, fromThumb: null),
              onHorizontalDragStart: (details) {
                final share = SliderTrack.shareAt(
                  details.localPosition.dx,
                  width,
                );
                _dragging = (share - low).abs() <= (share - high).abs();
              },
              onHorizontalDragUpdate: (details) =>
                  _move(details.localPosition.dx, width, fromThumb: _dragging),
              onHorizontalDragEnd: (_) => _dragging = null,
              child: SliderTrack(
                thumbs: [low, high],
                fillFrom: low,
                fillTo: high,
              ),
            ),
          );
        },
      ),
    );
  }
}
