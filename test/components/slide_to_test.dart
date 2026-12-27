import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/slide_to.dart';

import '../support/pump_widget.dart';

void main() {
  late ScrollController controller;

  Future<BuildContext> pump(WidgetTester tester, {bool still = false}) async {
    controller = ScrollController();
    addTearDown(controller.dispose);
    await pumpWidget(
      tester,
      MediaQuery(
        data: MediaQueryData(disableAnimations: still),
        child: SizedBox(
          width: 300,
          height: 400,
          child: SingleChildScrollView(
            controller: controller,
            child: const SizedBox(height: 9000),
          ),
        ),
      ),
    );
    return tester.element(find.byType(SingleChildScrollView));
  }

  for (final (name, from, to) in [
    ('down', 0.0, 6000.0),
    ('up', 6000.0, 100.0),
  ]) {
    testWidgets('a long way $name starts within a screen of its end', (
      tester,
    ) async {
      final context = await pump(tester);
      controller.jumpTo(from);
      final slide = controller.slideTo(context, to);
      await tester.pump();
      expect((controller.offset - to).abs(), lessThanOrEqualTo(400));
      expect((controller.offset - to).abs(), greaterThan(300));
      await tester.pumpAndSettle();
      await slide;
      expect(controller.offset, to);
    });
  }

  testWidgets('a short way is slid whole', (tester) async {
    final context = await pump(tester);
    final slide = controller.slideTo(context, 300);
    await tester.pump();
    expect(controller.offset, 0);
    await tester.pumpAndSettle();
    await slide;
    expect(controller.offset, 300);
  });

  testWidgets('with animations off it is there at once', (tester) async {
    final context = await pump(tester, still: true);
    await controller.slideTo(context, 6000);
    expect(controller.offset, 6000);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
