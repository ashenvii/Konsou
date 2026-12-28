import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/shell/season_tones.dart';
import 'package:konsou/shell/support_scene.dart';

import '../support/pump_widget.dart';

void main() {
  Widget host({
    bool still = false,
    bool shown = true,
    SupportSceneShape? of,
    SceneSeason season = SceneSeason.spring,
  }) => MediaQuery(
    data: MediaQueryData(disableAnimations: still),
    child: TickerMode(
      enabled: shown,
      child: SupportScene(shape: of ?? SupportSceneShape.up, season: season),
    ),
  );

  // the night, the house, and the petals while there are any
  Finder layers() => find.descendant(
    of: find.byType(SupportScene),
    matching: find.byType(CustomPaint),
  );
  double nearness(WidgetTester tester) =>
      tester.widget<ScaleTransition>(find.byType(ScaleTransition)).scale.value;

  testWidgets('it moves in, then only the petals go on', (tester) async {
    await pumpWidget(tester, host());
    expect(nearness(tester), 1.12);
    expect(layers(), findsNWidgets(3));
    await tester.pump(const Duration(seconds: 4));
    expect(nearness(tester), 1);
    expect(tester.binding.transientCallbackCount, 1);
    await tester.pumpWidget(const SizedBox());
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('with animations off nothing ticks and no petal falls', (
    tester,
  ) async {
    await pumpWidget(tester, host(still: true));
    expect(nearness(tester), 1);
    expect(layers(), findsNWidgets(2));
    expect(tester.binding.hasScheduledFrame, isFalse);

    await pumpWidget(tester, host());
    expect(layers(), findsNWidgets(3));
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await pumpWidget(tester, host(still: true));
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('the air waits while another window is in front', (tester) async {
    await pumpWidget(tester, host());
    await tester.pump(const Duration(seconds: 4));
    final binding = tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    addTearDown(
      () => binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed),
    );
    await tester.pump();
    expect(binding.transientCallbackCount, 0);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(binding.transientCallbackCount, 1);
  });

  testWidgets('it stops while it is not on screen', (tester) async {
    await pumpWidget(tester, host());
    await tester.pump(const Duration(milliseconds: 500));
    await pumpWidget(tester, host(shown: false));
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('it paints in every season and size, none at all too', (
    tester,
  ) async {
    for (final shape in SupportSceneShape.values) {
      for (final size in const [Size.zero, Size(320, 200), Size(2512, 1396)]) {
        setWindow(tester, size.isEmpty ? const Size(400, 400) : size);
        for (final season in SceneSeason.values) {
          await pumpWidget(
            tester,
            SizedBox.fromSize(
              size: size,
              child: host(of: shape, season: season),
            ),
          );
          expect(tester.takeException(), isNull);
        }
      }
    }
  });
}
