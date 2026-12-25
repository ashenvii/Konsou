import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'slider_track.dart';
import 'tap_room.dart';
import 'touch_target.dart';

/// A slider over a few stops, such as Display's Across, drawn as a
/// [SliderTrack] filled up to its thumb. A tap or a drag lands on the
/// nearest stop; the arrow keys step. With no [onChanged] it is off: grayed
/// out, and it takes no pointer, key or focus.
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
  final ValueChanged<int>? onChanged;

  @override
  State<StepSlider> createState() => _StepSliderState();
}

class _StepSliderState extends State<StepSlider> {
  bool _focused = false;
  bool _held = false;

  int get _last => widget.stops.length - 1;

  void _pick(int index) {
    final clamped = index.clamp(0, _last);
    if (clamped != widget.index) widget.onChanged?.call(clamped);
  }

  void _pickAt(double dx, double width) =>
      _pick((SliderTrack.shareAt(dx, width) * _last).round());

  @override
  Widget build(BuildContext context) {
    final index = widget.index;
    final on = widget.onChanged != null;
    return TapRoom(
      child: Semantics(
        slider: true,
        enabled: on,
        label: widget.label,
        value: widget.stops[index],
        increasedValue: on && index < _last ? widget.stops[index + 1] : null,
        decreasedValue: on && index > 0 ? widget.stops[index - 1] : null,
        onIncrease: on && index < _last ? () => _pick(index + 1) : null,
        onDecrease: on && index > 0 ? () => _pick(index - 1) : null,
        child: FocusableActionDetector(
          enabled: on,
          mouseCursor: on ? SystemMouseCursors.click : MouseCursor.defer,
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
                onHorizontalDragDown: on
                    ? (_) => setState(() => _held = true)
                    : null,
                onHorizontalDragEnd: (_) => setState(() => _held = false),
                onHorizontalDragCancel: () => setState(() => _held = false),
                // a finger resting on it may be about to scroll the panel
                onTapDown: on && !TouchTarget.active
                    ? (details) => _pickAt(details.localPosition.dx, width)
                    : null,
                onTapUp: on && TouchTarget.active
                    ? (details) => _pickAt(details.localPosition.dx, width)
                    : null,
                onHorizontalDragUpdate: on
                    ? (details) => _pickAt(details.localPosition.dx, width)
                    : null,
                child: SliderTrack(
                  thumbs: [share],
                  held: on && _held ? 0 : null,
                  focused: on && _focused,
                  off: !on,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _StepIntent extends Intent {
  const _StepIntent(this.by);

  final int by;
}
