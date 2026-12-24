import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/shell/bar_key.dart';
import 'package:konsou/shell/sync_cloud.dart';

import '../support/pump_widget.dart';

void main() {
  var presses = 0;
  setUp(() => presses = 0);

  // changes in place, as the title bar does
  late ValueNotifier<SyncCue> cueNow;
  setUp(() => cueNow = ValueNotifier(SyncCue.synced));
  tearDown(() => cueNow.dispose());

  Future<void> show(
    WidgetTester tester,
    SyncCue cue, {
    bool lessMotion = false,
  }) async {
    cueNow.value = cue;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData(
            size: const Size(800, 600),
            disableAnimations: lessMotion,
          ),
          child: overlayAtTopLeft(
            ValueListenableBuilder(
              valueListenable: cueNow,
              builder: (_, cue, _) => SyncCloud(
                cue: cue,
                label: 'State ${cue.name}',
                onPressed: () => presses++,
              ),
            ),
          ),
        ),
      ),
    );
  }

  bool moving(WidgetTester tester) => tester.binding.transientCallbackCount > 0;

  testWidgets('the arrows turn until the sync is over, then finish the turn', (
    tester,
  ) async {
    await show(tester, SyncCue.syncing);
    await tester.pump(const Duration(seconds: 20));
    expect(moving(tester), isTrue);
    await show(tester, SyncCue.synced);
    expect(moving(tester), isTrue);
    await tester.pump();
    await tester.pump(Tokens.cloudTurn);
    await tester.pump();
    expect(moving(tester), isFalse);
  });

  testWidgets('a lost connection breathes three times and rests', (
    tester,
  ) async {
    await show(tester, SyncCue.lost);
    await tester.pump(Tokens.lampPulse * 2.5);
    expect(moving(tester), isTrue);
    await tester.pump(Tokens.lampPulse);
    await tester.pump();
    expect(moving(tester), isFalse);
  });

  testWidgets('at rest, or with less motion, nothing moves', (tester) async {
    for (final cue in [SyncCue.synced, SyncCue.stopped, SyncCue.off]) {
      await show(tester, cue);
      await tester.pump(Tokens.cloudTurn);
      await tester.pump();
      expect(moving(tester), isFalse, reason: cue.name);
    }
    for (final cue in SyncCue.values) {
      await show(tester, cue, lessMotion: true);
      await tester.pump();
      expect(moving(tester), isFalse, reason: cue.name);
    }
  });

  testWidgets('it is one named button of one size in every state', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final sizes = <Size>{};
    for (final cue in SyncCue.values) {
      await show(tester, cue, lessMotion: true);
      sizes.add(tester.getSize(find.byType(SyncCloud)));
      expect(
        tester.getSemantics(find.bySemanticsLabel('State ${cue.name}')),
        isSemantics(isButton: true, hasTapAction: true),
      );
    }
    expect(sizes, hasLength(1));
    semantics.dispose();
  });

  testWidgets('Tab onto it says the state, and Enter presses it', (
    tester,
  ) async {
    await tester.pumpWidget(
      WidgetsApp(
        color: Tokens.ground,
        builder: (_, _) => overlayAtTopLeft(
          SyncCloud(
            cue: SyncCue.off,
            label: 'Words',
            onPressed: () => presses++,
          ),
        ),
      ),
    );
    await tester.sendKeyDownEvent(LogicalKeyboardKey.tab);
    focusAround(tester, find.byType(BarKey));
    await tester.pump();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.tab);
    await tester.pump(Tokens.tipDelay);
    await tester.pump();
    expect(find.text('Words'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(presses, 1);
  });
}
