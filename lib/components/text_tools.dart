import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'back_guard.dart';
import 'cap_centered_text.dart';
import 'flat_key.dart';
import 'floating_panel.dart';
import 'popover_placement.dart';
import 'pressable.dart';

/// Whether [press] landed on a field's [TextTools] or [TextHandles]. They lie
/// over everything, so what closes on a press outside it asks this first.
bool isOnTextTools(PointerDownEvent press) => press.pointer == _press;

// the newest finger or button that went down on them; they hear it before
// anything that listens for a press outside
int? _press;

Widget _heard(Widget child) =>
    Listener(onPointerDown: (event) => _press = event.pointer, child: child);

/// Cut, Copy, Paste and Select all in a row over the text held in a field on a
/// touch screen, or under it where there is no room above. All four are always
/// there, greyed when there is nothing for them to do, so none moves.
class TextTools extends StatelessWidget {
  TextTools({super.key, required this.field})
    // read now: the row follows the field from where it stands as it opens
    : _anchors = field.contextMenuAnchors;

  final EditableTextState field;
  final TextSelectionToolbarAnchors _anchors;

  static TextStyle get _style => AppText.label(Tokens.ink);
  static TextStyle get _offStyle => AppText.label(Tokens.inkMuted);

  Rect get _anchor {
    final top = _anchors.primaryAnchor;
    final foot = _anchors.secondaryAnchor ?? top;
    // clear of the handles when it goes under the text
    return Rect.fromLTRB(
      top.dx,
      top.dy,
      top.dx,
      foot.dy + TextHandles.knobSize,
    );
  }

  Widget _tool(
    String label,
    void Function(SelectionChangedCause cause)? action,
  ) {
    return Pressable(
      onPressed: action == null
          ? null
          : () => action(SelectionChangedCause.toolbar),
      builder: (context, state) => FlatKey(
        lit: state.hovered || state.focused,
        sunk: state.pressed,
        shrink: false,
        corners: BorderRadius.zero,
        child: Container(
          constraints: const BoxConstraints(minHeight: Tokens.touchTarget),
          // a line between it and the one after
          decoration: BoxDecoration(
            border: Border(right: BorderSide(color: Tokens.panelEdge)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: Tokens.space3),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: CapCenteredText(
              label,
              style: action == null ? _offStyle : _style,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bars =
        MediaQuery.paddingOf(context) + const EdgeInsets.all(Tokens.space2);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return CustomSingleChildLayout(
      delegate: AnchoredLayout(
        _anchor,
        Tokens.space2,
        placeWithin(bars + EdgeInsets.only(bottom: keyboard), placeOverText),
      ),
      child: BackGuard(
        onBack: field.hideToolbar,
        child: _heard(
          FloatingPanel(
            // whether there is something to paste is known a moment later
            child: ListenableBuilder(
              listenable: field.clipboardStatus,
              // on two lines where the words are large
              builder: (context, _) => Wrap(
                children: [
                  _tool('Cut', field.cutEnabled ? field.cutSelection : null),
                  _tool('Copy', field.copyEnabled ? field.copySelection : null),
                  _tool('Paste', field.pasteEnabled ? field.pasteText : null),
                  _tool(
                    'Select all',
                    field.selectAllEnabled ? field.selectAll : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The two garnet handles at the ends of the text held, and the one under the
/// caret: a square under the line that a finger drags.
class TextHandles extends TextSelectionControls
    with TextSelectionHandleControls {
  static const knobSize = Tokens.space3;

  // a finger's room round the square, more of it below than over the text
  static const _room = Size.square(Tokens.touchTarget);
  static const _top = Tokens.space3;

  @override
  Size getHandleSize(double textLineHeight) => _room;

  @override
  Offset getHandleAnchor(TextSelectionHandleType type, double textLineHeight) =>
      Offset(_room.width / 2, _top);

  @override
  Widget buildHandle(
    BuildContext context,
    TextSelectionHandleType type,
    double textLineHeight, [
    VoidCallback? onTap,
  ]) => _heard(
    GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: CustomPaint(
        size: _room,
        painter: _HandlePainter(
          // the caret has its own line
          type == TextSelectionHandleType.collapsed ? 0 : textLineHeight,
        ),
      ),
    ),
  );
}

class _HandlePainter extends CustomPainter {
  const _HandlePainter(this.stem);

  /// How far the line goes up through the text.
  final double stem;

  static const _stemWidth = 2.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Tokens.pop;
    final foot = Offset(size.width / 2, TextHandles._top);
    canvas
      ..drawRect(
        Rect.fromLTRB(
          foot.dx - _stemWidth / 2,
          foot.dy - stem,
          foot.dx + _stemWidth / 2,
          foot.dy,
        ),
        paint,
      )
      ..drawRRect(
        Tokens.coverCorners.toRRect(
          Rect.fromCenter(
            center: foot + const Offset(0, TextHandles.knobSize / 2),
            width: TextHandles.knobSize,
            height: TextHandles.knobSize,
          ),
        ),
        paint,
      );
  }

  @override
  bool shouldRepaint(_HandlePainter old) => old.stem != stem;
}
