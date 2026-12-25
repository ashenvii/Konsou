import 'dart:math' show Random;
import 'dart:ui' show SemanticsAction;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/screens/support/nekomimi_acts.dart';
import 'package:konsou/screens/support/nekomimi_goodbye.dart';
import 'package:konsou/screens/support/nekomimi_stage.dart';

import '../../support/nekomimi_page.dart';
import '../../support/pump_widget.dart';

const _second = Duration(seconds: 1);

/// How much of the page shows, from 0 to 1.
double _light(WidgetTester tester) => tester
    .widget<FadeTransition>(
      find.descendant(
        of: find.byType(StageLeaves).first,
        matching: find.byType(FadeTransition),
      ),
    )
    .opacity
    .value;

bool _moving(WidgetTester tester) => tester.binding.transientCallbackCount > 0;

/// The middle of his head, over the right end of the key.
Offset _head(WidgetTester tester) =>
    tester.getRect(find.byKey(NekomimiPage.donateKey)).topRight +
    const Offset(-54, -25);

/// A page left alone until its long scene is on.
Future<void> _untilScene(WidgetTester tester, NekomimiPage page) async {
  await pumpNekomimi(tester, page);
  await pumpFor(tester, const Duration(seconds: 65));
  expect(_light(tester), 0);
}

void _setLife(WidgetTester tester, AppLifecycleState state) =>
    tester.binding.handleAppLifecycleStateChanged(state);

