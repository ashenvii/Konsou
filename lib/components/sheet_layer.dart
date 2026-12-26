import 'package:flutter/widgets.dart';

import 'back_guard.dart';
import 'close_on_escape.dart';
import 'open_layer.dart';
import 'page_dim.dart';
import 'presence.dart';
import 'safe_room.dart';

/// What every sheet stands on: the dimmed page, with the keyboard kept inside
/// and Escape, Back and a click on the dim calling [onClose]. It must be shown
/// as an entry of the overlay of its own (FadingPortal.ownLayer), since it
/// hides the page from a screen reader.
class SheetLayer extends StatelessWidget {
  const SheetLayer({super.key, required this.onClose, required this.builder});

  final VoidCallback onClose;

  /// Places the sheet in the window's room, inside a [SheetHold]. A phone's
  /// gesture bar is still in it, as the bottom padding.
  final LayoutWidgetBuilder builder;

  @override
  Widget build(BuildContext context) => BackGuard(
    onBack: onClose,
    child: CloseOnEscape(
      onClose: onClose,
      child: OpenLayer(
        child: switch (Presence.holdOf(context)) {
          null => _dim(_sheet),
          // on a spring the dim comes and goes with it, and the sheet draws
          // its own way in
          _ => Stack(
            fit: StackFit.expand,
            children: [
              FadeTransition(
                opacity: Presence.heldOf(context)!,
                alwaysIncludeSemantics: true,
                child: _dim(null),
              ),
              _sheet,
            ],
          ),
        },
      ),
    ),
  );

  Widget get _sheet =>
      SafeRoom(foot: false, child: LayoutBuilder(builder: builder));

  Widget _dim(Widget? child) => PageDim(
    onClose: onClose,
    blocksSemantics: true,
    // Cancel does it, with a name
    offersClose: false,
    child: child,
  );
}
