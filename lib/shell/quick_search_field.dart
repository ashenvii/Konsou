import 'dart:ui' show lerpDouble;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../components/word_icon.dart';
import '../components/cap_centered_text.dart';
import '../components/field_text.dart';
import '../components/focus_ring.dart';
import '../components/hover_tip.dart';
import '../components/key_cap.dart';
import '../components/popover_placement.dart';
import '../components/spring_to.dart';
import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../icons/app_icons.dart';
import 'title_bar_room.dart';

/// The search field in the middle of the title bar. Closed it is a button: icon
/// and the words it searches, the shortcut in a hover tip. Open it grows in
/// place to the width of the results panel under it, joins the panel and is the
/// field the words are typed in.
class QuickSearchField extends StatefulWidget {
  const QuickSearchField({
    super.key,
    this.open = false,
    this.onOpen,
    this.onClose,
    this.onWarm,
    this.onChanged,
    this.onKeyEvent,
  });

  /// Marks the field's own box, apart from the bar-wide space it sits in.
  static const boxKey = ValueKey('quick-search-box');

  final bool open;

  /// A click on the closed field.
  final VoidCallback? onOpen;

  /// A click outside the field and its panel (both are in this tap group).
  final VoidCallback? onClose;

  /// The pointer came over the closed field: time to have the list ready.
  final VoidCallback? onWarm;
  final ValueChanged<String>? onChanged;

  /// Keys pressed while the open field has the keyboard, which the text did
  /// not use: the arrows, Enter and Escape.
  final KeyEventResult Function(FocusNode node, KeyEvent event)? onKeyEvent;

  @override
  State<QuickSearchField> createState() => _QuickSearchFieldState();
}

class _QuickSearchFieldState extends State<QuickSearchField> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  final _box = FocusNode();

  // opened from the keyboard, so the closed field gets its focus back; a
  // click leaves it with no ring
  bool _byKeyboard = false;
  bool _hovered = false;
  bool _focused = false;

  // closed it is a button, so the keyboard opens it as one
  KeyEventResult _openOnKey(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (event is! KeyDownEvent ||
        widget.onOpen == null ||
        (key != LogicalKeyboardKey.enter &&
            key != LogicalKeyboardKey.numpadEnter &&
            key != LogicalKeyboardKey.space)) {
      return KeyEventResult.ignored;
    }
    _byKeyboard = true;
    widget.onOpen!();
    return KeyEventResult.handled;
  }

  @override
  void didUpdateWidget(QuickSearchField old) {
    super.didUpdateWidget(old);
    if (widget.open && !old.open) {
      _text.clear();
      // autofocus loses to whatever holds the keyboard; ask for it outright
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.open) _focus.requestFocus();
      });
    } else if (!widget.open && old.open) {
      // before the text field goes, or its focus falls to the box
      _byKeyboard ? _box.requestFocus() : _box.unfocus();
      // the text field is gone before its focus is let go, so nothing tells
      // the box it lost it
      _focused = _byKeyboard;
      _byKeyboard = false;
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    _box.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final open = widget.open;
    return LayoutBuilder(
      builder: (context, box) {
        final room = TitleBarRoom.of(context, box.maxWidth);
        return SpringTo(
          value: open ? 1 : 0,
          response: open
              ? Tokens.popoverOpenResponse
              : Tokens.popoverCloseResponse,
          builder: (context, t, _) {
            final fill = Color.lerp(
              _hovered && !open ? Tokens.frameFieldHover : Tokens.frameField,
              Tokens.panelFill,
              t,
            )!;
            final ink = open || _hovered ? Tokens.ink : Tokens.inkSoft;
            return Container(
              // a closed field floats in the bar, an open one sits on its floor
              // so the panel can hang from it
              alignment: Alignment.lerp(
                Alignment.centerLeft,
                Alignment.bottomLeft,
                t,
              ),
              padding: EdgeInsets.only(
                left: lerpDouble(room.closed.left, room.open.left, t)!,
              ),
              child: MouseRegion(
                cursor: open
                    ? SystemMouseCursors.text
                    : SystemMouseCursors.click,
                onEnter: (_) {
                  setState(() => _hovered = true);
                  if (!open) widget.onWarm?.call();
                },
                onExit: (_) => setState(() => _hovered = false),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // told below, with its name
                  excludeFromSemantics: true,
                  onTap: open ? null : widget.onOpen,
                  child: Semantics(
                    container: true,
                    button: !open,
                    label: open ? null : 'Search',
                    onTap: open ? null : widget.onOpen,
                    excludeSemantics: !open,
                    child: TapRegion(
                      groupId: QuickSearchField,
                      enabled: open,
                      onTapOutside: (_) {
                        _byKeyboard = false;
                        widget.onClose?.call();
                      },
                      child: Focus(
                        focusNode: _box,
                        onKeyEvent: open ? widget.onKeyEvent : _openOnKey,
                        onFocusChange: (on) => setState(() => _focused = on),
                        // closed, a hover says the shortcut
                        child: HoverTip(
                          label: 'Search',
                          keys: 'Ctrl+K',
                          place: placePopover,
                          enabled: !open,
                          child: FocusRing(
                            on: _focused && !open,
                            corners: Tokens.wellCorners,
                            child: DecoratedBox(
                              key: QuickSearchField.boxKey,
                              decoration: BoxDecoration(
                                color: fill,
                                border: Border.all(
                                  color: open
                                      ? Tokens.fieldEdge
                                      : Tokens.frameFieldEdge,
                                ),
                                borderRadius: BorderRadius.lerp(
                                  Tokens.wellCorners,
                                  Tokens.wellTopCorners,
                                  t,
                                ),
                              ),
                              child: SizedBox(
                                width: lerpDouble(
                                  room.closed.width,
                                  room.open.width,
                                  t,
                                ),
                                height: lerpDouble(
                                  Tokens.quickSearchHeight,
                                  Tokens.barHeight,
                                  t,
                                ),
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: lerpDouble(
                                      Tokens.space2,
                                      Tokens.space4,
                                      t,
                                    )!,
                                  ),
                                  child: Row(
                                    children: [
                                      WordIcon(AppIcons.search, color: ink),
                                      Expanded(
                                        child: Padding(
                                          // inside, so the smallest key has room
                                          // for its icon in large text
                                          padding: const EdgeInsets.only(
                                            left: Tokens.space2,
                                          ),
                                          child: open
                                              ? FieldText(
                                                  controller: _text,
                                                  focusNode: _focus,
                                                  hint: 'Type a title',
                                                  label: 'Type a title',
                                                  style: AppText.label(
                                                    Tokens.ink,
                                                    size: Tokens.text2,
                                                  ),
                                                  autofocus: true,
                                                  // a click in the panel keeps
                                                  // the keyboard here
                                                  onTapOutside: (_) {},
                                                  onChanged: widget.onChanged,
                                                )
                                              : CapCenteredText(
                                                  room.closed.width <
                                                          Tokens
                                                              .quickSearchWidth
                                                      ? 'Search'
                                                      : 'Search your list and all '
                                                            'anime',
                                                  style: AppText.label(ink),
                                                ),
                                        ),
                                      ),
                                      if (open) ...[
                                        const SizedBox(width: Tokens.space2),
                                        const KeyCaps('Esc'),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
