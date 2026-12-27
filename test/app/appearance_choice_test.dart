import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/appearance_choice.dart';
import 'package:konsou/design/palette.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/shell/maximize_button_link.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late ProviderContainer container;
  final frames = <Map<Object?, Object?>>[];

  AppearanceChoice choice() =>
      container.read(appearanceChoiceProvider.notifier);

  Future<void> start(
    WidgetTester tester,
    AppearanceSetting saved, {
    Widget child = const SizedBox.shrink(),
  }) async {
    SharedPreferences.setMockInitialValues({});
    Tokens.palette = Palette.dark;
    addTearDown(() => Tokens.palette = Palette.dark);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    frames.clear();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      windowChannel,
      (call) async {
        frames.add(call.arguments as Map<Object?, Object?>);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        windowChannel,
        null,
      ),
    );
    container = ProviderContainer(
      overrides: [savedAppearanceProvider.overrideWithValue(saved)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(child);
    choice().refresh();
  }

  testWidgets('a pick changes what is on screen, the frame and is kept', (
    tester,
  ) async {
    await start(
      tester,
      const AppearanceSetting(),
      child: Builder(builder: (_) => ColoredBox(color: Tokens.ground)),
    );
    Color shown() => tester.widget<ColoredBox>(find.byType(ColoredBox)).color;
    expect(shown(), Palette.dark.ground);
    await choice().pick(Appearance.white);
    await tester.pump();
    expect(shown(), Palette.white.ground);
    expect(frames.last['light'], isTrue);
    expect(frames.last['ground'], Palette.white.ground.toARGB32());
    expect((await readAppearance()).picked, Appearance.white);
  });

  testWidgets('auto changes at the hour while the app is open', (tester) async {
    final opened = DateTime(2026, 12, 27, 18, 50);
    var now = opened;
    await withClock(Clock(() => now), () async {
      await start(tester, const AppearanceSetting(picked: Appearance.auto));
      expect(Tokens.palette, Palette.white);
      now = opened.add(const Duration(minutes: 9));
      await tester.pump(const Duration(minutes: 9));
      expect(Tokens.palette, Palette.white);
      now = opened.add(const Duration(minutes: 10));
      await tester.pump(const Duration(minutes: 1));
      expect(Tokens.palette, Palette.dark);
      now = DateTime(2026, 12, 28, 7);
      await tester.pump(const Duration(hours: 12));
      expect(Tokens.palette, Palette.white);
    });
    container.dispose();
  });

  testWidgets('back after a sleep it looks at the hour again', (tester) async {
    var now = DateTime(2026, 12, 27, 12);
    await withClock(Clock(() => now), () async {
      await start(tester, const AppearanceSetting(picked: Appearance.auto));
      now = DateTime(2026, 12, 27, 23);
      expect(Tokens.palette, Palette.white);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(Tokens.palette, Palette.dark);
    });
    container.dispose();
  });

  testWidgets('auto by device follows the device', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await start(
      tester,
      const AppearanceSetting(picked: Appearance.auto, autoBy: AutoBy.device),
    );
    expect(Tokens.palette, Palette.dark);
    expect(frames.last['asDevice'], isTrue);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    expect(Tokens.palette, Palette.white);
  });

  testWidgets('one picked by hand does not follow the device', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await start(tester, const AppearanceSetting());
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    expect(Tokens.palette, Palette.dark);
  });

  testWidgets('the two hours never meet', (tester) async {
    await start(tester, const AppearanceSetting(whiteFrom: 18, darkFrom: 19));
    AppearanceSetting now() => container.read(appearanceChoiceProvider);
    await choice().moveWhite(1);
    expect(now().whiteFrom, 20);
    await choice().moveWhite(-1);
    expect(now().whiteFrom, 18);
    await choice().moveDark(-1);
    expect(now().darkFrom, 17);
  });

  testWidgets('an hour goes round midnight', (tester) async {
    await start(tester, const AppearanceSetting(whiteFrom: 0, darkFrom: 23));
    await choice().moveWhite(-1);
    expect(container.read(appearanceChoiceProvider).whiteFrom, 22);
    await choice().moveDark(1);
    expect(container.read(appearanceChoiceProvider).darkFrom, 0);
  });
}
