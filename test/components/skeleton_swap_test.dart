import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/skeleton_swap.dart';
import 'package:konsou/design/tokens.dart';

import '../support/pump_widget.dart';

void main() {
  Widget swap({required bool loading}) => SkeletonSwap(
    loading: loading,
    skeleton: const Text('bars'),
    child: const Text('loaded'),
  );

  double opacityOf(WidgetTester tester, String text) {
    final fade = find.ancestor(
      of: find.text(text),
      matching: find.byType(FadeTransition),
    );
    return tester.widget<FadeTransition>(fade.first).opacity.value;
  }

  testWidgets('loaded from the start shows at once, with no fade', (
    tester,
  ) async {
    await pumpWidget(tester, swap(loading: false));
    expect(find.text('loaded'), findsOneWidget);
    expect(find.text('bars'), findsNothing);
    expect(opacityOf(tester, 'loaded'), 1);
  });

  testWidgets('loading then loaded fades one over the other, then the '
      'skeleton is gone', (tester) async {
    await pumpWidget(tester, swap(loading: true));
    expect(find.text('bars'), findsOneWidget);
    await pumpWidget(tester, swap(loading: false));
    await tester.pump(Tokens.motionFirstFade ~/ 2);
    expect(find.text('bars'), findsOneWidget);
    expect(opacityOf(tester, 'loaded'), inExclusiveRange(0, 1));
    await tester.pump(Tokens.motionFirstFade);
    expect(find.text('bars'), findsNothing);
    expect(opacityOf(tester, 'loaded'), 1);
  });
}
