import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/detail_providers.dart';
import 'package:konsou/app/routes.dart';
import 'package:konsou/design/timings.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/detail_app.dart';

// the tree as Windows builds it from each update: id -> children
final tree = <int, List<int>>{};
final problems = <String>[];
var step = '';

/// Keeps the tree Windows would build from every semantics update, and notes
/// a node sent that its tree cannot reach, which Windows logs as an error.
class Spy implements ui.SemanticsUpdateBuilder {
  Spy(this.real);
  final ui.SemanticsUpdateBuilder real;
  final sent = <int, List<int>>{};
  final labels = <int, String>{};

  @override
  dynamic noSuchMethod(Invocation i) {
    if (i.memberName == #updateNode) {
      final id = i.namedArguments[#id] as int;
      sent[id] = List<int>.from(
        i.namedArguments[#childrenInTraversalOrder] as List,
      );
      labels[id] = i.namedArguments[#label] as String;
      return Function.apply(real.updateNode, [], i.namedArguments);
    }
    if (i.memberName == #updateCustomAction) {
      return Function.apply(real.updateCustomAction, [], i.namedArguments);
    }
    return super.noSuchMethod(i);
  }

  @override
  ui.SemanticsUpdate build() {
    tree.addAll(sent);
    final reach = <int>{};
    void walk(int id) {
      if (!reach.add(id)) return;
      for (final c in tree[id] ?? const <int>[]) {
        walk(c);
      }
    }

    walk(0);
    for (final id in sent.keys) {
      if (!reach.contains(id)) {
        problems.add('$step: #$id "${labels[id]}" sent with no parent');
      }
    }
    tree.removeWhere((id, _) => !reach.contains(id));
    return real.build();
  }
}

class SpyBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  ui.SemanticsUpdateBuilder createSemanticsUpdateBuilder() =>
      Spy(super.createSemanticsUpdateBuilder());
}

void main() {
  SpyBinding();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('opening and closing More sends no node without a parent', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    tester.view
      ..physicalSize = const Size(1200, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = buildRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      detailApp(
        router,
        page: DetailPageData(details: frierenDetails(), entry: frierenEntry),
      ),
    );
    await tester.pump(Timings.windowRestoreSettle);
    router.push(titlePath(frierenId));
    step = 'push';
    await tester.pumpAndSettle();
    step = 'open';
    await tester.tap(find.bySemanticsLabel('More').first);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    step = 'close';
    await tester.tapAt(const Offset(5, 790));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    handle.dispose();
    expect(problems, isEmpty);
  });
}
