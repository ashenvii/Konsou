import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/find_field.dart';
import 'package:konsou/components/panel_group.dart';
import 'package:konsou/components/range_slider.dart';
import 'package:konsou/components/slider_track.dart';
import 'package:konsou/components/step_slider.dart';
import 'package:konsou/components/tap_room.dart';
import 'package:konsou/components/touch_target.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/library/library_filter.dart';
import 'package:konsou/screens/library/filter_range.dart';

import '../support/pump_widget.dart';

void main() {
  tearDown(() => TouchTarget.debugForce = null);

  // how far over and under the middle of a control a finger still hits it
  const reach = Tokens.touchTarget / 2 - 1;

  Future<int> pumpSlider(WidgetTester tester, double dy) async {
    var index = 0;
    await pumpWidget(
      tester,
      SizedBox(
        width: 200,
        height: 100,
        child: Center(
          child: StepSlider(
            label: 'Across',
            stops: const ['2', '3', '4'],
            index: 0,
            onChanged: (stop) => index = stop,
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(StepSlider)).height, SliderTrack.height);
    final box = tester.getRect(find.byType(StepSlider));
    await tester.tapAt(Offset(box.right - 4, box.center.dy + dy));
    return index;
  }

  testWidgets('a finger hits a slider over 48, a mouse over what is drawn', (
    tester,
  ) async {
    TouchTarget.debugForce = true;
    expect(await pumpSlider(tester, -reach), 2);
    expect(await pumpSlider(tester, reach), 2);
    expect(await pumpSlider(tester, reach + 2), 0);
    TouchTarget.debugForce = false;
    expect(await pumpSlider(tester, reach), 0);
  });

  testWidgets(
    'a finger that rests on a slider and then scrolls moves nothing',
    (tester) async {
      TouchTarget.debugForce = true;
      var picked = 0;
      await pumpWidget(
        tester,
        SizedBox(
          width: 226,
          height: 200,
          child: ListView(
            children: [
              const SizedBox(height: 100),
              StepSlider(
                label: 'Across',
                stops: const ['2', '3', '4'],
                index: 0,
                onChanged: (_) => picked++,
              ),
              RangeStepSlider(
                stops: 11,
                from: 0,
                to: 10,
                onChanged: (_, _) => picked++,
              ),
              const SizedBox(height: 400),
            ],
          ),
        ),
      );
      for (final slider in [StepSlider, RangeStepSlider]) {
        final finger = await tester.startGesture(
          tester.getCenter(find.byType(slider)),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await finger.moveBy(const Offset(0, -30));
        await finger.moveBy(const Offset(0, -30));
        await finger.up();
        await tester.pumpAndSettle();
      }
      expect(picked, 0);
    },
  );

  testWidgets('in a filter the room is found past the boxes round the slider', (
    tester,
  ) async {
    TouchTarget.debugForce = true;
    final ranges = <FilterRange>[];
    var under = 0;
    await pumpWidget(
      tester,
      MediaQuery(
        data: const MediaQueryData(),
        child: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PanelGroup(
                title: 'Year',
                child: FilterRangeControl(
                  field: FilterField.year,
                  range: const FilterRange(),
                  reach: (min: 1960, max: 2026),
                  onChanged: ranges.add,
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => under++,
                child: const SizedBox(height: 40, width: 360),
              ),
            ],
          ),
        ),
      ),
    );
    final track = tester.getRect(find.byType(RangeStepSlider));
    for (final dy in [-reach, reach]) {
      await tester.tapAt(track.center.translate(-20, dy));
      await tester.pump(const Duration(seconds: 1));
    }
    expect(ranges, hasLength(2));
    // beside the slider only its own field takes a tap
    final from = tester.getRect(find.byType(EditableText).first);
    await tester.tapAt(Offset(from.center.dx, track.center.dy + reach));
    expect(tester.testTextInput.isVisible, isFalse);
    // as it was: the group is as tall, and what is under it takes its own taps
    expect(under, 0);
    await tester.tapAt(
      tester.getTopLeft(find.byType(PanelGroup)) +
          Offset(150, tester.getSize(find.byType(PanelGroup)).height + 1),
    );
    expect(under, 1);
  });

  testWidgets("a finger just under a field hits its clear key", (tester) async {
    TouchTarget.debugForce = true;
    final typed = <String>[];
    Future<void> pump() => pumpInOverlay(
      tester,
      Padding(
        padding: const EdgeInsets.all(20),
        child: FindField(
          initial: 'fate',
          hint: 'Find',
          onChanged: typed.add,
          onClose: () {},
        ),
      ),
    );
    await pump();
    expect(
      tester.getSize(find.byType(FindField)).height,
      Tokens.touchKeyHeight,
    );
    final key = tester.getRect(find.bySemanticsLabel('Clear'));
    await tester.tapAt(Offset(key.center.dx, key.center.dy + reach));
    expect(typed, ['']);
  });

  testWidgets('a box with no control at that place lets the tap by', (
    tester,
  ) async {
    TouchTarget.debugForce = true;
    var behind = 0;
    await pumpWidget(
      tester,
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => behind++,
        child: const SizedBox(
          width: 100,
          height: 100,
          child: Center(
            child: TapRoom.around(child: SizedBox(width: 100, height: 20)),
          ),
        ),
      ),
    );
    await tester.tapAt(const Offset(50, 65));
    expect(behind, 1);
  });
}
