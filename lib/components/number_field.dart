import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'field_text.dart';
import 'sunk_well.dart';

/// A small well for a number, such as a filter's From and To. Empty means no
/// number. While it is not being typed in, it follows [value] from outside,
/// as when a slider moves, and once left it shows [value] again, so a number
/// held to a reach reads as held.
class NumberField extends StatefulWidget {
  const NumberField({
    super.key,
    required this.value,
    required this.placeholder,
    required this.onChanged,
    this.decimals = false,
  });

  final String value;
  final String placeholder;

  /// Called with each edit; empty text is null.
  final ValueChanged<num?> onChanged;

  /// Takes a decimal point, as a MAL score does.
  final bool decimals;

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
      placeholder: widget.placeholder,
      style: AppText.tally(Tokens.ink),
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
      builder: (context, field) => SunkWell(
        height: Tokens.controlHeight - SunkWell.lip,
        focused: _focus.hasFocus,
        child: field!,
      ),
      child: field,
    );
  }
}
