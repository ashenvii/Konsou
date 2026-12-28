import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'anchored_grow.dart';
import 'back_guard.dart';
import 'close_on_escape.dart';
import 'close_only_guard.dart';
import 'popover_placement.dart';
import 'fading_portal.dart';
import 'open_layer.dart';
import 'presence.dart';
import 'pulled_sheet.dart';
import 'safe_room.dart';
import 'scroll_through_popovers.dart';
import 'text_tools.dart';

/// Opens and closes a popover from its anchor or its panel.
abstract interface class PopoverHandle {
  bool get isOpen;

  void open();

  void openAt(Offset globalPosition);

  /// Opens against [anchor], a rect in window coordinates. [lift] is a rect
  /// the backdrop is told about, such as the card the popover belongs to.
  /// [place] stands in for the popover's own this time, for a second way in.
  void openOver(Rect anchor, {Rect? lift, Placer? place});
  void close();
}

/// Builds an anchor or a popover, given its handle.
typedef PopoverBuilder = Widget Function(
  BuildContext context,
  PopoverHandle handle,
);

/// An anchor that opens a floating panel beside it, placed to fit the window.
/// A click outside closes it and, with no [backdrop], still does its job, so
/// one click leaves one menu and opens the next (Apple's popover guidance).
/// A [CloseOnlyGuard] takes the click instead: the titles of a list and their
/// edit controls, a dim, and the anchor itself. Under [ScrollThroughPopovers] the wheel still
/// scrolls the page.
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
    this.ownLayer = false,
    this.scrollThrough = true,
  });

  /// Under [ScrollThroughPopovers], leaves the page scrolling under it; off
  /// for a sheet that dims the page with its [backdrop] instead.
  final bool scrollThrough;

  /// Draws the popover as an entry of the page's [Overlay] instead of through
  /// an [OverlayPortal]. A portal's semantics hang under its anchor, so a
  /// [PageDim] with `blocksSemantics` inside it leaves the panel's nodes with
  /// no parent (Windows refuses that update). An entry is a sibling of the
  /// page, so the dim can hide the page from a screen reader and keep the
  /// panel. What the popover reads from above its anchor (an inherited
  /// widget) is not there: pass it in, or re-provide it inside.
  final bool ownLayer;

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
  Placer? _place;

  // the scope it opened under, until it closes
  ScrollThroughPopovers? _scope;

  // the entry of an [AppPopover.ownLayer], while it is in the overlay
  OverlayEntry? _entry;

  // counts the openings, so a panel opened again while the last one is still
  // fading starts afresh
  int _opening = 0;

  // open with no backdrop, so on CloseOnlyGuard's list
  var _counted = false;

  void _count(bool open) {
    if (open == _counted) return;
    _counted = open;
    open ? CloseOnlyGuard.addMenu(close) : CloseOnlyGuard.removeMenu(close);
  }

  @override
  bool get isOpen => portalOpen;

  Placer get _placeNow => _place ?? widget.place;
  bool get _isSheet => _placeNow == placeAtFoot;

  @override
  void open() => _show(measureAnchor());

  @override
  void openAt(Offset globalPosition) =>
      _show(overlayBox.globalToLocal(globalPosition) & Size.zero);

  @override
  void openOver(Rect anchor, {Rect? lift, Placer? place}) => _show(
    _toLayer(anchor),
    lift: lift == null ? null : _toLayer(lift),
    placer: place,
  );

  Rect _toLayer(Rect global) =>
      overlayBox.globalToLocal(global.topLeft) & global.size;

  void _show(Rect anchor, {Rect? lift, Placer? placer}) {
    if (!portalOpen) _opening++;
    _count(widget.backdrop == null);
    _window = View.of(context).physicalSize;
    if (_scope == null) {
      _scope = _scopeHere();
      if (_scope?.closeOnScroll ?? false) {
        _page = Scrollable.maybeOf(context)?.position;
        _page?.addListener(_pageScrolled);
      }
    }
    void place() {
      _anchor = anchor;
      _lift = lift ?? anchor;
      _place = placer;
    }

    if (widget.ownLayer) {
      setState(() {
        place();
        portalOpen = true;
      });
      _showEntry();
    } else {
      openPortal(place);
    }
    widget.onOpenChanged?.call(true, this);
  }

  void _showEntry() {
    final entry = _entry;
    if (entry != null) {
      _rebuildEntry();
      return;
    }
    final scope = _scopeHere();
    final made = _entry = OverlayEntry(
      builder: (context) => _layer(context, scope),
    );
    Overlay.of(context).insert(made);
  }

  // the entry builds under the overlay, not under this widget, so a change
  // here reaches it by asking; never while the frame is being built
  void _rebuildEntry() {
    final entry = _entry;
    if (entry == null) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (_entry == entry) entry.markNeedsBuild();
      });
    } else {
      entry.markNeedsBuild();
    }
  }

  void _entryGone() {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      final entry = _entry;
      if (entry != null && !portalOpen) {
        entry.remove();
        entry.dispose();
        _entry = null;
      }
    });
  }

  Widget _layer(BuildContext context, ScrollThroughPopovers? scope) {
    return Presence(
      visible: portalOpen,
      spring: true,
      slides: _isSheet,
      onGone: _entryGone,
      child: _panel(context, scope),
    );
  }

  Widget _panel(BuildContext context, ScrollThroughPopovers? scope) {
    return _PopoverLayer(
      anchor: _anchor,
      gap: widget.gap,
      place: _placeNow,
      scope: scope,
      open: portalOpen,
      tapGroup: widget.tapGroup ?? this,
      // built inside the popover's Presence, so it reads the popover's own
      // spring
      backdrop: switch (widget.backdrop) {
        final backdrop? => (context) => backdrop(context, this, _lift),
        null => null,
      },
      onAnchorHover: widget.onAnchorHover,
      onClose: close,
      child: KeyedSubtree(
        key: ValueKey(_opening),
        child: _isSheet
            ? PresenceSheet(
                onClose: close,
                child: widget.popoverBuilder(context, this),
              )
            // a list in it moves no sheet it was opened from
            : SheetPull(
                sheet: null,
                child: widget.popoverBuilder(context, this),
              ),
      ),
    );
  }

  ScrollThroughPopovers? _scopeHere() =>
      widget.scrollThrough ? ScrollThroughPopovers.maybeOf(context) : null;

  void _leaveScope() {
    _scope = null;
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
    _leaveScope();
    _count(false);
    closePortal();
    _rebuildEntry();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(AppPopover old) {
    super.didUpdateWidget(old);
    if (portalOpen) _rebuildEntry();
  }

  // the window's size when it opened: a keyboard coming up changes the
  // metrics too, and leaves it open
  Size? _window;

  // the anchor was measured against the old window and the page has moved
  @override
  void didChangeMetrics() {
    if (!portalOpen) return;
    if (View.of(context).physicalSize != _window) close();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (portalOpen) widget.onOpenChanged?.call(false, this);
    _leaveScope();
    _count(false);
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
    super.dispose();
  }

  // a press on what opened it only closes it
  Widget _anchorChild(BuildContext context) => CloseOnlyGuard.opener(
    close: ({test = false}) {
      final open = _counted;
      if (open && !test) close();
      return open;
    },
    child: widget.builder(context, this),
  );

  @override
  Widget build(BuildContext context) {
    if (widget.ownLayer) return _anchorChild(context);
    final scope = _scopeHere();
    return FadingPortal(
      controller: portal,
      visible: portalOpen,
      spring: true,
      slides: _isSheet,
      overlay: (context) => _panel(context, scope),
      child: _anchorChild(context),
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
    final edges = SafeRoom.readBars(context);
    // a phone's keyboard is one more bar: a number typed in a popover stays
    // in sight
    final bars = edges.copyWith(
      bottom: max(
        edges.bottom,
        MediaQuery.maybeViewInsetsOf(context)?.bottom ?? 0,
      ),
    );
    final layer = Stack(
      children: [
        if (scope == null)
          Positioned.fill(
            child:
                backdrop?.call(context) ??
                // the page under a menu does not scroll away from it
                Listener(
                  behavior: HitTestBehavior.translucent,
                  onPointerSignal: (event) => GestureBinding
                      .instance
                      .pointerSignalResolver
                      .register(event, (_) {}),
                  onPointerPanZoomStart: (_) => onClose(),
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
            // a sheet reaches the window's foot and keeps clear by itself
            bars: place == placeAtFoot ? EdgeInsets.zero : bars,
            slides: place == placeAtFoot,
            pixelRatio: MediaQuery.maybeDevicePixelRatioOf(context) ?? 1,
            shown: Presence.shownOf(context)!,
            // scaled and faded each frame of the grow, never redrawn
            child: RepaintBoundary(child: child),
          ),
        ),
      ],
    );
    // a backdrop takes its own clicks; otherwise a press anywhere outside
    // closes it and carries on to what it landed on
    final watched = scope == null && backdrop != null
        ? layer
        // asked, not turned off while it fades: a region turned off is still
        // registered until the next layout, which Flutter asserts against
        : TapRegion(
            groupId: tapGroup,
            onTapOutside: (press) {
              if (open && !isOnTextTools(press)) onClose();
            },
            child: scope == null
                ? layer
                : TapRegion(groupId: scope.group, child: layer),
          );
    return CloseOnEscape(
      onClose: onClose,
      child: BackGuard(
        on: open,
        onBack: onClose,
        child: OpenLayer(open: open, child: watched),
      ),
    );
  }
}
