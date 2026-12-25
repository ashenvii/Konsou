import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/star_rating.dart';
import 'package:konsou/components/touch_target.dart';

import '../support/pump_widget.dart';
import '../support/semantics_tree.dart';

void main() {
  for (final value in [8, null]) {
    testWidgets('a screen reader hears which star is set, at $value', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpWidget(
        tester,
        StarRating(
          value: value,
          onChanged: (_) {},
          labelFor: (score) => 'Rate $score',
          clearLabel: 'Clear',
        ),
      );
      final stars = listNodes(tester)
          .where((node) => node.label.startsWith('Rate '));
      expect(stars, hasLength(StarRating.count));
      expect(
        [
          for (final star in stars)
            if (star.flagsCollection.isSelected == Tristate.isTrue) star.label,
        ],
        [if (value != null) 'Rate $value'],
      );
      handle.dispose();
    });
  }

  for (final (touch, says) in [(true, findsOneWidget), (false, findsNothing)]) {
    testWidgets('every star has its number under it: $touch', (tester) async {
      TouchTarget.debugForce = touch;
      addTearDown(() => TouchTarget.debugForce = null);
      final handle = tester.ensureSemantics();
      int? picked;
      await pumpWidget(
        tester,
        StarRating(
          value: null,
          onChanged: (score) => picked = score,
          labelFor: (score) => 'Rate $score',
          clearLabel: 'Clear',
        ),
      );
      // the hidden 10 that holds the PC's room for a number is not one
      for (var score = 1; score < StarRating.count; score++) {
        expect(find.text('$score'), says);
      }
      // the number is not read twice
      expect(find.bySemanticsLabel('Rate 7'), findsOneWidget);
      if (touch) {
        await tester.tap(find.text('7'));
        expect(picked, 7);
      }
      handle.dispose();
    });
  }
}
