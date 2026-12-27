import 'package:flutter/gestures.dart'
    show PointerDeviceKind, computeHitSlop, kPrimaryButton;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'focus_ring.dart';
import 'hold_repeat.dart';
import 'smooth_scroll.dart';
import 'touch_target.dart';

/// Whether a pressable is hovered, focused or pressed, for its builder.
class PressState {
  const PressState({
    required this.hovered,
    required this.focused,
    this.pressed = false,
  });

  final bool hovered;
  final bool focused;
  final bool pressed;
}

/// Whether a pointer has moved from where it went [down] as far as starts a
/// scroll.
bool hasMovedOff(BuildContext context, PointerEvent event, Offset down) =>
    (event.position - down).distance >
    computeHitSlop(event.kind, MediaQuery.maybeGestureSettingsOf(context));

/// The base of every pressable thing: hover, focus, press, keys, semantics.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.onPressed,
    required this.builder,
    this.label,
    this.selected,
    this.checked,
    this.toggled,
    this.expanded,
    this.autofocus = false,
    this.cursor = SystemMouseCursors.click,
    this._focusColor,
    this.corners = Tokens.keyCorners,
    this.ring = true,
    this.onRepeat,
  });

  final VoidCallback? onPressed;
  final Widget Function(BuildContext context, PressState state) builder;

  final String? label;
  final bool? selected;
  final bool? checked;

  /// For a switch: whether it is on.
  final bool? toggled;

  /// For a control that opens a menu: whether the menu is showing.
  final bool? expanded;
  final bool autofocus;

  final MouseCursor cursor;

  Color get focusColor => _focusColor ?? Tokens.ink;
  final Color? _focusColor;

  /// The focus ring's corners.
  final BorderRadius corners;

  /// Off where the key is drawn smaller than what can be hit, which rings
  /// itself.
  final bool ring;

  /// For a key that steps while it is held: told how many each step takes,
  /// once as the button goes down and again and again while it stays down
  /// (`HoldRepeat`). A finger steps as it lifts or once it holds, and not at
  /// all when it moves off into a scroll. The key's own press and Enter step by one through
  /// [onPressed]; the tap itself does nothing more.
  final ValueChanged<int>? onRepeat;

  // the press the innermost control took: a control inside another, as a
  // card's checkbox is, hears it first and the one around it stays up
  static int? _taken;

  /// Whether a control under the finger took this press, for what is around it.
  static bool hasTaken(int pointer) => _taken == pointer;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  // the pointer is over it; it reads as hovered only while no wheel glide
  // runs, so rows sliding under a still pointer do not light in turn
  bool _inside = false;
  bool _focused = false;
  bool _pressed = false;
  final _hold = HoldRepeat();

  // where a finger went down on a stepping key, until it moves off
  Offset? _fingerDown;

  @override
  void didUpdateWidget(Pressable old) {
    super.didUpdateWidget(old);
    // a key that goes off while held lets go: nothing hears the button come up
    if (widget.onPressed == null) {
      _hold.stop();
      _fingerDown = null;
      _pressed = false;
    }
  }

  @override
  void initState() {
    super.initState();
    WheelGlides.active.addListener(_glideChanged);
  }

  @override
  void dispose() {
    _hold.stop();
    WheelGlides.active.removeListener(_glideChanged);
    super.dispose();
  }

  // only the one under the pointer changes when a glide starts or lands
  void _glideChanged() {
    if (_inside) setState(() {});
  }

  void _setInside(bool inside) {
    if (_inside == inside) return;
    _inside = inside;
    // mid-glide nothing shows it, so nothing is rebuilt
    if (!WheelGlides.active.value) setState(() {});
  }

  void _setPressed(bool pressed) {
    // a finger can lift off a row that has scrolled out of the list
    if (!mounted) return;
    if (_pressed != pressed) setState(() => _pressed = pressed);
  }

  static const _activate = <ShortcutActivator, Intent>{
    SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
    SingleActivator(LogicalKeyboardKey.numpadEnter): ActivateIntent(),
    SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
  };

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final child = widget.builder(
      context,
      // A disabled control does not light up under the pointer.
      PressState(
        hovered: _inside && !WheelGlides.active.value && enabled,
        focused: _focused,
        pressed: _pressed && enabled,
      ),
    );
    return Semantics(
      button: true,
      label: widget.label,
      enabled: enabled,
      selected: widget.selected,
      checked: widget.checked,
      toggled: widget.toggled,
      expanded: widget.expanded,
      // a held key steps on the press, so the tap is told here for the
      // screen reader
      onTap: widget.onRepeat == null ? null : widget.onPressed,
      child: FocusableActionDetector(
        enabled: enabled,
        autofocus: widget.autofocus,
        mouseCursor: enabled ? widget.cursor : SystemMouseCursors.basic,
        shortcuts: _activate,
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onPressed?.call();
              return null;
            },
          ),
        },
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        child: MouseRegion(
          onEnter: (_) => _setInside(true),
          onExit: (_) => _setInside(false),
          // the press shows the moment the button goes down, not when the
          // tap is decided (a tap's down waits up to 100 ms, so a quick click
          // never showed it); the action still runs on the tap
          child: Listener(
            onPointerDown: enabled
                ? (event) {
                    if (event.buttons != kPrimaryButton) return;
                    if (Pressable.hasTaken(event.pointer)) return;
                    Pressable._taken = event.pointer;
                    _setPressed(true);
                    final repeat = widget.onRepeat;
                    if (repeat == null) return;
                    final mouse = event.kind == PointerDeviceKind.mouse;
                    _fingerDown = mouse ? null : event.position;
                    _hold.start(repeat, waits: !mouse);
                  }
                : null,
            // a finger moving as far as starts a scroll lets go of the key
            onPointerMove: enabled
                ? (event) {
                    final down = _fingerDown;
                    if (down == null || !hasMovedOff(context, event, down)) {
                      return;
                    }
                    _fingerDown = null;
                    _hold.stop();
                    _setPressed(false);
                  }
                : null,
            onPointerUp: enabled
                ? (_) {
                    _hold.lift();
                    _setPressed(false);
                  }
                : null,
            onPointerCancel: enabled
                ? (_) {
                    _hold.stop();
                    _setPressed(false);
                  }
                : null,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              // the held key's tap is told above; a second one here would
              // split it in two, the one with the focus unnamed
              excludeFromSemantics: widget.onRepeat != null,
              onTap: widget.onRepeat == null ? widget.onPressed : null,
              // a drag away from it lets go of the press
              onTapCancel: enabled ? () => _setPressed(false) : null,
              child: TouchTarget(
                child: FocusRing(
                  on: _focused && widget.ring,
                  color: widget.focusColor,
                  corners: widget.corners,
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
