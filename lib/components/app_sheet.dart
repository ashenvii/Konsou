import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'app_menu.dart';
import 'back_guard.dart';
import 'cap_centered_text.dart';
import 'close_on_escape.dart';
import 'flat_key.dart';
import 'floating_panel.dart';
import 'hairline.dart';
import 'page_dim.dart';
import 'pressable.dart';
import 'smooth_scroll.dart';

/// A sheet over the dimmed page for editing one thing: [SheetPanel] centred
/// under the top when the window has room, else up from the bottom, full
/// width. Cancel, Escape, a click on the dim and Back close it at once when
/// nothing [changed]; with changes they ask "Discard changes?" first. Done
/// saves (DECISIONS "Detail, the sheet's Cancel").
class AppSheet extends StatefulWidget {
  const AppSheet({
    super.key,
    required this.title,
    required this.changed,
    required this.onCancel,
    required this.onDone,
    required this.child,
  });

  final String title;

  /// Whether closing without Done would lose an edit.
  final ValueGetter<bool> changed;

  /// Closes without saving.
  final VoidCallback onCancel;

  /// Saves and closes.
  final VoidCallback onDone;
  final Widget child;

  /// Whether a sheet [width] wide fits in [room] with the page's margin on
  /// both sides; when not, it comes up from the bottom.
  static bool centres(double room, double width) =>
      room >= width + 2 * Tokens.space5;

  @override
  State<AppSheet> createState() => _AppSheetState();
}

class _AppSheetState extends State<AppSheet> {
  var _asking = false;

  void _close() {
    if (_asking) {
      setState(() => _asking = false);
    } else if (widget.changed()) {
      setState(() => _asking = true);
    } else {
      widget.onCancel();
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.textScalerOf(context).scale(Tokens.sheetWidth);
    return BackGuard(
      onBack: _close,
      child: CloseOnEscape(
        onClose: _close,
        child: FocusScope(
          autofocus: true,
          child: PageDim(
            onClose: _close,
            // an entry of the overlay of its own (FadingPortal.ownLayer)
            blocksSemantics: true,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final centred = AppSheet.centres(constraints.maxWidth, width);
                final panel = SheetPanel(
                  title: widget.title,
                  onCancel: _close,
                  onDone: widget.onDone,
                  asking: _asking
                      ? _Discard(
                          onDiscard: widget.onCancel,
                          onKeep: () => setState(() => _asking = false),
                        )
                      : null,
                  child: widget.child,
                );
                // a click on the sheet is not a click on the dim
                final held = GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // it does nothing, so a screen reader is not offered it
                  excludeFromSemantics: true,
                  onTap: () {},
                  onSecondaryTap: () {},
                  // named by its title
                  child: Semantics(
                    container: true,
                    scopesRoute: true,
                    explicitChildNodes: true,
                    // takes the focus as it opens: the scope's own autofocus
                    // gives way to the page, which holds it already
                    child: Focus(autofocus: true, child: panel),
                  ),
                );
                if (!centred) {
                  return Align(
                    alignment: Alignment.bottomCenter,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: constraints.maxHeight - Tokens.barHeight,
                      ),
                      child: held,
                    ),
                  );
                }
                return Padding(
                  padding: const EdgeInsets.all(Tokens.space5),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: SizedBox(width: width, child: held),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// The sheet itself: Cancel, the title and Done along its top, a line, then
/// [child] scrolling under them. [asking] lies over it under Cancel.
class SheetPanel extends StatelessWidget {
  const SheetPanel({
    super.key,
    required this.title,
    required this.onCancel,
    required this.onDone,
    required this.child,
    this.asking,
  });

  final String title;
  final VoidCallback onCancel;
  final VoidCallback onDone;
  final Widget child;
  final Widget? asking;

  @override
  Widget build(BuildContext context) {
    final asking = this.asking;
    final top = Container(
      height: Tokens.barHeight,
      padding: const EdgeInsets.symmetric(horizontal: Tokens.space2),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: _SheetKey('Cancel', onPressed: onCancel),
            ),
          ),
          Semantics(
            container: true,
            header: true,
            namesRoute: true,
            child: CapCenteredText(
              title,
              style: AppText.label(Tokens.ink, bold: true),
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: _SheetKey('Done', onPressed: onDone, done: true),
            ),
          ),
        ],
      ),
    );
    return FloatingPanel(
      child: Stack(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              top,
              const Hairline(color: Tokens.panelEdge),
              Flexible(
                child: SmoothScroll(
                  builder: (context, controller) => SingleChildScrollView(
                    controller: controller,
                    padding: const EdgeInsets.all(Tokens.space4),
                    child: child,
                  ),
                ),
              ),
            ],
          ),
          if (asking != null) ...[
            // a click anywhere else on the sheet keeps editing
            Positioned.fill(child: asking),
          ],
        ],
      ),
    );
  }
}

/// Cancel or Done along the sheet's top: a flat key with a word, Done in
/// pop and bold.
class _SheetKey extends StatelessWidget {
  const _SheetKey(this.label, {required this.onPressed, this.done = false});

  final String label;
  final VoidCallback onPressed;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onPressed: onPressed,
      builder: (context, state) => FlatKey(
        lit: state.hovered || state.focused,
        sunk: state.pressed,
        child: Container(
          height: Tokens.controlHeight,
          padding: const EdgeInsets.symmetric(horizontal: Tokens.space3),
          child: Center(
            widthFactor: 1,
            child: CapCenteredText(
              label,
              style: AppText.label(done ? Tokens.pop : Tokens.ink, bold: done),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Discard changes?" under Cancel, with Discard and Keep editing. A click
/// beside it keeps editing.
class _Discard extends StatelessWidget {
  const _Discard({required this.onDiscard, required this.onKeep});

  final VoidCallback onDiscard;
  final VoidCallback onKeep;

  @override
  Widget build(BuildContext context) {
    final width = FloatingPanel.widthFor(MediaQuery.textScalerOf(context));
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onKeep,
      child: Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: const EdgeInsets.only(
            left: Tokens.space2,
            top: Tokens.barHeight,
          ),
          child: SizedBox(
            width: width,
            child: FloatingPanel(
              child: Padding(
                padding: const EdgeInsets.all(Tokens.space1),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        Tokens.space3,
                        Tokens.space2,
                        Tokens.space3,
                        Tokens.space2,
                      ),
                      child: Text(
                        'Discard changes?',
                        style: AppText.caption(Tokens.inkMuted, bold: true),
                      ),
                    ),
                    AppMenu(
                      panel: false,
                      entries: [
                        MenuEntry(
                          label: 'Discard',
                          destructive: true,
                          onPressed: onDiscard,
                        ),
                        MenuEntry(label: 'Keep editing', onPressed: onKeep),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
