import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'presence.dart';

/// An [OverlayPortal] whose overlay fades in and out with [Presence]. The
/// owner calls [controller]'s show when it sets [visible]; Flutter allows
/// that only outside build. Taking it down is done here, once the fade out
/// has finished, and not if it was asked for again in the meantime.
class FadingPortal extends StatefulWidget {
  const FadingPortal({
    super.key,
    required this.controller,
    required this.visible,
    required this.overlay,
    required this.child,
    this.openTime = Tokens.motionOpen,
    this.spring = false,
    this.slides = false,
    this.ownLayer = false,
  });

  /// See [Presence.slides].
  final bool slides;

  /// Draws [overlay] as an entry of the page's [Overlay], not through an
  /// [OverlayPortal], so a [PageDim] with `blocksSemantics` in it can hide the
  /// page from a screen reader and keep the panel (see [AppPopover.ownLayer]).
  /// [controller] must be a [PortalGate]. [overlay] is built under the
  /// overlay, not under this widget: what it reads from above must be passed
  /// in.
  final bool ownLayer;

  /// Arrives and leaves on a spring ([Presence.spring]) instead of a fade.
  final bool spring;

  final OverlayPortalController controller;
  final bool visible;
  final WidgetBuilder overlay;
  final Widget child;
  final Duration openTime;

  @override
  State<FadingPortal> createState() => _FadingPortalState();
}

class _FadingPortalState extends State<FadingPortal> {
  OverlayEntry? _entry;

  // shown by the owner and not yet told by its rebuild: the entry builds
  // before the owner does, and would start out hidden
  var _justShown = false;

  void _gone() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final controller = widget.controller;
      if (mounted && !widget.visible && controller.isShowing) {
        controller.hide();
      }
    });
  }

  void _showEntry() {
    if (_entry != null) return;
    _justShown = true;
    final entry = _entry = OverlayEntry(builder: _entryLayer);
    Overlay.of(context).insert(entry);
  }

  void _hideEntry() {
    final entry = _entry;
    if (entry == null) return;
    _entry = null;
    entry.remove();
    entry.dispose();
  }

  Widget _entryLayer(BuildContext _) => Presence(
    visible: widget.visible || _justShown,
    openTime: widget.openTime,
    spring: widget.spring,
    slides: widget.slides,
    onGone: _gone,
    child: Builder(builder: widget.overlay),
  );

  @override
  void initState() {
    super.initState();
    _attach();
  }

  void _attach() {
    final controller = widget.controller;
    if (widget.ownLayer && controller is PortalGate) {
      controller._host = this;
    }
  }

  @override
  void didUpdateWidget(FadingPortal old) {
    super.didUpdateWidget(old);
    if (!widget.ownLayer) return;
    _attach();
    _justShown = false;
    final entry = _entry;
    if (entry == null) return;
    // the owner rebuilt during the frame; the overlay is asked after it
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (_entry == entry) entry.markNeedsBuild();
    });
  }

  @override
  void dispose() {
    final controller = widget.controller;
    if (controller is PortalGate && controller._host == this) {
      controller._host = null;
    }
    _hideEntry();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.ownLayer) return widget.child;
    return OverlayPortal(
      controller: widget.controller,
      overlayChildBuilder: (context) => Presence(
        visible: widget.visible,
        openTime: widget.openTime,
        spring: widget.spring,
        slides: widget.slides,
        onGone: _gone,
        child: widget.overlay(context),
      ),
      child: widget.child,
    );
  }
}

/// The open and closed state of a [FadingPortal] owned by a widget: [open]
/// shows it, running [also] in the same rebuild, and [close] lets it fade.
mixin FadingPortalOwner<T extends StatefulWidget> on State<T> {
  final portal = PortalGate();
  var portalOpen = false;

  void openPortal([VoidCallback? also]) {
    setState(() {
      also?.call();
      portalOpen = true;
    });
    portal.show();
  }

  void closePortal() {
    if (portalOpen) setState(() => portalOpen = false);
  }

  // the page's overlay starts below the bar and right of the rail
  RenderBox get overlayBox =>
      Overlay.of(context).context.findRenderObject()! as RenderBox;

  /// Where this widget sits in the overlay the portal draws in.
  Rect measureAnchor() {
    final box = context.findRenderObject()! as RenderBox;
    return box.localToGlobal(Offset.zero, ancestor: overlayBox) & box.size;
  }
}

/// The controller of a [FadingPortal] that may draw as an entry of the
/// overlay ([FadingPortal.ownLayer]): its show and hide go to the entry then,
/// and to the [OverlayPortal] otherwise.
class PortalGate extends OverlayPortalController {
  PortalGate();

  _FadingPortalState? _host;

  @override
  void show() => switch (_host) {
    final host? => host._showEntry(),
    null => super.show(),
  };

  @override
  void hide() => switch (_host) {
    final host? => host._hideEntry(),
    null => super.hide(),
  };

  @override
  bool get isShowing => _host?._entry != null || super.isShowing;
}
