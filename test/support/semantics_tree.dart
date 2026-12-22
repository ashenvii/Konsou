import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'library_screen_app.dart';
import 'semantics_spy.dart';

/// Every node of the semantics tree the engine is sent, in reading order.
/// `find.bySemanticsLabel` reads each render object's own record, which keeps
/// a node that a modal has since dropped from the tree, so it cannot tell
/// whether a screen reader would still find the widget.
List<SemanticsNode> listNodes(WidgetTester tester) {
  final nodes = <SemanticsNode>[];
  void walk(SemanticsNode node) {
    nodes.add(node);
    node
        .debugListChildrenInOrder(DebugSemanticsDumpOrder.traversalOrder)
        .forEach(walk);
  }

  final owner = tester.binding.renderViews.first.owner!.semanticsOwner!;
  walk(owner.rootSemanticsNode!);
  return nodes;
}

/// How many nodes of [listNodes] have [text] in their label.
int nodesLabelled(WidgetTester tester, String text) =>
    listNodes(tester).where((node) => node.label.contains(text)).length;

/// The name Android announces for what is open: the first label marked as a
/// name inside the last route scope of the tree. Null when it has none.
String? getRouteName(WidgetTester tester) {
  String? nameIn(SemanticsNode node) {
    if (node.flagsCollection.namesRoute && node.label.isNotEmpty) {
      return node.label;
    }
    for (final child in node.debugListChildrenInOrder(
      DebugSemanticsDumpOrder.traversalOrder,
    )) {
      final name = nameIn(child);
      if (name != null) return name;
    }
    return null;
  }

  final scopes = listNodes(tester).where((n) => n.flagsCollection.scopesRoute);
  return scopes.isEmpty ? null : nameIn(scopes.last);
}

/// Before each test under the spy: no saved settings, no faults left from the
/// last test, and fresh edits to read.
FakeEdits resetSpiedApp() {
  SharedPreferences.setMockInitialValues({});
  orphans.clear();
  return FakeEdits();
}
