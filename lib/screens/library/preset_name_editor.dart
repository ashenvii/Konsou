import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../components/app_button.dart';
import '../../components/close_on_escape.dart';
import '../../components/field_text.dart';
import '../../components/field_box.dart';
import '../../components/text_action.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/filter_presets.dart';
import '../../components/touch_target.dart';

/// A preset's name being typed, as Save preset and Rename ask for it: the
/// field with how many characters are left under it, Cancel and the
/// [action]. Enter does the action, Escape cancels. A name another preset
/// has is refused with a line saying so. In a narrow place the keys go under
/// the field.
class PresetNameEditor extends StatefulWidget {
  const PresetNameEditor({
    super.key,
    required this.initial,
    required this.action,
    required this.onDone,
    required this.onCancel,
    this.fallback,
    this.taken = const {},
  });

  final String initial;

  /// The name used when the field is left empty, or null to pass it on empty.
  final String? fallback;

  /// The names other presets have, any case; one of these is refused.
  final Set<String> taken;

  /// The key's label, "Save" or "Rename".
  final String action;

  /// The name as typed, trimmed, or [fallback] when empty; it may be empty.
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
  bool _taken = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_redraw);
    _controller.addListener(_typed);
    // the field takes the focus even from a key that had it, as the pencil
    // that opened it, which autofocus alone leaves where it is
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  void _redraw() => setState(() {});

  // a new letter takes the refusal away
  void _typed() => setState(() => _taken = false);

  @override
  void dispose() {
    _focus.removeListener(_redraw);
    _controller.removeListener(_typed);
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _done() {
    final typed = _controller.text.trim();
    final name = typed.isEmpty ? (widget.fallback ?? '') : typed;
    final lower = {for (final taken in widget.taken) taken.toLowerCase()};
    if (name.isNotEmpty && lower.contains(name.toLowerCase())) {
      setState(() => _taken = true);
      return;
    }
    widget.onDone(name);
  }

  @override
  Widget build(BuildContext context) {
    // as wide as Find beside its keys, the full width over them
    Widget field({double? width}) => FieldBox(
      fill: Tokens.ground,
      width: width,
      height: TouchTarget.keyHeight,
      focused: _focus.hasFocus,
      child: FieldText(
        controller: _controller,
        focusNode: _focus,
        hint: 'Preset name',
        label: 'Preset name',
        style: AppText.label(Tokens.ink),
        autofocus: true,
        onSubmitted: (_) => _done(),
        inputFormatters: [LengthLimitingTextInputFormatter(presetNameMax)],
      ),
    );
    // under the field: what is left of the name, or why it was refused
    final left = presetNameMax - _controller.text.characters.length;
    Widget withNote(Widget field) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        field,
        const SizedBox(height: Tokens.space1),
        Text(
          _taken
              ? 'Another preset has this name.'
              : '$left ${left == 1 ? 'character' : 'characters'} left',
          style: AppText.caption(_taken ? Tokens.red : Tokens.inkMuted),
          textAlign: _taken ? TextAlign.start : TextAlign.end,
        ),
      ],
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
                  withNote(field()),
                  const SizedBox(height: Tokens.space2),
                  Align(alignment: Alignment.centerRight, child: keys),
                ],
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: Tokens.findFieldWidth,
                    child: withNote(field(width: Tokens.findFieldWidth)),
                  ),
                  const SizedBox(width: Tokens.space3),
                  keys,
                ],
              ),
      ),
    );
  }
}
