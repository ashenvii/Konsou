import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/app_sheet.dart';
import 'package:konsou/components/fading_portal.dart';
import 'package:konsou/design/tokens.dart';

import '../support/semantics_spy.dart';
import '../support/semantics_tree.dart';

// A sheet shown as an entry of the overlay of its own hides the page behind
// it from a screen reader and keeps its own nodes, with none sent that the
// tree cannot reach (the Windows bridge refuses that update).
class _Host extends StatefulWidget {
  const _Host();

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> with FadingPortalOwner<_Host> {
  @override
  Widget build(BuildContext context) {
    return FadingPortal(
      controller: portal,
      visible: portalOpen,
      ownLayer: true,
      overlay: (context) => AppSheet(
        title: 'Sheet title',
        changed: () => false,
        onCancel: closePortal,
        onDone: closePortal,
        child: Semantics(
          label: 'Sheet row',
          child: const SizedBox(width: 60, height: 20),
        ),
      ),
      child: Column(
        children: [
          Semantics(
            label: 'Page row',
            child: const SizedBox(width: 60, height: 20),
          ),
          GestureDetector(
            key: const Key('open'),
            behavior: HitTestBehavior.opaque,
            onTap: openPortal,
            child: const SizedBox(width: 40, height: 40),
          ),
        ],
      ),
    );
  }
}

void main() {
  SemanticsSpyBinding();
  setUp(orphans.clear);

  testWidgets('a sheet on its own layer hides the page and sends no orphan', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(800, 600)),
          child: Overlay(
            initialEntries: [OverlayEntry(builder: (_) => const _Host())],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(nodesLabelled(tester, 'Page row'), 1);
    spyStep = 'open';
    await tester.tap(find.byKey(const Key('open')));
    await tester.pump();
    await tester.pump(Tokens.motionOpen);
    await tester.pump(Tokens.motionOpen);
    expect(find.text('Sheet title'), findsOneWidget);
    expect(nodesLabelled(tester, 'Sheet row'), 1);
    expect(nodesLabelled(tester, 'Page row'), 0);
    spyStep = 'close';
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    await tester.pump(Tokens.motionOpen);
    await tester.pump(Tokens.motionOpen);
    await tester.pump();
    expect(nodesLabelled(tester, 'Sheet row'), 0);
    expect(nodesLabelled(tester, 'Page row'), 1);
    handle.dispose();
    expect(orphans, isEmpty);
  });
}
