import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/design/timings.dart';
import 'package:konsou/shell/season_air.dart';
import 'package:konsou/shell/shell_scene.dart';

import '../support/pump_widget.dart';

void main() {
  test('the seasons turn with the anime calendar', () {
    SceneSeason of(int month, int day) =>
        readSceneSeason(DateTime(2026, month, day));
    expect(of(12, 31), SceneSeason.fall);
    expect(of(1, 1), SceneSeason.winter);
    expect(of(3, 31), SceneSeason.winter);
    expect(of(4, 1), SceneSeason.spring);
    expect(of(7, 1), SceneSeason.summer);
    expect(of(9, 30), SceneSeason.summer);
    expect(of(10, 1), SceneSeason.fall);
  });

  Widget host({bool still = false, bool shown = true}) => MediaQuery(
    data: MediaQueryData(disableAnimations: still),
    child: TickerMode(
      enabled: shown,
      child: const SizedBox(
        width: 400,
        height: 44,
        child: ShellScene(look: SceneLook(moves: true)),
      ),
    ),
  );

  // whether a step of the air asks for a new frame
  Future<bool> moves(WidgetTester tester) async {
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    await tester.binding.delayed(Timings.seasonAirStep * 2);
    return tester.binding.hasScheduledFrame;
  }

  testWidgets('it moves only while it is on screen', (tester) async {
    await pumpWidget(tester, host());
    expect(await moves(tester), isTrue);
    await pumpWidget(tester, host(shown: false));
    expect(await moves(tester), isFalse);
    await pumpWidget(tester, host());
    expect(await moves(tester), isTrue);
  });

  testWidgets('it stops while the app is not in front', (tester) async {
    await pumpWidget(tester, host());
    void put(AppLifecycleState state) =>
        tester.binding.handleAppLifecycleStateChanged(state);
    put(AppLifecycleState.inactive);
    expect(await moves(tester), isFalse);
    put(AppLifecycleState.resumed);
    expect(await moves(tester), isTrue);
  });

  testWidgets('with animations off the air is empty', (tester) async {
    await pumpWidget(tester, host(still: true));
    expect(await moves(tester), isFalse);
    expect(
      find.descendant(
        of: find.byType(SeasonAir),
        matching: find.byType(CustomPaint),
      ),
      findsNothing,
    );
  });

  testWidgets('every season paints, wide and narrow', (tester) async {
    for (final season in SceneSeason.values) {
      for (final size in const [Size(320, 60), Size(2560, 660)]) {
        setWindow(tester, size);
        final look = SceneLook(season: season, moves: true);
        await pumpWidget(tester, ShellScene(look: look));
        await pumpWidget(tester, PhoneScene(look: look));
        expect(tester.takeException(), isNull);
      }
    }
  });
}
