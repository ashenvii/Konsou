import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../components/app_button.dart';
import '../../components/close_on_escape.dart';
import '../../components/field_text.dart';
import '../../components/sunk_well.dart';
import '../../components/text_action.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/filter_presets.dart';

/// A preset's name being typed, as Save preset and Rename ask for it: the
/// field, Cancel and the [action]. Enter does the action, Escape cancels. In
/// a narrow place the keys go under the field.
class PresetNameEditor extends StatefulWidget {
  const PresetNameEditor({
    super.key,
    required this.initial,
    required this.action,
    required this.onDone,
    required this.onCancel,
  });

  final String initial;

  /// The key's label, "Save" or "Rename".
  final String action;

  /// The name as typed, trimmed; it may be empty.
  final ValueChanged<String> onDone;
  final VoidCallback onCancel;

  /// Narrower than this, the keys go under the field.
  static const _sideBySide = Tokens.findFieldWidth * 2;

  @override
  State<PresetNameEditor> createState() => _PresetNameEditorState();
}

class _PresetNameEditorState extends State<PresetNameEditor> {
  late final _controller = TextEditingController(text: widget.initial)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.initial.length,
    );
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_ring);
  }

  void _ring() => setState(() {});

  @override
  void dispose() {
    _focus.removeListener(_ring);
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _done() => widget.onDone(_controller.text.trim());

  @override
  Widget build(BuildContext context) {
    // as wide as Find beside its keys, the full width over them
    Widget field({double? width}) => SunkWell(
      width: width,
      height: Tokens.controlHeight - SunkWell.lip,
      focused: _focus.hasFocus,
      child: FieldText(
        controller: _controller,
        focusNode: _focus,
        placeholder: 'Preset name',
        style: AppText.label(Tokens.ink),
        autofocus: true,
        onSubmitted: (_) => _done(),
        inputFormatters: [LengthLimitingTextInputFormatter(presetNameMax)],
      ),
    );
    final keys = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextAction(label: 'Cancel', quiet: true, onPressed: widget.onCancel),
        const SizedBox(width: Tokens.space3),
        AppButton(
          label: widget.action,
          kind: ButtonKind.secondary,
          onPressed: _done,
        ),
      ],
    );
    return CloseOnEscape(
      onClose: widget.onCancel,
      child: LayoutBuilder(
        builder: (context, constraints) =>
            constraints.maxWidth < PresetNameEditor._sideBySide
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  field(),
                  const SizedBox(height: Tokens.space2),
                  Align(alignment: Alignment.centerRight, child: keys),
                ],
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  field(width: Tokens.findFieldWidth),
                  const SizedBox(width: Tokens.space3),
                  keys,
                ],
              ),
      ),
    );
  }
}
