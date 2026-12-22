import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A press on [child] does nothing but close what is open while [when] says
/// so: by default, while any menu that lets clicks through is open. For a
/// control that edits the list, a dim and a menu's own opener.
class CloseOnlyGuard extends SingleChildRenderObjectWidget {
  const CloseOnlyGuard({super.key, this.when, required super.child});

  final bool Function()? when;

  static int _openMenus = 0;

  /// Counts a menu in while it is open.
  static void addMenu() => _openMenus++;

  /// Counts it out again.
  static void removeMenu() => _openMenus--;

  static bool _anyMenu() => _openMenus > 0;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderGuard(when ?? _anyMenu);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderGuard).when = when ?? _anyMenu;
  }
}

// asked at each hit test, so nothing is rebuilt as menus open and close
class _RenderGuard extends RenderProxyBox {
  _RenderGuard(this.when);

  bool Function() when;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!when()) return super.hitTest(result, position: position);
    if (!size.contains(position)) return false;
    // taken here, so nothing under it or behind it hears the press
    result.add(BoxHitTestEntry(this, position));
    return true;
  }
}
