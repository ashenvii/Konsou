import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'anchored_grow.dart';
import 'close_on_escape.dart';
import 'popover_placement.dart';
import 'fading_portal.dart';
import 'presence.dart';
import 'scroll_through_popovers.dart';

/// Opens and closes a popover from its anchor or its panel.
abstract interface class PopoverHandle {
  bool get isOpen;

  void open();

  void openAt(Offset globalPosition);

  /// Opens against [anchor], a rect in window coordinates. [lift] is a rect
  /// the backdrop is told about, such as the card the popover belongs to.
  void openOver(Rect anchor, {Rect? lift});
  void close();
}

/// Builds an anchor or a popover, given its handle.
typedef PopoverBuilder = Widget Function(
  BuildContext context,
  PopoverHandle handle,
);

/// An anchor that opens a floating panel beside it, placed to fit the window.
/// A click outside closes it and goes no further; under
/// [ScrollThroughPopovers] the wheel still scrolls the page.
class AppPopover extends StatefulWidget {
  const AppPopover({
    super.key,
    required this.builder,
    required this.popoverBuilder,
    this.gap = 0,
    this.onAnchorHover,
    this.place = placePopover,
    this.backdrop,
    this.tapGroup,
    this.onOpenChanged,
  });

  final PopoverBuilder builder;
  final PopoverBuilder popoverBuilder;

  final double gap;

  /// Where the popover goes against its anchor.
  final Placer place;

  /// Drawn between the page and the popover, given the lift rect (the anchor
  /// when none was given) in the popover layer's coordinates. It takes the
  /// clicks that would otherwise close the popover, and draws its own coming
  /// and going from the popover's spring ([Presence.shownOf]).
  final Widget Function(BuildContext context, PopoverHandle handle, Rect lift)?
  backdrop;

  final ValueChanged<bool>? onAnchorHover;

  /// Under [ScrollThroughPopovers], a tap on a [TapRegion] in this group
  /// counts as inside the popover: it stays open and the tap goes through,
  /// as Display's layout key does.
  final Object? tapGroup;

  /// Told when the popover opens (true) and when it closes (false), with its
  /// handle, so a screen that has its own keys can give Escape to it first.
  final void Function(bool open, PopoverHandle handle)? onOpenChanged;

  @override
  State<AppPopover> createState() => _AppPopoverState();
}

class _AppPopoverState extends State<AppPopover>
    with FadingPortalOwner<AppPopover>, WidgetsBindingObserver
    implements PopoverHandle {
  Rect _anchor = Rect.zero;
  Rect _lift = Rect.zero;

  // the scope this one told it was open, until it closes
  ScrollThroughPopovers? _told;

  @override
  bool get isOpen => portalOpen;

  @override
  void open() => _show(measureAnchor());

  @override
  void openAt(Offset globalPosition) =>
      _show(overlayBox.globalToLocal(globalPosition) & Size.zero);

  @override
  void openOver(Rect anchor, {Rect? lift}) =>
      _show(_toLayer(anchor), lift: lift == null ? null : _toLayer(lift));

  Rect _toLayer(Rect global) =>
      overlayBox.globalToLocal(global.topLeft) & global.size;

  void _show(Rect anchor, {Rect? lift}) {
    if (_told == null) {
      _told = ScrollThroughPopovers.maybeOf(context);
      _told?.onOpen(true);
      if (_told?.closeOnScroll ?? false) {
        _page = Scrollable.maybeOf(context)?.position;
        _page?.addListener(_pageScrolled);
      }
    }
    openPortal(() {
      _anchor = anchor;
      _lift = lift ?? anchor;
    });
    widget.onOpenChanged?.call(true, this);
  }

  void _untell() {
    _told?.onOpen(false);
    _told = null;
    _page?.removeListener(_pageScrolled);
    _page = null;
  }

  // the page the anchor is on, while it is listened to
  ScrollPosition? _page;

  void _pageScrolled() {
    if (!portalOpen) return;
    // a page can move while it is laid out; close after that frame
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted && portalOpen) close();
      });
      return;
    }
    close();
  }

  @override
  void close() {
    if (portalOpen) widget.onOpenChanged?.call(false, this);
    _untell();
    closePortal();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  // the anchor was measured against the old window and the page has moved
  @override
  void didChangeMetrics() {
    if (portalOpen) close();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (portalOpen) widget.onOpenChanged?.call(false, this);
    _untell();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = ScrollThroughPopovers.maybeOf(context);
    return FadingPortal(
      controller: portal,
      visible: portalOpen,
      spring: true,
      overlay: (context) => _PopoverLayer(
        anchor: _anchor,
        gap: widget.gap,
        place: widget.place,
        scope: scope,
        open: portalOpen,
        tapGroup: widget.tapGroup ?? this,
        // built inside the popover's Presence, so it reads the popover's
        // own spring
        backdrop: switch (widget.backdrop) {
          final backdrop? => (context) => backdrop(context, this, _lift),
          null => null,
        },
        onAnchorHover: widget.onAnchorHover,
        onClose: close,
        child: widget.popoverBuilder(context, this),
      ),
      child: widget.builder(context, this),
    );
  }
}

class _PopoverLayer extends StatelessWidget {
  const _PopoverLayer({
    required this.anchor,
    required this.gap,
    required this.place,
    required this.scope,
    required this.open,
    required this.tapGroup,
    required this.backdrop,
    required this.onAnchorHover,
    required this.onClose,
    required this.child,
  });

  final Rect anchor;
  final double gap;
  final Placer place;
  final ScrollThroughPopovers? scope;

  /// Off while it fades out, so a click then goes to the page.
  final bool open;
  final Object tapGroup;
  final WidgetBuilder? backdrop;
  final ValueChanged<bool>? onAnchorHover;
  final VoidCallback onClose;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scope = this.scope;
    final layer = Stack(
      children: [
        if (scope == null)
          Positioned.fill(
            child:
                backdrop?.call(context) ??
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onClose,
                  onSecondaryTap: onClose,
                ),
          ),
        if (onAnchorHover != null)
          Positioned.fromRect(
            rect: anchor,
            child: MouseRegion(
              opaque: true,
              onEnter: (_) => onAnchorHover!(true),
              onExit: (_) => onAnchorHover!(false),
              child: GestureDetector(behavior: HitTestBehavior.opaque),
            ),
          ),
        Positioned.fill(
          child: AnchoredGrow(
            anchor: anchor,
            gap: gap,
            place: place,
            shown: Presence.shownOf(context)!,
            // scaled and faded each frame of the grow, never redrawn
            child: RepaintBoundary(child: child),
          ),
        ),
      ],
    );
    return CloseOnEscape(
      onClose: onClose,
      child: FocusScope(
        autofocus: true,
        child: scope == null
            ? layer
            // only the panel is hit, so the wheel and the pointer reach the
            // page around it; a press there closes it and is held back
            : TapRegion(
                enabled: open,
                groupId: tapGroup,
                consumeOutsideTaps: true,
                onTapOutside: (_) => onClose(),
                child: TapRegion(
                  enabled: open,
                  groupId: scope.group,
                  child: layer,
                ),
              ),
      ),
    );
  }
}
