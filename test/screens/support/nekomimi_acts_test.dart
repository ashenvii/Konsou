import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/screens/support/nekomimi_acts.dart';
import 'package:konsou/screens/support/nekomimi_player.dart';
import 'package:konsou/screens/support/nekomimi_puppet.dart';
import 'package:konsou/screens/support/nekomimi_set.dart';

import '../../support/nekomimi_page.dart';

/// He plays on a stage of numbers here, with no page round it.
class _Stage {
  _Stage(this.place) {
    set.cat.eyes(NekomimiFace.open);
  }

  final StagePlace place;
  final clock = StageClock();
  late final player = StagePlayer(const TestVSync(), clock);
  late final set = NekomimiSet(
    clock: clock,
    player: player,
    place: () => place,
  );
  late final acts = NekomimiActs(set, Random(5));
  bool ended = false;

  void play(NekomimiAct act) => player.play(_whole(act));

  Iterable<Beat> _whole(NekomimiAct act) sync* {
    yield* acts.play(act);
    set.cat.rest();
    ended = true;
  }

  Iterable<Beat> stop() sync* {
    set.clear();
  }

  void dispose() {
    player.dispose();
    set.dispose();
    clock.dispose();
  }
}

const _long = {NekomimiAct.dark, NekomimiAct.pile, NekomimiAct.huge};

const _places = {
  'a phone upright': StagePlace(
    size: Size(360, 736),
    key: Rect.fromLTWH(20, 544, 320, 52),
    catWidth: 84,
  ),
  'the smallest phone': StagePlace(
    size: Size(320, 524),
    key: Rect.fromLTWH(20, 340, 280, 52),
    catWidth: 84,
  ),
  'a phone on its side': StagePlace(
    size: Size(780, 336),
    key: Rect.fromLTWH(40, 240, 184, 48),
    catWidth: 62,
  ),
  'the smallest window': StagePlace(
    size: Size(912, 556),
    key: Rect.fromLTWH(72, 350, 300, 52),
    catWidth: 84,
  ),
  'a very large window': StagePlace(
    size: Size(2512, 1396),
    key: Rect.fromLTWH(72, 900, 300, 52),
    catWidth: 84,
  ),
};

/// What he looks like now, dot for dot.
Future<Uint8List> _draw(WidgetTester tester, NekomimiPuppet cat) async {
  final recorder = ui.PictureRecorder();
  cat.draw(
    Canvas(recorder)
      ..translate(20, 20)
      ..scale(3),
  );
  final image = recorder.endRecording().toImageSync(160, 190);
  final bytes = await tester.runAsync(image.toByteData);
  image.dispose();
  return bytes!.buffer.asUint8List();
}

void _expectStill(_Stage stage, {required bool lit}) {
  expect(stage.set.props, isEmpty);
  expect(stage.set.cat.hop.value, [0, 0]);
  expect(stage.set.cat.pawsShown.value, [1]);
  expect(stage.set.cat.paws.map((paw) => paw.value), everyElement([0, 0]));
  expect(stage.set.cat.turned, isFalse);
  expect(stage.set.tapped.value, isFalse);
  expect(stage.set.leavingShown.value, [0]);
  expect(stage.set.light.value, [lit ? 1 : 0]);
}

void main() {
  for (final MapEntry(key: where, value: place) in _places.entries) {
    for (final act in NekomimiAct.values) {
      testWidgets('${act.name} ends with him at rest, on $where', (
        tester,
      ) async {
        final stage = _Stage(place)..play(act);
        for (var i = 0; i < 1000 && !stage.ended; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(stage.ended, isTrue);
        await pumpFor(tester, const Duration(milliseconds: 500));
        // after a long scene only the key is left
        _expectStill(stage, lit: !_long.contains(act));
        expect(
          await _draw(tester, stage.set.cat),
          await _draw(tester, NekomimiPuppet(StageClock())),
        );
        expect(tester.binding.transientCallbackCount, 0);
        stage.dispose();
      });
    }
  }

  for (final act in NekomimiAct.values) {
    testWidgets('${act.name} can be cut short at any moment', (tester) async {
      for (var at = 40; at < 30000; at += at < 6000 ? 310 : 1700) {
        final stage = _Stage(_places.values.first)..play(act);
        await pumpFor(
          tester,
          Duration(milliseconds: at),
          step: const Duration(milliseconds: 90),
        );
        if (stage.ended) {
          stage.dispose();
          break;
        }
        stage.player.play(stage.stop());
        await pumpFor(tester, const Duration(seconds: 1));
        _expectStill(stage, lit: true);
        expect(
          await _draw(tester, stage.set.cat),
          await _draw(tester, NekomimiPuppet(StageClock())),
          reason: 'cut at $at',
        );
        expect(tester.binding.transientCallbackCount, 0);
        stage.dispose();
      }
    });
  }

  testWidgets('a slow screen plays an act in the same time', (tester) async {
    Future<int> time(int step) async {
      final stage = _Stage(_places.values.first)..play(NekomimiAct.dot);
      var spent = 0;
      while (!stage.ended) {
        await tester.pump(Duration(milliseconds: step));
        spent += step;
      }
      stage.dispose();
      return spent;
    }

    expect(await time(8), closeTo(11360, 150));
    expect(await time(400), closeTo(11360, 1700));
  });

  testWidgets('the ticker stands still in a long wait', (tester) async {
    final stage = _Stage(_places.values.first)..play(NekomimiAct.stare);
    await pumpFor(tester, const Duration(milliseconds: 300));
    expect(tester.binding.transientCallbackCount, 0);
    // the blink at 1.7 seconds
    await pumpFor(tester, const Duration(milliseconds: 1450));
    expect(stage.set.cat.face, NekomimiFace.shut);
    expect(tester.binding.transientCallbackCount, isPositive);
    stage.dispose();
  });

  testWidgets('held, an act stops where it is and goes on from there', (
    tester,
  ) async {
    final stage = _Stage(_places.values.first)..play(NekomimiAct.stare);
    await pumpFor(tester, const Duration(milliseconds: 1000));
    stage.player.held = true;
    await pumpFor(tester, const Duration(seconds: 5));
    expect(stage.set.cat.face, NekomimiFace.wide);
    stage.player.held = false;
    await pumpFor(tester, const Duration(milliseconds: 600));
    expect(stage.set.cat.face, NekomimiFace.wide);
    await pumpFor(tester, const Duration(milliseconds: 150));
    expect(stage.set.cat.face, NekomimiFace.shut);
    stage.dispose();
  });
}
