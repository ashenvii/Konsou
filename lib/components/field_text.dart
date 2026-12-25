import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';

/// The typing part of a field: the text, with the hint under it until
/// something is typed. The box around it belongs to the field.
class FieldText extends StatelessWidget {
  const FieldText({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hint,
    this.label,
    required this.style,
    this.autofocus = false,
    this.multiline = false,
    this.onChanged,
    this.onSubmitted,
    this.onTapOutside,
    this.inputFormatters,
    this.textAlign = TextAlign.start,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;

  /// What a screen reader calls it instead of the hint, which is gone once
  /// there is text. Null where what is around it says so.
  final String? label;
  final TextStyle style;
  final bool autofocus;
  final bool multiline;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TapRegionCallback? onTapOutside;
  final List<TextInputFormatter>? inputFormatters;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    // a single line is moved down so its capitals centre in the box, and the
    // caret, which spans the line, is moved back up onto them
    final drop = multiline ? 0.0 : AppText.capDrop(style);
    final stack = Stack(
      alignment: multiline
          ? AlignmentDirectional.topStart
          : textAlign == TextAlign.center
          ? Alignment.center
          : Alignment.centerLeft,
      children: [
        ListenableBuilder(
          listenable: controller,
          builder: (context, _) => controller.text.isEmpty
              ? ExcludeSemantics(
                  excluding: label != null,
                  child: Text(
                    hint,
                    maxLines: multiline ? null : 1,
                    softWrap: multiline,
                    // soft ink: muted ink on the surface fill is under 4.5:1
                    style: style.copyWith(color: Tokens.inkSoft),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        EditableText(
          controller: controller,
          focusNode: focusNode,
          autofocus: autofocus,
          style: style,
          cursorColor: Tokens.pop,
          backgroundCursorColor: Tokens.inkMuted,
          // the garnet slab: ink reads on it at 7.9:1, where the old light
          // grey left ink at 2.6:1 and pop digits near invisible
          selectionColor: Tokens.popSelect,
          maxLines: multiline ? null : 1,
          keyboardType: multiline ? TextInputType.multiline : null,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          onTapOutside: onTapOutside,
          inputFormatters: inputFormatters,
          textAlign: textAlign,
          cursorOffset: Offset(0, -drop),
        ),
      ],
    );
    final field = drop == 0
        ? stack
        : Transform.translate(offset: Offset(0, drop), child: stack);
    return label == null ? field : Semantics(label: label, child: field);
  }
}
