import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import 'close_on_escape.dart';
import 'field_box.dart';
import 'field_text.dart';
import 'flat_key.dart';
import 'pressable.dart';
import 'tap_room.dart';
import 'touch_target.dart';

/// The small Find text field with its close key.
class FindField extends StatefulWidget {
  const FindField({
    super.key,
    required this.initial,
    required this.hint,
    required this.onChanged,
    required this.onClose,
    this.width = Tokens.findFieldWidth,
    this.closeWhenEmpty = true,
    this.autofocus = true,
    this._fill,
  });

  final String initial;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onClose;

  final double width;

  /// As [FieldBox.fill].
  Color get fill => _fill ?? Tokens.fieldFill;
  final Color? _fill;

  /// The clear key's side, inside the field's height.
  static double get clearSize => TouchTarget.keyHeight - Tokens.space2;

  /// Leaving it empty closes it. Off for a box that stays on the page.
  final bool closeWhenEmpty;
  final bool autofocus;

  @override
  State<FindField> createState() => _FindFieldState();
}

class _FindFieldState extends State<FindField> {
  late final _controller = TextEditingController(text: widget.initial);
  final _focus = FocusNode();
  var _hovered = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_leftEmpty);
    _focus.addListener(_ring);
    if (!widget.autofocus) return;
    // autofocus loses to whatever holds the keyboard; ask for it outright
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  void _ring() => setState(() {});

  // empties the field and keeps the keyboard in it
  void _clear() {
    setState(_controller.clear);
    widget.onChanged('');
    _focus.requestFocus();
  }

  // the first press clears the text, the next one closes
  void _escape() => _controller.text.isEmpty ? widget.onClose() : _clear();

  void _leftEmpty() {
    if (widget.closeWhenEmpty && !_focus.hasFocus && _controller.text.isEmpty) {
      widget.onClose();
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_leftEmpty);
    _focus.removeListener(_ring);
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TapRoom.around(
      child: CloseOnEscape(
        onClose: _escape,
        // lighter under the pointer, as Quick search's box is
        child: MouseRegion(
          cursor: SystemMouseCursors.text,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: FieldBox(
            fill: widget.fill,
            width: widget.width,
            height: TouchTarget.keyHeight,
            // the mark and the words stand where a list's under it do, and the
            // clear key has the same room on its three sides
            padding: const EdgeInsets.only(
              left: Tokens.space3,
              right: Tokens.space1,
            ),
            hovered: _hovered && !_focus.hasFocus,
            focused: _focus.hasFocus,
            child: Row(
              children: [
                AppIcon(
                  AppIcons.search,
                  size: Tokens.iconSize,
                  color: Tokens.inkSoft,
                ),
                const SizedBox(width: Tokens.space3),
                Expanded(
                  child: TapRoom(
                    child: FieldText(
                      controller: _controller,
                      focusNode: _focus,
                      hint: widget.hint,
                      label: widget.hint,
                      style: AppText.label(Tokens.ink),
                      // a phone's keyboard shows a search key, which puts the
                      // keyboard away
                      action: TextInputAction.search,
                      onChanged: (text) {
                        setState(() {});
                        widget.onChanged(text);
                      },
                    ),
                  ),
                ),
                // the clear key, as a search field has, once there is text
                if (_controller.text.isNotEmpty)
                  TapRoom(
                    child: Pressable(
                      label: 'Clear',
                      onPressed: _clear,
                      builder: (context, state) => FlatKey(
                        lit: state.hovered || state.focused,
                        sunk: state.pressed,
                        child: SizedBox.square(
                          dimension: FindField.clearSize,
                          child: Center(
                            child: AppIcon(
                              AppIcons.close,
                              size: Tokens.iconSize,
                              color: state.hovered
                                  ? Tokens.ink
                                  : Tokens.inkMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
