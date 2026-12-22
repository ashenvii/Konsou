import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'field_text.dart';
import 'field_box.dart';
import 'measure_text.dart';

/// A small well for a number, such as a filter's From and To. Empty means no
/// number. While it is not being typed in, it follows [value] from outside,
/// as when a slider moves, and once left it shows [value] again, so a number
/// held to a reach reads as held.
class NumberField extends StatefulWidget {
  const NumberField({
    super.key,
    required this.value,
    required this.hint,
    required this.label,
    required this.onChanged,
    this.decimals = false,
  });

  final String value;
  final String hint;

  /// What a screen reader calls it.
  final String label;

  /// Called with each edit; empty text is null.
  final ValueChanged<num?> onChanged;

  /// Takes a decimal point, as a MAL score does.
  final bool decimals;

  static final _style = AppText.tally(Tokens.ink);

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

  void _left() {
    if (!_focus.hasFocus && _controller.text != widget.value) {
      _controller.text = widget.value;
    }
  }

  @override
  void didUpdateWidget(NumberField old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus && _controller.text != widget.value) {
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
      onChanged: (text) => widget.onChanged(num.tryParse(text)),
    );
    // the ring follows focus
    return ListenableBuilder(
      listenable: _focus,
      builder: (context, field) => FieldBox(
        // it stands on a panel, whose shade is a field's own
        fill: Tokens.ground,
        height: Tokens.controlHeight,
        focused: _focus.hasFocus,
        child: field!,
      ),
      child: Semantics(label: widget.label, child: field),
    );
  }
}
