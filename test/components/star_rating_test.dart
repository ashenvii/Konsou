import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/star_rating.dart';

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
}
