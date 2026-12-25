import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/screens/support/nekomimi_acts.dart';
import 'package:konsou/screens/support/shuffle_bag.dart';

void main() {
  List<int> drawRound(ShuffleBag<int> bag, int size) => [
    for (var i = 0; i < size; i++) bag.draw(),
  ];

  test('a round has every item once', () {
    final bag = ShuffleBag([1, 2, 3, 4, 5], random: Random(3));
    for (var round = 0; round < 50; round++) {
      expect(drawRound(bag, 5)..sort(), [1, 2, 3, 4, 5]);
    }
  });

  test('no item comes twice in a row, also not from round to round', () {
    for (var seed = 0; seed < 100; seed++) {
      final bag = ShuffleBag([1, 2, 3], random: Random(seed));
      final drawn = drawRound(bag, 60);
      for (var i = 1; i < drawn.length; i++) {
        expect(drawn[i], isNot(drawn[i - 1]), reason: 'seed $seed, $drawn');
      }
    }
  });

  test('it can start with any item', () {
    final starts = {
      for (var seed = 0; seed < 60; seed++)
        ShuffleBag([1, 2, 3, 4], random: Random(seed)).draw(),
    };
    expect(starts, {1, 2, 3, 4});
  });

  test('an item that just played elsewhere waits, and still gets its turn', () {
    for (var seed = 0; seed < 100; seed++) {
      final bag = ShuffleBag([1, 2, 3, 4], random: Random(seed));
      for (var round = 0; round < 5; round++) {
        final first = bag.draw(not: 2);
        expect(first, isNot(2));
        expect([first, ...drawRound(bag, 3)]..sort(), [1, 2, 3, 4]);
      }
    }
  });

  test('the last item of a round waits too, and is not lost', () {
    for (var seed = 0; seed < 100; seed++) {
      final bag = ShuffleBag([1, 2, 3, 4], random: Random(seed));
      final last = 10 - drawRound(bag, 3).reduce((sum, item) => sum + item);
      final drawn = [bag.draw(not: last), ...drawRound(bag, 4)];
      expect(drawn.first, isNot(last));
      // the one that waited, and all of the next round
      expect(drawn..sort(), [1, 2, 3, 4, last]..sort());
    }
  });

  test('a bag of one gives that one', () {
    expect(drawRound(ShuffleBag([7]), 3), [7, 7, 7]);
  });

  test('his three sets are his own, each act once a round', () {
    final luck = NekomimiLuck(random: Random(1));
    Set<NekomimiAct> round(ShuffleBag<NekomimiAct> bag, int size) => {
      for (var i = 0; i < size; i++) bag.draw(),
    };
    expect(round(luck.opening, 5), {
      NekomimiAct.dot,
      NekomimiAct.pop,
      NekomimiAct.bounce,
      NekomimiAct.spin,
      NekomimiAct.pat,
    });
    expect(round(luck.long, 3), {
      NekomimiAct.dark,
      NekomimiAct.pile,
      NekomimiAct.huge,
    });
    expect(round(luck.between, 9), {
      NekomimiAct.look,
      NekomimiAct.tilt,
      NekomimiAct.doze,
      NekomimiAct.hide,
      NekomimiAct.wink,
      NekomimiAct.stare,
      NekomimiAct.pat,
      NekomimiAct.bounce,
      NekomimiAct.spin,
    });
  });
}