void main() {
  testWidgets('he stands still between two acts', (tester) async {
    await pumpNekomimi(tester, NekomimiPage(size: phoneUp, luck: SetLuck()));
    await pumpFor(tester, untilFirstAct + const Duration(milliseconds: 600));
    expect(_moving(tester), isTrue);
    await pumpFor(tester, const Duration(milliseconds: 2980));
    expect(_moving(tester), isFalse);
    expect(tester.binding.hasScheduledFrame, isFalse);
    // he does something again on his own
    var moved = false;
    for (var i = 0; i < 150; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      moved |= _moving(tester);
    }
    expect(moved, isTrue);
    await closeNekomimi(tester);
  });

  for (final act in NekomimiAct.values) {
    testWidgets('the page can close in the middle of ${act.name}', (
      tester,
    ) async {
      for (final at in const [100, 900, 2000, 5000]) {
        await pumpNekomimi(
          tester,
          NekomimiPage(
            size: pcWindow,
            luck: SetLuck(first: act),
          ),
        );
        await pumpFor(tester, untilFirstAct + Duration(milliseconds: at));
        await closeNekomimi(tester);
        await tester.pump(_second);
        expect(_moving(tester), isFalse);
      }
    });
  }

  testWidgets('a visit does not begin with what the last one ended on', (
    tester,
  ) async {
    for (var seed = 0; seed < 12; seed++) {
      final luck = NekomimiLuck(random: Random(seed))..last = NekomimiAct.pat;
      await pumpNekomimi(tester, NekomimiPage(size: phoneUp, luck: luck));
      await pumpFor(tester, untilFirstAct + const Duration(milliseconds: 40));
      expect(luck.last, isNot(NekomimiAct.pat), reason: 'seed $seed');
      await closeNekomimi(tester);
    }
  });

  testWidgets('the page can close as it opens', (tester) async {
    await pumpNekomimi(tester, NekomimiPage(size: phoneUp, luck: SetLuck()));
    await closeNekomimi(tester);
    await tester.pumpWidget(NekomimiPage(size: phoneUp, luck: SetLuck()));
    await closeNekomimi(tester);
  });

  group('left alone', () {
    for (final act in _longActs) {
      testWidgets('a minute brings ${act.name}, once', (tester) async {
        await pumpNekomimi(
          tester,
          NekomimiPage(
            size: phoneUp,
            luck: SetLuck(long: act),
          ),
        );
        await pumpFor(tester, const Duration(seconds: 59));
        expect(_light(tester), 1);
        // the act he may be in, and then the whole scene
        await pumpFor(tester, const Duration(seconds: 45));
        expect(_light(tester), 0);
        expect(find.byKey(NekomimiPage.donateKey).hitTestable(), findsOne);

        final mouse = await hoverMouse(tester);
        await mouse.moveTo(const Offset(30, 300));
        await pumpFor(tester, const Duration(milliseconds: 500));
        expect(_light(tester), 1);
        await pumpFor(tester, const Duration(seconds: 200));
        expect(_light(tester), 1);
        await closeNekomimi(tester);
      });
    }

    // the minute ends in one of his acts for some of these
    for (final from in [10, 12, 14, 16, 18, 20]) {
      testWidgets('one a visit, also when the window changes as it is due, '
          'touched after $from seconds', (tester) async {
        final luck = SetLuck(then: NekomimiAct.doze);
        await pumpNekomimi(tester, NekomimiPage(size: phoneUp, luck: luck));
        await pumpFor(tester, Duration(seconds: from));
        await tester.tapAt(const Offset(30, 300));
        await pumpFor(tester, const Duration(seconds: 59));
        // too small a change to cut what he does
        for (var i = 0; i < 100 && _light(tester) == 1; i++) {
          final size = Size(phoneUp.width, phoneUp.height + 0.1 * (i % 2));
          await tester.pumpWidget(NekomimiPage(size: size, luck: luck));
          await pumpFor(tester, const Duration(milliseconds: 100));
        }
        await pumpFor(tester, const Duration(seconds: 30));
        expect(_light(tester), 0);
        final mouse = await hoverMouse(tester);
        await mouse.moveTo(const Offset(30, 300));
        await pumpFor(tester, const Duration(milliseconds: 500));
        for (var i = 0; i < 100; i++) {
          await pumpFor(tester, const Duration(seconds: 1));
          expect(_light(tester), 1);
        }
        await closeNekomimi(tester);
      });
    }

    testWidgets('nothing on the page moves while it is dark', (tester) async {
      await pumpNekomimi(tester, NekomimiPage(size: phoneUp, luck: SetLuck()));
      bool moves() =>
          TickerMode.valuesOf(tester.element(find.text(NekomimiPage.words)))
              .enabled;
      expect(moves(), isTrue);
      await pumpFor(tester, const Duration(seconds: 104));
      expect(_light(tester), 0);
      expect(moves(), isFalse);
      await tester.tapAt(const Offset(30, 300));
      await pumpFor(tester, const Duration(milliseconds: 500));
      expect(moves(), isTrue);
      await closeNekomimi(tester);
    });

    for (final (what, act) in <(String, Future<void> Function(WidgetTester))>[
      ('a touch', (tester) => tester.tapAt(const Offset(30, 300))),
      ('a key', (tester) => tester.sendKeyEvent(LogicalKeyboardKey.tab)),
      (
        'the wheel',
        (tester) => tester.sendEventToBinding(
          const PointerScrollEvent(
            position: Offset(30, 300),
            scrollDelta: Offset(0, 40),
          ),
        ),
      ),
      (
        'the mouse',
        (tester) async {
          final mouse = await hoverMouse(tester);
          await mouse.moveTo(const Offset(30, 300));
          await mouse.removePointer();
        },
      ),
    ]) {
      testWidgets('$what starts the minute anew', (tester) async {
        await pumpNekomimi(
          tester,
          NekomimiPage(size: phoneUp, luck: SetLuck()),
        );
        await pumpFor(tester, const Duration(seconds: 50));
        await act(tester);
        await pumpFor(tester, const Duration(seconds: 58));
        expect(_light(tester), 1);
        await pumpFor(tester, const Duration(seconds: 12));
        expect(_light(tester), lessThan(1));
        await closeNekomimi(tester);
      });
    }

    testWidgets('only the time in front counts', (tester) async {
      addTearDown(() => _setLife(tester, AppLifecycleState.resumed));
      await pumpNekomimi(tester, NekomimiPage(size: phoneUp, luck: SetLuck()));
      await pumpFor(tester, const Duration(seconds: 30));
      _setLife(tester, AppLifecycleState.inactive);
      await pumpFor(tester, const Duration(minutes: 3));
      expect(_light(tester), 1);
      expect(_moving(tester), isFalse);
      _setLife(tester, AppLifecycleState.resumed);
      await pumpFor(tester, const Duration(seconds: 28));
      expect(_light(tester), 1);
      await pumpFor(tester, const Duration(seconds: 12));
      expect(_light(tester), lessThan(1));
      await closeNekomimi(tester);
    });

    testWidgets('not while the browser is open, and he spins after', (
      tester,
    ) async {
      final luck = SetLuck();
      await pumpNekomimi(tester, NekomimiPage(size: phoneUp, luck: luck));
      await pumpFor(tester, const Duration(seconds: 20));
      await tester.pumpWidget(
        NekomimiPage(size: phoneUp, luck: luck, away: true),
      );
      await pumpFor(tester, _second);
      await pumpFor(tester, const Duration(minutes: 3));
      expect(_light(tester), 1);
      expect(_moving(tester), isFalse);
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.pumpWidget(NekomimiPage(size: phoneUp, luck: luck));
      // nothing but a spin moves this long
      await pumpFor(tester, const Duration(milliseconds: 700));
      for (var i = 0; i < 30; i++) {
        expect(_moving(tester), isTrue);
        await tester.pump(const Duration(milliseconds: 100));
      }
      await closeNekomimi(tester);
    });

    testWidgets('not under another page', (tester) async {
      final luck = SetLuck();
      await pumpNekomimi(tester, NekomimiPage(size: phoneUp, luck: luck));
      await pumpFor(tester, const Duration(seconds: 7));
      await tester.pumpWidget(
        NekomimiPage(size: phoneUp, luck: luck, shown: false),
      );
      await pumpFor(tester, const Duration(minutes: 3));
      expect(_light(tester), 1);
      expect(_moving(tester), isFalse);
      await tester.pumpWidget(NekomimiPage(size: phoneUp, luck: luck));
      await pumpFor(tester, const Duration(seconds: 70));
      expect(_light(tester), lessThan(1));
      await closeNekomimi(tester);
    });

    testWidgets('not while a screen reader is on', (tester) async {
      await pumpNekomimi(
        tester,
        NekomimiPage(size: phoneUp, luck: SetLuck(), reader: true),
      );
      await pumpFor(tester, const Duration(minutes: 3));
      expect(_light(tester), 1);
      await closeNekomimi(tester);
    });

    testWidgets('a touch in the scene brings the page back at once', (
      tester,
    ) async {
      var donated = 0;
      var pressed = 0;
      await _untilScene(
        tester,
        NekomimiPage(
          size: phoneUp,
          luck: SetLuck(),
          onDonate: () => donated++,
          onLeaf: () => pressed++,
        ),
      );
      // what is out takes no taps, but the tap is heard
      await tester.tapAt(const Offset(30, 300));
      await tester.pump();
      expect(pressed, 0);
      await pumpFor(tester, const Duration(milliseconds: 500));
      expect(_light(tester), 1);
      await tester.tapAt(const Offset(30, 300));
      expect(pressed, 1);
      expect(donated, 0);
      await closeNekomimi(tester);
    });

    testWidgets('the key can be pressed in the scene', (tester) async {
      var donated = 0;
      await _untilScene(
        tester,
        NekomimiPage(size: phoneUp, luck: SetLuck(), onDonate: () => donated++),
      );
      await tester.tap(find.byKey(NekomimiPage.donateKey));
      expect(donated, 1);
      await pumpFor(tester, const Duration(milliseconds: 500));
      expect(_light(tester), 1);
      await closeNekomimi(tester);
    });

    testWidgets('a mouse that only moves does not cut the scene', (
      tester,
    ) async {
      await _untilScene(tester, NekomimiPage(size: pcWindow, luck: SetLuck()));
      final mouse = await hoverMouse(tester);
      await mouse.moveTo(const Offset(500, 300));
      await pumpFor(tester, _second);
      expect(_light(tester), 0);
      await closeNekomimi(tester);
    });

    testWidgets('a new window size cuts the scene', (tester) async {
      final luck = SetLuck();
      await _untilScene(tester, NekomimiPage(size: pcWindow, luck: luck));
      tester.view.physicalSize = const Size(960, 600);
      await tester.pumpWidget(
        NekomimiPage(size: const Size(960, 600), luck: luck),
      );
      await pumpFor(tester, _second);
      expect(_light(tester), 1);
      await closeNekomimi(tester);
    });

    testWidgets('no scene while the key is scrolled away', (tester) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await pumpNekomimi(
        tester,
        NekomimiPage(
          size: const Size(960, 600),
          luck: SetLuck(),
          scroll: scroll,
        ),
      );
      scroll.jumpTo(scroll.position.maxScrollExtent);
      await pumpFor(tester, const Duration(minutes: 3));
      expect(_light(tester), 1);
      await closeNekomimi(tester);
    });
  });

  testWidgets('a press on his head pokes him and not the key', (tester) async {
    var donated = 0;
    await pumpNekomimi(
      tester,
      NekomimiPage(size: phoneUp, luck: SetLuck(), onDonate: () => donated++),
    );
    await pumpFor(tester, const Duration(seconds: 3));
    // a poke is over by then, a spin is not
    Future<bool> pressAndWait() async {
      await tester.tapAt(_head(tester));
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isTrue);
      await pumpFor(tester, const Duration(milliseconds: 2400));
      return _moving(tester);
    }

    expect(await pressAndWait(), isFalse);
    expect(await pressAndWait(), isFalse);
    expect(await pressAndWait(), isTrue);
    expect(donated, 0);
    await tester.tap(find.byKey(NekomimiPage.donateKey));
    expect(donated, 1);
    await closeNekomimi(tester);
  });

  testWidgets('his eyes go to the mouse and back', (tester) async {
    final page = GlobalKey();
    Future<Uint8List> look() async {
      final image = await captureImage(page.currentContext! as Element);
      final bytes = await tester.runAsync(image.toByteData);
      image.dispose();
      return bytes!.buffer.asUint8List();
    }

    setWindow(tester, pcWindow);
    await tester.pumpWidget(
      RepaintBoundary(
        key: page,
        child: NekomimiPage(size: pcWindow, luck: SetLuck()),
      ),
    );
    await pumpFor(tester, const Duration(milliseconds: 4000));
    final ahead = await look();
    final mouse = await hoverMouse(tester);
    await mouse.moveTo(const Offset(900, 200));
    await pumpFor(tester, const Duration(milliseconds: 400));
    expect(await look(), isNot(ahead));
    expect(_moving(tester), isFalse);
    await pumpFor(tester, const Duration(milliseconds: 1700));
    expect(await look(), ahead);
    await closeNekomimi(tester);
  });

  testWidgets('with reduced motion he only smiles', (tester) async {
    await pumpNekomimi(
      tester,
      NekomimiPage(size: phoneUp, luck: SetLuck(), calm: true),
    );
    await tester.tapAt(_head(tester));
    await tester.pump();
    for (var i = 0; i < 90; i++) {
      await tester.pump(_second);
      expect(tester.binding.hasScheduledFrame, isFalse);
    }
    expect(_light(tester), 1);
    // no timer is left either, or the test would fail here with the page up
  });

  testWidgets('a screen reader hears the page and not him', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpNekomimi(
      tester,
      NekomimiPage(size: phoneUp, luck: SetLuck(), onDonate: () {}),
    );
    await pumpFor(tester, const Duration(seconds: 70));
    expect(_light(tester), 0);
    final heard = [
      for (final node in tester.semantics.simulatedAccessibilityTraversal())
        node.label,
    ];
    expect(heard, [
      NekomimiPage.words,
      'Donate',
      'ko-fi.com/ashenvii_michealwarren',
    ]);
    expect(
      tester
          .getSemantics(find.byKey(NekomimiPage.donateKey))
          .getSemanticsData()
          .hasAction(SemanticsAction.tap),
      isTrue,
    );
    await closeNekomimi(tester);
    semantics.dispose();
  });

  testWidgets('without a stage the parts are only what they hold', (
    tester,
  ) async {
    late double room;
    await pumpWidget(
      tester,
      Builder(
        builder: (context) {
          room = NekomimiOnKey.getRoom(context);
          return Column(
            children: [
              const StageLeaves(child: Text('words')),
              NekomimiOnKey(builder: (_, tapped) => Text('$tapped')),
            ],
          );
        },
      ),
    );
    expect(room, 0);
    expect(find.text('words'), findsOne);
    expect(find.text('false'), findsOne);
    expect(find.byType(FadeTransition), findsNothing);
  });

  group('goodbye', () {
    Future<void> wave(
      WidgetTester tester, {
      required VoidCallback onGone,
      VoidCallback? onUnder,
      bool calm = false,
    }) => pumpWidget(
      tester,
      MediaQuery(
        data: MediaQueryData(disableAnimations: calm),
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: onUnder,
                child: const ColoredBox(color: Color(0xFF000000)),
              ),
            ),
            Positioned.fill(child: NekomimiGoodbye(onGone: onGone)),
          ],
        ),
      ),
    );

    testWidgets('he waves for two and a half seconds and is gone once', (
      tester,
    ) async {
      var gone = 0;
      var under = 0;
      await wave(tester, onGone: () => gone++, onUnder: () => under++);
      await pumpFor(tester, const Duration(milliseconds: 2400));
      expect(gone, 0);
      final page = tester.getRect(find.byType(NekomimiGoodbye));
      await tester.tapAt(page.bottomRight - const Offset(90, 40));
      expect(under, 1);
      await pumpFor(tester, const Duration(milliseconds: 200));
      expect(gone, 1);
      await pumpFor(tester, const Duration(seconds: 5));
      expect(gone, 1);
    });

    testWidgets('with reduced motion he is gone at once', (tester) async {
      var gone = 0;
      await wave(tester, onGone: () => gone++, calm: true);
      expect(gone, 1);
      expect(_moving(tester), isFalse);
    });

    testWidgets('the page can go while he waves', (tester) async {
      await wave(tester, onGone: () => fail('nobody is there'));
      await pumpFor(tester, _second);
      await closeNekomimi(tester);
      await pumpFor(tester, const Duration(seconds: 3));
    });
  });
}

const _longActs = [NekomimiAct.dark, NekomimiAct.pile, NekomimiAct.huge];
