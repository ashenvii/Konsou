import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'close_only_guard.dart';
import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../library/row_labels.dart';
import 'count_display.dart';
import 'measure_text.dart';
import 'pressable.dart';

/// The episode count you can type into (owner, 2026-12-05, Typing A). It is a
/// `CountDisplay`; tapping it turns the display itself into the field, the
/// number selected, with a garnet edge. Enter or a click away sets it, Escape
/// puts it back, and nothing typed leaves it as it was. Nothing marks it as
/// tappable at rest: a text cursor and a light edge show under the pointer.
class TypedCount extends StatefulWidget {
  const TypedCount({
    super.key,
    required this.count,
    required this.onSet,
    this.progress,
  });

  /// What the display reads; [CardCount.done] is the number typed over.
  final CardCount count;

  /// Called with the number typed.
  final ValueChanged<int> onSet;
  final double? progress;

  @override
  State<TypedCount> createState() => _TypedCountState();
}

class _TypedCountState extends State<TypedCount> {
  late final _controller = TextEditingController();
  late final _focus = FocusNode()..addListener(_focusChanged);
  var _editing = false;

  static const _hint = 'Type a number';

  // the digits a count can have: the total's, and at least two
  static const _minPlaces = 2;

  @override
  void dispose() {
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _begin() {
    final done = widget.count.done ?? '';
    _controller.value = TextEditingValue(
      text: done,
      selection: TextSelection(baseOffset: 0, extentOffset: done.length),
    );
    setState(() => _editing = true);
    _focus.requestFocus();
  }

  // a click away, or any other way focus leaves, sets what was typed
  void _focusChanged() {
    if (_editing && !_focus.hasFocus) _finish(save: true);
  }

  void _finish({required bool save}) {
    if (!_editing) return;
    final number = int.tryParse(_controller.text);
    setState(() => _editing = false);
    if (save && number != null && '$number' != widget.count.done) {
      widget.onSet(number);
    }
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      _finish(save: false);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      _finish(save: true);
      return KeyEventResult.handled;
    }
    final keys = HardwareKeyboard.instance;
    // while typing, a plain key is the field's alone: the screen's number and
    // letter keys must not also act on the title
    return keys.isControlPressed || keys.isAltPressed || keys.isMetaPressed
        ? KeyEventResult.ignored
        : KeyEventResult.skipRemainingHandlers;
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.count;
    if (!_editing) {
      // the display says its count; the hint says it takes a number
      return CloseOnlyGuard(
        child: Semantics(
          hint: _hint,
          child: Pressable(
            onPressed: _begin,
            cursor: SystemMouseCursors.text,
            builder: (context, state) => CountDisplay.of(
              count,
              progress: widget.progress,
              edge: state.hovered
                  ? Tokens.ink.withValues(alpha: Tokens.flatPressAlpha)
                  : null,
            ),
          ),
        ),
      );
    }
    final style = AppText.tally(Tokens.ink);
    final place = measureText(
      '0',
      style,
      textScaler: MediaQuery.textScalerOf(context),
    ).width;
    final places = count.total.length < _minPlaces
        ? _minPlaces
        : count.total.length;
    final field = SizedBox(
      width: place * places,
      child: Focus(
        onKeyEvent: _key,
        child: Semantics(
          label: _hint,
          child: EditableText(
            controller: _controller,
            focusNode: _focus,
            autofocus: true,
            style: style,
            cursorColor: Tokens.pop,
            backgroundCursorColor: Tokens.inkMuted,
            selectionColor: Tokens.popSelect,
            maxLines: 1,
            textAlign: TextAlign.end,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(places + 1),
            ],
            onSubmitted: (_) => _finish(save: true),
          ),
        ),
      ),
    );
    return CountDisplay.of(
      count,
      progress: widget.progress,
      doneField: field,
      edge: Tokens.pop.withValues(alpha: Tokens.fieldFocusAlpha),
    );
  }
}
