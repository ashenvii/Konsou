import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'slider_track.dart';

/// A slider over a few stops, such as Display's Cards per row, drawn as a
/// [SliderTrack] filled up to its thumb. A tap or a drag lands on the
/// nearest stop; the arrow keys step.
class StepSlider extends StatefulWidget {
  const StepSlider({
    super.key,
    required this.label,
    required this.stops,
    required this.index,
    required this.onChanged,
  });

  /// What a screen reader calls it.
  final String label;

  /// Each stop as a screen reader says it.
  final List<String> stops;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  State<StepSlider> createState() => _StepSliderState();
}

class _StepSliderState extends State<StepSlider> {
  bool _focused = false;

  int get _last => widget.stops.length - 1;

  void _pick(int index) {
    final clamped = index.clamp(0, _last);
    if (clamped != widget.index) widget.onChanged(clamped);
  }

  void _pickAt(double dx, double width) =>
      _pick((SliderTrack.shareAt(dx, width) * _last).round());

  @override
  Widget build(BuildContext context) {
    final index = widget.index;
    return Semantics(
      slider: true,
      label: widget.label,
      value: widget.stops[index],
      increasedValue: index < _last ? widget.stops[index + 1] : null,
      decreasedValue: index > 0 ? widget.stops[index - 1] : null,
      onIncrease: index < _last ? () => _pick(index + 1) : null,
      onDecrease: index > 0 ? () => _pick(index - 1) : null,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (on) => setState(() => _focused = on),
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.arrowLeft): _StepIntent(-1),
          SingleActivator(LogicalKeyboardKey.arrowDown): _StepIntent(-1),
          SingleActivator(LogicalKeyboardKey.arrowRight): _StepIntent(1),
          SingleActivator(LogicalKeyboardKey.arrowUp): _StepIntent(1),
        },
        actions: {
          _StepIntent: CallbackAction<_StepIntent>(
            onInvoke: (intent) {
              _pick(widget.index + intent.by);
              return null;
            },
          ),
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final share = _last == 0 ? 0.0 : index / _last;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              // the slider's own increase and decrease stand for these
              excludeFromSemantics: true,
              onTapDown: (details) => _pickAt(details.localPosition.dx, width),
              onHorizontalDragUpdate: (details) =>
                  _pickAt(details.localPosition.dx, width),
              child: SliderTrack(
                thumbs: [share],
                fillFrom: 0,
                fillTo: share,
                focused: _focused,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StepIntent extends Intent {
  const _StepIntent(this.by);

  final int by;
}
