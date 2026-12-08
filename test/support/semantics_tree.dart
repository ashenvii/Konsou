import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// How many nodes of the semantics tree the engine is sent have [text] in
/// their label. `find.bySemanticsLabel` reads each render object's own record,
/// which keeps a node that a modal has since dropped from the tree, so it
/// cannot tell whether a screen reader would still find the widget.
int nodesLabelled(WidgetTester tester, String text) {
  var count = 0;
  void walk(SemanticsNode node) {
    if (node.label.contains(text)) count++;
    node.visitChildren((child) {
      walk(child);
      return true;
    });
  }

  final owner = tester.binding.renderViews.first.owner!.semanticsOwner!;
  walk(owner.rootSemanticsNode!);
  return count;
}
