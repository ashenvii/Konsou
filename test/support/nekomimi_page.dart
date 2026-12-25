import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/screens/support/nekomimi_acts.dart';
import 'package:konsou/screens/support/nekomimi_stage.dart';
import 'package:konsou/screens/support/shuffle_bag.dart';

import 'pump_widget.dart';

/// The windows the Support page has to hold on.
const phoneUp = Size(360, 780);
const phoneSide = Size(780, 360);
const pcWindow = Size(1280, 800);

/// How long after the page opens he starts his first act.
const untilFirstAct = Duration(milliseconds: 6360);

/// Luck with only [first] in its set for opening, [then] for now and then and
/// [long] for the long scenes.
class SetLuck implements NekomimiLuck {
  SetLuck({
    NekomimiAct first = NekomimiAct.pat,
    NekomimiAct then = NekomimiAct.look,
    NekomimiAct long = NekomimiAct.dark,
  }) : opening = ShuffleBag([first]),
       between = ShuffleBag([then]),
       long = ShuffleBag([long]);

  @override
  final Random random = Random(7);
  @override
  NekomimiAct? last;
  @override
  final ShuffleBag<NekomimiAct> opening;
  @override
  final ShuffleBag<NekomimiAct> between;
  @override
  final ShuffleBag<NekomimiAct> long;
}

/// A plain page in a window of [size], laid out as the Support page is: words
/// and a Donate key with the Nekomimi on it, and its address.
class NekomimiPage extends StatelessWidget {
  const NekomimiPage({
    super.key,
    required this.size,
    required this.luck,
    this.away = false,
    this.calm = false,
    this.reader = false,
    this.shown = true,
    this.scroll,
    this.onDonate,
    this.onLeaf,
  });

  final Size size;
  final NekomimiLuck luck;
  final bool away;
  final bool calm;
  final bool reader;
  final bool shown;
  final ScrollController? scroll;
  final VoidCallback? onDonate;
  final VoidCallback? onLeaf;

  static const donateKey = Key('donate');
  static const leaf = Key('leaf');
  static const words = 'Donating helps support the vision I have.';

  @override
  Widget build(BuildContext context) {
    final up = size.width < size.height;
    final side = size.height < 480;
    final frame = up
        ? const EdgeInsets.only(top: 44)
        : side
        ? const EdgeInsets.only(top: 24)
        : const EdgeInsets.only(left: 48, top: 44);
    return ProviderScope(
      overrides: [nekomimiLuckProvider.overrideWithValue(luck)],
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData(
            size: size,
            disableAnimations: calm,
            accessibleNavigation: reader,
          ),
          child: TickerMode(
            enabled: shown,
            child: ColoredBox(
              color: Tokens.shadow,
              child: Padding(
                padding: frame,
                child: NekomimiStage(
                  away: away,
                  child: ColoredBox(
                    color: Tokens.supportGround,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: StageLeaves(
                            child: GestureDetector(
                              key: leaf,
                              onTap: onLeaf,
                              child: const ColoredBox(color: Tokens.nightWood),
                            ),
                          ),
                        ),
                        Positioned(
                          left: up ? 20 : (side ? 40 : 72),
                          right: up ? 20 : null,
                          width: up ? null : (side ? 184 : 300),
                          bottom: up ? 120 : (side ? 40 : 160),
                          height: 300,
                          child: SingleChildScrollView(
                            controller: scroll,
                            reverse: true,
                            child: _column(side ? 48 : 52),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _column(double height) => Builder(
    builder: (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (scroll != null) const SizedBox(height: 400),
        const StageLeaves(child: Text(words)),
        SizedBox(height: NekomimiOnKey.getRoom(context)),
        // boxes of its own round the key, as a page has
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NekomimiOnKey(
              builder: (context, tapped) => GestureDetector(
                key: donateKey,
                onTap: onDonate,
                child: Container(
                  height: height,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: tapped ? Tokens.pop : Tokens.popFill,
                    borderRadius: Tokens.keyCorners,
                  ),
                  child: const Text('Donate'),
                ),
              ),
            ),
          ],
        ),
        const Text('ko-fi.com/ashenvii_michealwarren'),
      ],
    ),
  );
}

/// Pumps [time] in steps of [step], as a screen would.
Future<void> pumpFor(
  WidgetTester tester,
  Duration time, {
  Duration step = const Duration(milliseconds: 20),
}) async {
  for (var left = time; left > Duration.zero; left -= step) {
    await tester.pump(left < step ? left : step);
  }
}

/// Opens the page in a window of its size.
Future<void> pumpNekomimi(WidgetTester tester, NekomimiPage page) async {
  setWindow(tester, page.size);
  await tester.pumpWidget(page);
  await tester.pump();
}

/// Takes the page away, which has to leave nothing running.
Future<void> closeNekomimi(WidgetTester tester) =>
    tester.pumpWidget(const SizedBox.shrink());
