import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'close_only_guard.dart';
import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../library/row_labels.dart';
import 'flap.dart';
import 'flat_key.dart';
import 'measure_text.dart';
import 'pressable.dart';
import 'touch_target.dart';

/// The number of an `EpisodeControl`, "9 / 28", with a garnet line under it for
/// how much is watched. A press turns it into a field with the number
/// selected. Enter or a click away sets it, Escape puts it back, and nothing
/// typed leaves it as it was. It is as wide for 1 as for the last episode, so
/// the keys beside it never move.
class TypedCount extends StatefulWidget {
  const TypedCount({
    super.key,
    required this.count,
    required this.onSet,
    this.progress,
    this.wide = false,
    this.turns = 0,
  });

  /// What it reads; [CardCount.done] is the number typed over.
  final CardCount count;

  /// Called with the number typed; null for a number that only shows.
  final ValueChanged<int>? onSet;

  final double? progress;

  /// As wide as its room, with the number in the middle.
  final bool wide;

  /// The number turns over when this goes up with it: something else than a
  /// press changed it.
  final int turns;

  /// How wide it is for [count] when it is not [wide].
  static double widthFor(CardCount count, TextScaler textScaler) =>
      2 * Tokens.space3 +
      measureText(
        '${'0' * _countPlaces(count)} / ${count.total}',
        AppText.tally(Tokens.ink),
        textScaler: textScaler,
      ).width.ceilToDouble();

  // the digits a count can have: the total's, and at least two
  static int _countPlaces(CardCount count) =>
      [2, count.total.length, count.done?.length ?? 0].reduce(max);

  @override
  State<TypedCount> createState() => _TypedCountState();
}

class _TypedCountState extends State<TypedCount> {
  late final _controller = TextEditingController();
  late final _focus = FocusNode()..addListener(_focusChanged);
  var _editing = false;

  static const _hint = 'Type a number';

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
      widget.onSet?.call(number);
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

  // the number in the room the longest one takes, then the total
  Widget _cell({required Widget done, required Color? fill}) {
    final progress = widget.progress;
    return Container(
      width: widget.wide ? double.infinity : null,
      height: TouchTarget.keyHeight,
      color: fill,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Tokens.space3),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(width: _place(context) * _places, child: done),
                Text(' / ', style: AppText.tally(Tokens.inkMuted)),
                Text(widget.count.total, style: _style),
              ],
            ),
          ),
          if (progress != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: Tokens.hoverEdge,
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: progress.clamp(0.0, 1.0),
                child: ColoredBox(color: Tokens.pop),
              ),
            ),
        ],
      ),
    );
  }

  static TextStyle get _style => AppText.tally(Tokens.ink);

  int get _places => TypedCount._countPlaces(widget.count);

  static double _place(BuildContext context) => measureText(
    '0',
    _style,
    textScaler: MediaQuery.textScalerOf(context),
  ).width;

  @override
  Widget build(BuildContext context) {
    final count = widget.count;
    if (!_editing) {
      final done = count.done ?? '0';
      final set = widget.onSet;
      // the number says its count; the hint says it takes a new one
      return CloseOnlyGuard(
        child: Semantics(
          hint: set == null ? null : _hint,
          child: Pressable(
            onPressed: set == null ? null : _begin,
            cursor: SystemMouseCursors.text,
            builder: (context, state) => FlatKey(
              lit: state.hovered || state.focused,
              sunk: state.pressed,
              shrink: false,
              corners: BorderRadius.zero,
              child: Semantics(
                label: '$done of ${count.total} episodes',
                excludeSemantics: true,
                child: _cell(
                  done: Flap(
                    face: widget.turns,
                    plate: Color.alphaBlend(
                      Tokens.ink.withValues(alpha: Tokens.faceAlpha),
                      Tokens.ground,
                    ),
                    child: SizedBox(
                      width: _place(context) * _places,
                      child: Text(
                        done,
                        maxLines: 1,
                        softWrap: false,
                        textAlign: TextAlign.end,
                        style: _style,
                      ),
                    ),
                  ),
                  fill: null,
                ),
              ),
            ),
          ),
        ),
      );
    }
    return _cell(
      fill: Tokens.wellFill,
      done: Focus(
        onKeyEvent: _key,
        child: Semantics(
          label: _hint,
          child: EditableText(
            controller: _controller,
            focusNode: _focus,
            autofocus: true,
            style: _style,
            cursorColor: Tokens.pop,
            backgroundCursorColor: Tokens.inkMuted,
            selectionColor: Tokens.popSelect,
            maxLines: 1,
            textAlign: TextAlign.end,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(_places + 1),
            ],
            onSubmitted: (_) => _finish(save: true),
            // a finger's tap elsewhere leaves the focus where it is by itself
            onTapOutside: (_) => _focus.unfocus(),
          ),
        ),
      ),
    );
  }
}
