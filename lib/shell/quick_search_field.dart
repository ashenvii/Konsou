import 'dart:math' show max, min;
import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

import '../components/cap_centered_text.dart';
import '../components/field_text.dart';
import '../components/key_cap.dart';
import '../components/spring_to.dart';
import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';

/// The search field in the middle of the title bar. Closed it is a button:
/// icon, the word, and the shortcut as key caps. Open (owner picked A on the
/// scratch page, 2026-12-05) it grows in place to the width of the results
/// panel under it, joins the panel and is the field the words are typed in.
class QuickSearchField extends StatefulWidget {
  const QuickSearchField({
    super.key,
    this.open = false,
    this.onOpen,
    this.onChanged,
    this.onKeyEvent,
  });

  /// Marks the field's own box, apart from the bar-wide space it sits in.
  static const boxKey = ValueKey('quick-search-box');

  final bool open;

  /// A click on the closed field.
  final VoidCallback? onOpen;
  final ValueChanged<String>? onChanged;

  /// Keys pressed while the open field has the keyboard, which the text did
  /// not use: the arrows, Enter and Escape.
  final KeyEventResult Function(FocusNode node, KeyEvent event)? onKeyEvent;

  /// The open field's, and the results panel's, width in a bar [available]
  /// wide: kept clear of the buttons on either side.
  static double openWidth(double available) => max(
    Tokens.quickSearchWidth,
    min(Tokens.quickPanelWidth, available - 8 * Tokens.windowButtonWidth),
  );

  @override
  State<QuickSearchField> createState() => _QuickSearchFieldState();
}

class _QuickSearchFieldState extends State<QuickSearchField> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  bool _hovered = false;

  @override
  void didUpdateWidget(QuickSearchField old) {
    super.didUpdateWidget(old);
    if (widget.open && !old.open) _text.clear();
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final open = widget.open;
    return LayoutBuilder(
      builder: (context, box) => SpringTo(
        value: open ? 1 : 0,
        response: open
            ? Tokens.popoverOpenResponse
            : Tokens.popoverCloseResponse,
        builder: (context, t, _) {
          final fill = Color.lerp(
            _hovered && !open ? Tokens.fieldHover : Tokens.fieldFill,
            Tokens.panelFill,
            t,
          )!;
          final ink = open || _hovered ? Tokens.ink : Tokens.inkMuted;
          return Align(
            // a closed field floats in the bar, an open one sits on its floor
            // so the panel can hang from it
            alignment: Alignment.lerp(
              Alignment.center,
              Alignment.bottomCenter,
              t,
            )!,
            child: MouseRegion(
              cursor: open ? SystemMouseCursors.text : SystemMouseCursors.click,
              onEnter: (_) => setState(() => _hovered = true),
              onExit: (_) => setState(() => _hovered = false),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: open ? null : widget.onOpen,
                child: Semantics(
                  container: true,
                  button: !open,
                  label: open ? null : 'Search',
                  onTap: open ? null : widget.onOpen,
                  excludeSemantics: !open,
                  child: Focus(
                    onKeyEvent: widget.onKeyEvent,
                    child: DecoratedBox(
                      key: QuickSearchField.boxKey,
                      decoration: BoxDecoration(
                        color: fill,
                        borderRadius: BorderRadius.lerp(
                          Tokens.wellCorners,
                          Tokens.wellTopCorners,
                          t,
                        ),
                      ),
                      child: SizedBox(
                        width: lerpDouble(
                          Tokens.quickSearchWidth,
                          QuickSearchField.openWidth(box.maxWidth),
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
                              AppIcon(
                                AppIcons.search,
                                size: Tokens.iconSize,
                                color: ink,
                              ),
                              const SizedBox(width: Tokens.space2),
                              Expanded(
                                child: open
                                    ? FieldText(
                                        controller: _text,
                                        focusNode: _focus,
                                        placeholder: 'Type a title',
                                        style: AppText.label(
                                          Tokens.ink,
                                          size: Tokens.text2,
                                        ),
                                        placeholderColor: Tokens.inkMuted,
                                        cursorColor: Tokens.ink,
                                        autofocus: true,
                                        onChanged: widget.onChanged,
                                      )
                                    : CapCenteredText(
                                        'quick search',
                                        style: AppText.label(ink),
                                      ),
                              ),
                              const SizedBox(width: Tokens.space2),
                              KeyCaps(open ? 'Esc' : 'Ctrl+K'),
                            ],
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
      ),
    );
  }
}
