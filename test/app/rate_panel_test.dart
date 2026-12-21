import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/rate_panel.dart';
import 'package:konsou/app/toast_words.dart';
import 'package:konsou/components/anchored_grow.dart';
import 'package:konsou/components/app_popover.dart';
import 'package:konsou/components/popover_placement.dart';
import 'package:konsou/components/text_action.dart';

import '../support/library_screen_app.dart';

// the row's score changes under the closing panel, as the real edit does
class _Rates extends FakeEdits {
  _Rates(this.onRate);

  final ValueChanged<int?> onRate;

  @override
  Future<void> rate(
    String entryId,
    int? score, {
    bool quietFailure = false,
  }) async => onRate(score);
}

void main() {
  final score = ValueNotifier<int?>(null);

  // the anchor stands where the panel fits on its right only without Clear
  Future<void> pumpRater(WidgetTester tester, double anchorRight) async {
    tester.view.physicalSize = const Size(900, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          entryActionsProvider.overrideWith(
            (ref) => _Rates((value) => score.value = value),
          ),
        ],
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(size: Size(900, 400)),
            child: TapRegionSurface(
              child: Overlay(
                key: UniqueKey(),
                initialEntries: [
                  OverlayEntry(
                    builder: (context) => Stack(
                      children: [
                        Positioned(
                          left: anchorRight - 100,
                          top: 100,
                          child: AppPopover(
                            place: placeSubmenu,
                            builder: (context, handle) => GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: handle.open,
                              child: const SizedBox(width: 100, height: 40),
                            ),
                            popoverBuilder: (context, handle) =>
                                ValueListenableBuilder(
                                  valueListenable: score,
                                  builder: (context, value, _) => RatePanel(
                                    entryId: 'a',
                                    score: value,
                                    onPicked: handle.close,
                                  ),
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> settle(WidgetTester tester) async {
    for (var frame = 0; frame < 60; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<void> open(WidgetTester tester) async {
    await tester.tapAt(tester.getCenter(find.byType(GestureDetector).first));
    await settle(tester);
  }

  // where the panel is laid out, without the scale it closes with
  Offset placed(WidgetTester tester) {
    final grow = tester.renderObject<RenderAnchoredGrow>(
      find.ancestor(
        of: find.byType(RatePanel),
        matching: find.byType(AnchoredGrow),
      ),
    );
    return (grow.child!.parentData! as BoxParentData).offset;
  }

  // the anchor's right edge for which only the wider panel has to flip
  Future<double> measureEdge(WidgetTester tester) async {
    score.value = 7;
    await pumpRater(tester, 200);
    await open(tester);
    return 900 - tester.getSize(find.byType(RatePanel)).width + 20;
  }

  Future<void> expectStill(WidgetTester tester, Finder press) async {
    final before = placed(tester);
    await tester.tap(press);
    for (var frame = 0; frame < 30; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (find.byType(RatePanel).evaluate().isEmpty) break;
      expect(placed(tester), before);
    }
    await settle(tester);
    expect(find.byType(RatePanel), findsNothing);
  }

  testWidgets('clearing a score closes the stars where they are', (
    tester,
  ) async {
    final edge = await measureEdge(tester);
    await pumpRater(tester, edge);
    await open(tester);
    await expectStill(tester, find.byType(TextAction));
  });

  testWidgets('a first score closes the stars where they are', (tester) async {
    final edge = await measureEdge(tester);
    score.value = null;
    await pumpRater(tester, edge);
    await open(tester);
    await expectStill(tester, find.bySemanticsLabel(formatRateStarLabel(7)));
  });

  testWidgets('Clear is there again the next time', (tester) async {
    score.value = null;
    await pumpRater(tester, 200);
    await open(tester);
    expect(find.byType(TextAction), findsNothing);
    await tester.tap(find.bySemanticsLabel(formatRateStarLabel(7)));
    await tester.pump(const Duration(milliseconds: 16));
    // opened again while the last one is still fading
    await open(tester);
    expect(find.byType(TextAction), findsOneWidget);
  });
}
