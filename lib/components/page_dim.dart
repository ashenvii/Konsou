import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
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
class PageDim extends StatefulWidget {
  const PageDim({
    super.key,
    required this.onClose,
    this.closeOnWheel = false,
    this.blocksSemantics = false,
    this.offersClose = true,
    this.child,
  });

  /// The dim's colour, also under a badge laid on a picture.
  static final color = Tokens.wellEdge.withValues(alpha: Tokens.dimAlpha);

  final VoidCallback onClose;
  final bool closeOnWheel;
  final bool blocksSemantics;

  /// Whether a screen reader is offered the click that closes. Off where a
  /// named key on the panel does the same.
  final bool offersClose;
  final Widget? child;

  @override
  State<PageDim> createState() => _PageDimState();
}

class _PageDimState extends State<PageDim> {
  // the press closed a menu that was open over the dim, so it is spent
  var _spent = false;

  // a menu left open on the page would be stuck under the dim
  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addPostFrameCallback(
      (_) => CloseOnlyGuard.closeMenus(),
    );
  }

  // after the tap this press may end in; a screen reader's tap has no press
  void _pressEnded(PointerEvent _) => scheduleMicrotask(() => _spent = false);

  void _tap() {
    if (!_spent) widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final onClose = widget.onClose;
    return BlockSemantics(
      blocking: widget.blocksSemantics,
      child: Listener(
        onPointerDown: (_) => _spent = CloseOnlyGuard.closeMenus(),
        onPointerUp: _pressEnded,
        onPointerCancel: _pressEnded,
        onPointerSignal: widget.closeOnWheel
            ? (event) {
                if (event is PointerScrollEvent) onClose();
              }
            : null,
        // a touchpad's two finger scroll is a pan, not a wheel signal
        onPointerPanZoomStart: widget.closeOnWheel ? (_) => onClose() : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: !widget.offersClose,
          onTap: _tap,
          onSecondaryTap: _tap,
          child: ColoredBox(color: PageDim.color, child: widget.child),
        ),
      ),
    );
  }
}
