import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

/// Keeps the tree Windows builds from every semantics update the engine is
/// sent, and notes a node sent that the tree cannot reach, which the Windows
/// accessibility bridge logs as "will not be in the tree and is not the new
/// root" and refuses the update for. Make the binding first in `main`:
/// `SemanticsSpyBinding();`, clear [orphans] in `setUp`, read it at the end.
final orphans = <String>[];

/// The place a note names, set by the test as it goes.
var spyStep = '';

final _tree = <int, List<int>>{};

class SemanticsSpy implements ui.SemanticsUpdateBuilder {
  SemanticsSpy(this.real);
  final ui.SemanticsUpdateBuilder real;
  final _sent = <int, List<int>>{};
  final _labels = <int, String>{};

  @override
  dynamic noSuchMethod(Invocation i) {
    if (i.memberName == #updateNode) {
      final id = i.namedArguments[#id] as int;
      _sent[id] = List<int>.from(
        i.namedArguments[#childrenInTraversalOrder] as List,
      );
      _labels[id] = i.namedArguments[#label] as String;
      return Function.apply(real.updateNode, [], i.namedArguments);
    }
    if (i.memberName == #updateCustomAction) {
      return Function.apply(real.updateCustomAction, [], i.namedArguments);
    }
    return super.noSuchMethod(i);
  }

  @override
  ui.SemanticsUpdate build() {
    _tree.addAll(_sent);
    final reach = <int>{};
    void walk(int id) {
      if (!reach.add(id)) return;
      for (final c in _tree[id] ?? const <int>[]) {
        walk(c);
      }
    }

    walk(0);
    for (final id in _sent.keys) {
      if (!reach.contains(id)) {
        orphans.add('$spyStep: #$id "${_labels[id]}" sent with no parent');
      }
    }
    _tree.removeWhere((id, _) => !reach.contains(id));
    return real.build();
  }
}

class SemanticsSpyBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  ui.SemanticsUpdateBuilder createSemanticsUpdateBuilder() =>
      SemanticsSpy(super.createSemanticsUpdateBuilder());
}
