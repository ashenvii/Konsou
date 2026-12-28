import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// While a menu that lets clicks through is open, a press on [child] closes
/// it and does nothing else, on the row around [child] too. For a title in a
/// list, a control that edits the list, and a menu's own opener.
class CloseOnlyGuard extends SingleChildRenderObjectWidget {
  const CloseOnlyGuard({super.key, required super.child}) : close = null;

  /// Guards [child] only while [on].
  const CloseOnlyGuard.when(bool on, {super.key, required super.child})
    : close = on ? null : _never;

  static bool _never({bool test = false}) => false;

  /// Guards the opener of one menu: [close] closes it and says whether it was
  /// open; asked with `test` it only says.
  const CloseOnlyGuard.opener({
    super.key,
    required bool Function({bool test}) this.close,
    required super.child,
  });

  final bool Function({bool test})? close;

  static final _menus = <VoidCallback>{};

  /// Lists an open menu by what closes it.
  static void addMenu(VoidCallback close) => _menus.add(close);

  /// Takes a closed menu off the list.
  static void removeMenu(VoidCallback close) => _menus.remove(close);

  /// Closes every open menu; true when there was one.
  static bool closeMenus({bool test = false}) {
    final open = _menus.toList();
    if (!test) {
      for (final close in open) {
        close();
      }
    }
    return open.isNotEmpty;
  }

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderGuard(close ?? closeMenus);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderGuard).close = close ?? closeMenus;
  }
}

// asked at each hit test, so nothing is rebuilt as menus open and close
class _RenderGuard extends RenderProxyBox {
  _RenderGuard(this.close);

  bool Function({bool test}) close;

  // the innermost tap wins, so the row around the control never gets it; a
  // drag is still the page's to scroll with
  final _claim = TapGestureRecognizer()
    ..onTap = _ignore
    ..onSecondaryTap = _ignore;

  static void _ignore() {}

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!close(test: true)) return super.hitTest(result, position: position);
    if (!size.contains(position)) return false;
    result.add(BoxHitTestEntry(this, position));
    return true;
  }

  // closed from here, since a menu does not hear a press on another layer
  @override
  void handleEvent(PointerEvent event, BoxHitTestEntry entry) {
    if (event is! PointerDownEvent || !close()) return;
    _claim.addPointer(event);
  }

  @override
  void dispose() {
    _claim.dispose();
    super.dispose();
  }
}
