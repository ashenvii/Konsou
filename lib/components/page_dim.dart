import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'close_only_guard.dart';

/// The dim laid over a page under something that asks for all the attention:
/// Quick search, the Library's quick panel, the picture viewer, the toast's
/// review. A click on it, a right click, or with [closeOnWheel] a turn of the
/// wheel or a touchpad scroll calls [onClose]. [child] sits on the dim.
///
/// With [blocksSemantics] the page under the dim is out of the semantics tree
/// too, so a screen reader cannot reach what it cannot see. Only for a layer
/// that is an overlay of its own: Quick search's, or an `AppPopover` with
/// `ownLayer: true` (the quick panel). Never for a popover shown through an
/// `OverlayPortal` (the sheet, for now): its semantics hang under the row
/// that opened it, and a block there leaves the panel's nodes without a
/// parent in the update sent to the engine, which Windows' accessibility
/// bridge refuses (one error per frame, a stale tree for a screen reader).
/// See notes/research/semantics-under-motion.md.
class PageDim extends StatelessWidget {
  const PageDim({
    super.key,
    required this.onClose,
    this.closeOnWheel = false,
    this.blocksSemantics = false,
    this.child,
  });

  /// The dim's colour, also under a badge laid on a picture.
  static final color = Tokens.wellEdge.withValues(alpha: Tokens.dimAlpha);

  final VoidCallback onClose;
  final bool closeOnWheel;
  final bool blocksSemantics;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return BlockSemantics(
      blocking: blocksSemantics,
      child: Listener(
        onPointerSignal: closeOnWheel
            ? (event) {
                if (event is PointerScrollEvent) onClose();
              }
            : null,
        // a touchpad's two finger scroll is a pan, not a wheel signal
        onPointerPanZoomStart: closeOnWheel ? (_) => onClose() : null,
        // with a menu open over it, the click closes only the menu
        child: CloseOnlyGuard(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onClose,
            onSecondaryTap: onClose,
            child: ColoredBox(color: color, child: child),
          ),
        ),
      ),
    );
  }
}
