import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/screens/support/nekomimi_acts.dart';
import 'package:konsou/screens/support/nekomimi_goodbye.dart';

import 'support/nekomimi_page.dart';
import 'support/render_png.dart';

/// Draws the key moments of everything the Nekomimi does, on a phone upright,
/// on its side and on the PC's page: milliseconds after the act begins.
const _moments = {
  NekomimiAct.dot: [2300, 4400, 5700, 6000, 8200],
  NekomimiAct.pop: [1450, 2900, 4600, 6300, 8300],
  NekomimiAct.bounce: [200, 1050, 1750, 2300],
  NekomimiAct.spin: [600, 1650, 1800, 3600, 5000],
  NekomimiAct.pat: [400, 620, 720, 1900],
  NekomimiAct.look: [500, 1300, 1900],
  NekomimiAct.tilt: [900, 2500],
  NekomimiAct.doze: [800, 2600, 3300],
  NekomimiAct.hide: [1200, 2500],
  NekomimiAct.wink: [560],
  NekomimiAct.stare: [1200, 1790],
  NekomimiAct.poke: [120, 300, 1200],
  NekomimiAct.dark: [1700, 6700, 7700, 9900, 11500],
  NekomimiAct.pile: [900, 2600, 4200, 6000, 8500, 9900, 11800],
  NekomimiAct.huge: [1300, 2600, 4200, 6400, 9000, 11200, 14500],
};

void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];
  final only = Platform.environment['KONSOU_ACT'];

  for (final (name, size) in const [
    ('up', phoneUp),
    ('side', phoneSide),
    ('pc', pcWindow),
    ('small', Size(320, 568)),
    ('least', Size(960, 600)),
    ('large', Size(2560, 1440)),
  ]) {
    for (final MapEntry(key: act, value: moments) in _moments.entries) {
      testWidgets('render ${act.name}, $name', (tester) async {
        final key = await pumpShot(
          tester,
          size,
          NekomimiPage(
            size: size,
            luck: SetLuck(first: act),
          ),
        );
        await tester.pump();
        await pumpFor(tester, untilFirstAct);
        var at = 0;
        for (final moment in moments) {
          await pumpFor(tester, Duration(milliseconds: moment - at));
          at = moment;
          await capturePng(
            tester,
            key,
            '$folder/${act.name}_${name}_${'$moment'.padLeft(5, '0')}.png',
          );
        }
        await closeNekomimi(tester);
      }, skip: folder == null || (only != null && !only.contains(act.name)));
    }
  }

  testWidgets('render him opening the page and waving goodbye', (tester) async {
    final key = await pumpShot(
      tester,
      phoneUp,
      NekomimiPage(size: phoneUp, luck: SetLuck()),
    );
    await tester.pump();
    var at = 0;
    for (final moment in [1500, 1750, 2500, 3500]) {
      await pumpFor(tester, Duration(milliseconds: moment - at));
      at = moment;
      await capturePng(tester, key, '$folder/open_up_$moment.png');
    }
    await tester.pumpWidget(
      shotFrame(
        key,
        MediaQuery(
          data: const MediaQueryData(size: phoneUp),
          child: ColoredBox(
            color: Tokens.surface,
            child: NekomimiGoodbye(onGone: () {}),
          ),
        ),
      ),
    );
    at = 0;
    for (final moment in [200, 600, 900, 2300]) {
      await pumpFor(tester, Duration(milliseconds: moment - at));
      at = moment;
      await capturePng(tester, key, '$folder/bye_$moment.png');
    }
    await closeNekomimi(tester);
  }, skip: folder == null);
}
