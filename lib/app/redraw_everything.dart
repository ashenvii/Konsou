import 'package:flutter/widgets.dart';

/// Draws the whole app again, for a change no widget can see coming: other
/// colors. Pages, scroll and typed text stay as they are. Call it from a press
/// or a system event, never while a widget builds.
void redrawEverything() {
  void visit(Element element) {
    element.markNeedsBuild();
    if (element is RenderObjectElement) element.renderObject.markNeedsPaint();
    element.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(visit);
}
