import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'field_box.dart';
import 'field_text.dart';
import 'touch_target.dart';

/// A box for free text, three lines tall at least, that grows as it is
/// typed in. What is typed stays in [controller] until its owner saves it.
class NotesField extends StatefulWidget {
  const NotesField({
    super.key,
    required this.controller,
    required this.hint,
    this._fill,
  });

  final TextEditingController controller;
  final String hint;

  /// See [FieldBox.fill].
  Color get fill => _fill ?? Tokens.fieldFill;
  final Color? _fill;

  @override
  State<NotesField> createState() => _NotesFieldState();
}

class _NotesFieldState extends State<NotesField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_focusChanged);
  }

  void _focusChanged() => setState(() {});

  @override
  void dispose() {
    _focus.removeListener(_focusChanged);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _focus.requestFocus,
      child: MouseRegion(
        cursor: SystemMouseCursors.text,
        child: FieldBox(
          minHeight: TouchTarget.keyHeight * 3,
          padding: const EdgeInsets.all(Tokens.space3),
          focused: _focus.hasFocus,
          fill: widget.fill,
          child: FieldText(
            controller: widget.controller,
            focusNode: _focus,
            hint: widget.hint,
            style: AppText.paragraph(Tokens.ink),
            multiline: true,
          ),
        ),
      ),
    );
  }
}
