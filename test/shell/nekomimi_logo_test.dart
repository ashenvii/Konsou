import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/load_progress.dart';
import 'package:konsou/app/load_wordmark.dart';
import 'package:konsou/design/timings.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/shell/app_shell.dart';
import 'package:konsou/shell/nekomimi_logo.dart';
import 'package:konsou/shell/phone_brand.dart';

import '../support/pump_widget.dart';

const _name = 'Nekomimi';
const _picture = Key('picture');

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  bool calm = false,
  Size size = const Size(400, 300),
}) async {
  setWindow(tester, size);
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: MediaQueryData(size: size, disableAnimations: calm),
        child: Overlay(
          initialEntries: [
            OverlayEntry(
              builder: (_) => RepaintBoundary(key: _picture, child: child),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> _pumpLogo(WidgetTester tester, {bool calm = false}) => _pump(
  tester,
  Align(
    alignment: Alignment.topLeft,
    child: SizedBox(
      width: 60,
      height: 60,
      child: NekomimiLogo(size: 40, left: 10, random: Random(3)),
    ),
  ),
  calm: calm,
);

// what he looks like now, without the tag
Future<Uint8List> _draw(WidgetTester tester) async {
  final box = tester.renderObject<RenderRepaintBoundary>(find.byKey(_picture));
  return (await tester.runAsync(() async {
    final image = await (box.debugLayer! as OffsetLayer).toImage(
      const Rect.fromLTWH(0, 0, 60, 60),
    );
    final bytes = await image.toByteData();
    image.dispose();
    return bytes!.buffer.asUint8List();
  }))!;
}

Future<void> _pumpFor(WidgetTester tester, Duration time) async {
  const step = Duration(milliseconds: 50);
  for (var gone = Duration.zero; gone < time; gone += step) {
    await tester.pump(step);
  }
}

void main() {
  testWidgets('a mouse that comes near wakes him, and he smiles again after', (
    tester,
  ) async {
    await _pumpLogo(tester);
    final rest = await _draw(tester);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: const Offset(390, 290));
    await mouse.moveTo(const Offset(380, 280));
    await _pumpFor(tester, const Duration(milliseconds: 500));
    expect(await _draw(tester), rest, reason: 'it is far away');

    await mouse.moveTo(const Offset(130, 40));
    await _pumpFor(tester, const Duration(milliseconds: 500));
    final right = await _draw(tester);
    expect(right, isNot(rest));
    await mouse.moveTo(const Offset(20, 150));
    await _pumpFor(tester, const Duration(milliseconds: 500));
    expect(await _draw(tester), isNot(right), reason: 'he looks after it');

    await _pumpFor(tester, const Duration(seconds: 2));
    expect(await _draw(tester), rest);
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('he sits whole at the middle, his paws clear of his head', (
    tester,
  ) async {
    await _pumpLogo(tester);
    final shot = await _draw(tester);
    bool drawn(int x, int y) => shot[(y * 60 + x) * 4 + 3] > 200;
    // his ears as far over the middle as his foot is under it
    expect(drawn(11, 6), isFalse);
    expect(drawn(11, 14), isTrue);
    expect(drawn(30, 50), isTrue);
    expect(drawn(30, 53), isFalse);
    expect(drawn(17, 43), isTrue);
    expect(drawn(17, 46), isFalse, reason: 'the gap over his paw');
    expect(drawn(17, 53), isTrue);
  });

  testWidgets('with nothing under him he never ducks away', (tester) async {
    await _pumpLogo(tester);
    for (var i = 0; i < 6; i++) {
      await tester.tapAt(const Offset(30, 40));
      for (var step = 0; step < 14; step++) {
        await _pumpFor(tester, const Duration(milliseconds: 200));
        final shot = await _draw(tester);
        expect(shot[(36 * 60 + 30) * 4 + 3], greaterThan(200));
      }
    }
  });

  testWidgets('a tap gets an act and his name, and both are over soon', (
    tester,
  ) async {
    await _pumpLogo(tester);
    final rest = await _draw(tester);
    for (var i = 0; i < 6; i++) {
      await tester.tapAt(const Offset(30, 40));
      await _pumpFor(tester, const Duration(milliseconds: 100));
      expect(await _draw(tester), isNot(rest), reason: 'he feels it at once');
      await _pumpFor(tester, const Duration(milliseconds: 300));
      expect(find.text(_name), findsOneWidget);
      await _pumpFor(tester, Timings.nekomimiName);
      expect(find.text(_name), findsNothing);
      await _pumpFor(tester, const Duration(seconds: 7));
      expect(await _draw(tester), rest);
    }
  });

  testWidgets('under a mouse his name stays until it leaves', (tester) async {
    await _pumpLogo(tester);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: const Offset(30, 40));
    await mouse.down(const Offset(30, 40));
    await mouse.up();
    await _pumpFor(tester, const Duration(seconds: 3));
    expect(find.text(_name), findsOneWidget);
    await mouse.moveTo(const Offset(300, 200));
    await _pumpFor(tester, const Duration(seconds: 1));
    expect(find.text(_name), findsNothing);
  });

  testWidgets('a drag or the other button is no press', (tester) async {
    await _pumpLogo(tester);
    await tester.dragFrom(const Offset(30, 40), const Offset(0, 30));
    await tester.tapAt(
      const Offset(30, 40),
      buttons: kSecondaryButton,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text(_name), findsNothing);
  });

  testWidgets('with reduced motion he only says his name', (tester) async {
    await _pumpLogo(tester, calm: true);
    final rest = await _draw(tester);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: const Offset(120, 40));
    await mouse.moveTo(const Offset(90, 40));
    await tester.tapAt(const Offset(30, 40));
    await _pumpFor(tester, const Duration(milliseconds: 400));
    expect(find.text(_name), findsOneWidget);
    expect(await _draw(tester), rest);
    await _pumpFor(tester, const Duration(seconds: 3));
    await tester.pump(Timings.nekomimiStill * 2);
    await tester.pump(const Duration(milliseconds: 500));
    expect(await _draw(tester), rest);
  });

  testWidgets('now and then he does something, but not behind another window', (
    tester,
  ) async {
    Future<bool> stirs() async {
      final rest = await _draw(tester);
      await tester.pump(Timings.nekomimiStill - const Duration(seconds: 1));
      if (tester.binding.transientCallbackCount > 0) fail('too soon');
      for (var i = 0; i < 90; i++) {
        await tester.pump(const Duration(milliseconds: 500));
        if (!listEquals(await _draw(tester), rest)) return true;
      }
      return false;
    }

    await _pumpLogo(tester);
    expect(await stirs(), isTrue);
    await _pumpFor(tester, const Duration(seconds: 8));

    final binding = tester.binding;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(await stirs(), isFalse);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 50));
    expect(binding.transientCallbackCount, greaterThan(0));
  });

  testWidgets('the window is still dragged by him', (tester) async {
    final calls = <String>[];
    const channel = MethodChannel('window_manager');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      calls.add(call.method);
      return call.method.startsWith('is') ? false : null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    await _pump(
      tester,
      AppShell(
        openSupport: () {},
        rail: const SizedBox.shrink(),
        child: const SizedBox.expand(),
      ),
      size: const Size(960, 600),
    );
    final logo = tester.getCenter(find.byType(NekomimiLogo));
    expect(logo.dy, Tokens.barHeight / 2, reason: "on the name's line");
    calls.clear();
    await tester.dragFrom(
      logo,
      const Offset(60, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(calls, contains('startDragging'));
    expect(find.text(_name), findsNothing);
  });

  for (final loading in [false, true]) {
    testWidgets(
      'a tap on the name in a phone\'s heading is ${loading ? 'the loading '
                'list\'s while it loads' : 'one on him'}',
      (tester) async {
        await _pump(
          tester,
          Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              height: Tokens.phoneHeadingHeight,
              child: PhoneBrand(
                wordmark: LoadWordmark(
                  progress: loading
                      ? const LoadProgress(
                          job: LoadJob.covers,
                          covers: (done: 1, total: 9),
                        )
                      : const LoadProgress(),
                  updates: const Stream.empty(),
                ),
              ),
            ),
          ),
        );
        final logo = tester.getSize(find.byType(NekomimiLogo));
        expect(logo.width, greaterThanOrEqualTo(48));
        expect(logo.height, greaterThanOrEqualTo(48));
        await tester.tapAt(tester.getCenter(find.byType(LoadWordmark)));
        await _pumpFor(tester, const Duration(milliseconds: 400));
        expect(find.text(_name), loading ? findsNothing : findsOneWidget);
        expect(
          find.text('Loading your library'),
          loading ? findsOneWidget : findsNothing,
        );
      },
    );
  }
}
