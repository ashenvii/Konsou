import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/page_dim.dart';

import '../support/semantics_tree.dart';

// A modal hides the page behind it from the semantics tree and keeps its own
// panel in it. Every modal lays a PageDim over the page and under its panel,
// so this one place covers them all.
void main() {
  testWidgets('a page behind a dim is out of the tree, the panel is in', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: [
            Semantics(label: 'Page row', child: const SizedBox.expand()),
            Positioned.fill(
              child: PageDim(onClose: () {}, blocksSemantics: true),
            ),
            Semantics(
              label: 'Panel row',
              child: const SizedBox(width: 50, height: 50),
            ),
          ],
        ),
      ),
    );
    expect(nodesLabelled(tester, 'Panel row'), 1);
    expect(nodesLabelled(tester, 'Page row'), 0);
    handle.dispose();
  });

  testWidgets('a panel inside the dim stays in the tree, as the sheet is', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: [
            Semantics(label: 'Page row', child: const SizedBox.expand()),
            Positioned.fill(
              child: PageDim(
                onClose: () {},
                blocksSemantics: true,
                child: Semantics(
                  label: 'Sheet row',
                  child: const SizedBox(width: 50),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    expect(nodesLabelled(tester, 'Sheet row'), 1);
    expect(nodesLabelled(tester, 'Page row'), 0);
    handle.dispose();
  });

  testWidgets('a dim still fully faded blocks the page, as the panels set it', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: [
            Semantics(label: 'Page row', child: const SizedBox.expand()),
            Positioned.fill(
              child: FadeTransition(
                opacity: const AlwaysStoppedAnimation(0),
                alwaysIncludeSemantics: true,
                child: PageDim(onClose: () {}, blocksSemantics: true),
              ),
            ),
          ],
        ),
      ),
    );
    expect(nodesLabelled(tester, 'Page row'), 0);
    handle.dispose();
  });

  testWidgets('a dim that does not ask to block leaves the page in the tree', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: [
            Semantics(label: 'Page row', child: const SizedBox.expand()),
            Positioned.fill(child: PageDim(onClose: () {})),
          ],
        ),
      ),
    );
    expect(nodesLabelled(tester, 'Page row'), 1);
    handle.dispose();
  });

  testWidgets('without a dim the page stays in the tree', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Semantics(label: 'Page row', child: const SizedBox.expand()),
      ),
    );
    expect(nodesLabelled(tester, 'Page row'), 1);
    handle.dispose();
  });
}
