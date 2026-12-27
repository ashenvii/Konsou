import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'field_text.dart';
import 'field_box.dart';
import 'measure_text.dart';
import 'touch_target.dart';

/// A small well for a number, such as a filter's From and To. Empty means no
/// number. While it is not being typed in, it follows [value] from outside,
/// as when a slider moves, and once left it shows [value] again, so a number
/// held to a reach reads as held. The up and down arrows step it.
class NumberField extends StatefulWidget {
  const NumberField({
    super.key,
    required this.value,
    required this.hint,
    required this.label,
    required this.onChanged,
    required this.onDone,
    required this.onStep,
    this.decimals = false,
  });

  final String value;
  final String hint;

  /// What a screen reader calls it.
  final String label;

  /// Called with each edit; empty text is null.
  final ValueChanged<num?> onChanged;

  /// Called as the field is left, with Enter, Escape or a click elsewhere,
  /// when what it says is not [value].
  final ValueChanged<num?> onDone;

  /// An arrow key: 1 up, -1 down.
  final ValueChanged<int> onStep;

  /// Takes a decimal point, as a MAL score does.
  final bool decimals;

  static TextStyle get _style => AppText.tally(Tokens.ink);

  /// How wide one that holds [longest] is, never under a small number's.
  static double widthFor(String longest, TextScaler textScaler) =>
      Tokens.space5 +
      max(
        measureText('0000', _style, textScaler: textScaler).width,
        measureText(longest, _style, textScaler: textScaler).width,
      ).ceilToDouble();

  @override
  State<NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<NumberField> {
  late final _controller = TextEditingController(text: widget.value);
  late final _focus = FocusNode()..addListener(_left);

  // a step changes the number while the field has the keyboard
  bool _stepped = false;

  void _left() {
    if (_focus.hasFocus || _controller.text == widget.value) return;
    widget.onDone(num.tryParse(_controller.text));
    _controller.text = widget.value;
  }

  void _step(int by) {
    _stepped = true;
    widget.onStep(by);
  }

  @override
  void didUpdateWidget(NumberField old) {
    super.didUpdateWidget(old);
    if ((_stepped || !_focus.hasFocus) && _controller.text != widget.value) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final field = FieldText(
      controller: _controller,
      focusNode: _focus,
      hint: widget.hint,
      style: NumberField._style,
      textAlign: TextAlign.center,
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          RegExp(widget.decimals ? r'[0-9.]' : r'[0-9]'),
        ),
      ],
      onTapOutside: (_) => _focus.unfocus(),
      onChanged: (text) {
        _stepped = false;
        widget.onChanged(num.tryParse(text));
      },
    );
    // the ring follows focus
    return ListenableBuilder(
      listenable: _focus,
      builder: (context, field) => FieldBox(
        // it stands on a panel, whose shade is a field's own
        fill: Tokens.ground,
        height: TouchTarget.keyHeight,
        focused: _focus.hasFocus,
        child: field!,
      ),
      child: Semantics(
        label: widget.label,
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.arrowUp): () => _step(1),
            const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
                _step(-1),
            const SingleActivator(LogicalKeyboardKey.escape): _focus.unfocus,
          },
          child: field,
        ),
      ),
    );
  }
}
