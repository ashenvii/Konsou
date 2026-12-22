import 'package:flutter/widgets.dart';

import 'back_guard.dart';
import 'close_on_escape.dart';
import 'open_layer.dart';
import 'page_dim.dart';

/// What every sheet stands on: the dimmed page, with the keyboard kept inside
/// and Escape, Back and a click on the dim calling [onClose]. It must be shown
/// as an entry of the overlay of its own (FadingPortal.ownLayer), since it
/// hides the page from a screen reader.
class SheetLayer extends StatelessWidget {
  const SheetLayer({super.key, required this.onClose, required this.builder});

  final VoidCallback onClose;

  /// Places the sheet in the window's room, inside a [SheetHold].
  final LayoutWidgetBuilder builder;

  @override
  Widget build(BuildContext context) => BackGuard(
    onBack: onClose,
    child: CloseOnEscape(
      onClose: onClose,
      child: OpenLayer(
        child: PageDim(
          onClose: onClose,
          blocksSemantics: true,
          // Cancel does it, with a name
          offersClose: false,
          child: LayoutBuilder(builder: builder),
        ),
      ),
    ),
  );
}
