import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'text_tools.dart';
import 'touch_target.dart';

/// The typing part of a field: the text, with the hint under it until
/// something is typed. The box around it belongs to the field. A mouse drags
/// over it or double-clicks a word to select; on a touch screen a finger holds
/// a word, and [TextTools] stand over it.
class FieldText extends StatefulWidget {
  const FieldText({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hint,
    this.label,
    required this.style,
    this.autofocus = false,
    this.multiline = false,
    this.action,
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

  /// What the key at the end of a phone's keyboard is for.
  final TextInputAction? action;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TapRegionCallback? onTapOutside;
  final List<TextInputFormatter>? inputFormatters;
  final TextAlign textAlign;

  @override
  State<FieldText> createState() => _FieldTextState();
}

class _FieldTextState extends State<FieldText>
    implements TextSelectionGestureDetectorBuilderDelegate {
  @override
  final editableTextKey = GlobalKey<EditableTextState>();

  @override
  bool get forcePressEnabled => false;

  @override
  bool get selectionEnabled => true;

  late final _gestures = TextSelectionGestureDetectorBuilder(delegate: this);
  static final _handles = TextHandles();

  // only for a finger, never while keys are typed
  var _showHandles = false;

  void _selectionChanged(TextSelection _, SelectionChangedCause? cause) {
    final show =
        TouchTarget.active &&
        _gestures.shouldShowSelectionHandles &&
        cause != SelectionChangedCause.keyboard &&
        (cause == SelectionChangedCause.longPress ||
            widget.controller.text.isNotEmpty);
    if (show != _showHandles) setState(() => _showHandles = show);
  }

  // a tap on the one under the caret brings the tools, to paste there
  void _handleTapped() {
    if (widget.controller.selection.isCollapsed) {
      editableTextKey.currentState?.toggleToolbar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final FieldText(
      :controller,
      :style,
      :multiline,
      :textAlign,
      :hint,
      :label,
    ) = widget;
    final touch = TouchTarget.active;
    // a single line is moved down so its capitals centre in the box, and the
    // caret, which spans the line, is moved back up onto them
    final drop = multiline
        ? 0.0
        : AppText.capDrop(style, textScaler: MediaQuery.textScalerOf(context));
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
        _gestures.buildGestureDetector(
          behavior: HitTestBehavior.translucent,
          child: EditableText(
            key: editableTextKey,
            rendererIgnoresPointer: true,
            selectionControls: touch ? _handles : null,
            contextMenuBuilder: touch
                ? (context, field) => TextTools(field: field)
                : null,
            showSelectionHandles: _showHandles,
            onSelectionChanged: _selectionChanged,
            onSelectionHandleTapped: _handleTapped,
            controller: controller,
            focusNode: widget.focusNode,
            autofocus: widget.autofocus,
            style: style,
            cursorColor: Tokens.pop,
            backgroundCursorColor: Tokens.inkMuted,
            // the garnet slab: ink reads on it at 7.9:1, where the old light
            // grey left ink at 2.6:1 and pop digits near invisible
            selectionColor: Tokens.popSelect,
            maxLines: multiline ? null : 1,
            keyboardType: multiline ? TextInputType.multiline : null,
            textInputAction: widget.action,
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
            onTapOutside: widget.onTapOutside,
            inputFormatters: widget.inputFormatters,
            textAlign: textAlign,
            cursorOffset: Offset(0, -drop),
          ),
        ),
      ],
    );
    final field = drop == 0
        ? stack
        : Transform.translate(offset: Offset(0, drop), child: stack);
    return label == null ? field : Semantics(label: label, child: field);
  }
}
