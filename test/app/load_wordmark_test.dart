import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/load_progress.dart';
import 'package:konsou/app/load_wordmark.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/shell/maximize_button_link.dart';
import 'package:konsou/shell/title_bar.dart';

import '../support/pump_widget.dart';
import '../support/render_png.dart' show loadAppFonts;

const _details = LoadProgress(
  job: LoadJob.details,
  details: (done: 1240, total: 6499),
  covers: (done: 0, total: 6000),
);

void main() {
  late StreamController<LoadProgress> updates;

  setUp(() => updates = StreamController<LoadProgress>.broadcast());
  tearDown(() => updates.close());

  Future<void> show(
    WidgetTester tester, {
    LoadProgress start = const LoadProgress(),
  }) => tester.pumpWidget(
    WidgetsApp(
      color: Tokens.ground,
      builder: (context, _) => overlayAtTopLeft(
        LoadWordmark(progress: start, updates: updates.stream),
      ),
    ),
  );

  Future<void> send(WidgetTester tester, LoadProgress progress) async {
    updates.add(progress);
    await tester.pump();
    await tester.pump();
    await tester.pump(Tokens.motionFlap * 2);
    await tester.pump();
  }

  bool countShown() => find.text('%').evaluate().isNotEmpty;
  bool wordShown() => find.text('Konsou').evaluate().isNotEmpty;

  testWidgets('at rest it is the wordmark', (tester) async {
    await show(tester);
    expect(wordShown(), isTrue);
    expect(countShown(), isFalse);
  });

  testWidgets('it takes turns with the count while it loads', (tester) async {
    await show(tester);
    await send(tester, _details);
    expect(countShown(), isTrue);
    expect(wordShown(), isFalse);

    await tester.pump(Tokens.countTurn);
    await tester.pump();
    await tester.pump(Tokens.motionFlap * 2);
    await tester.pump();
    expect(wordShown(), isTrue);
    expect(countShown(), isFalse);

    await tester.pump(Tokens.wordmarkTurn);
    await tester.pump();
    await tester.pump(Tokens.motionFlap * 2);
    await tester.pump();
    expect(countShown(), isTrue);
  });

  testWidgets('when it is all in it says so, then rests on Konsou', (
    tester,
  ) async {
    await show(tester);
    await send(tester, _details);
    await send(tester, const LoadProgress(finished: true));
    expect(find.text('Loaded'), findsOneWidget);

    await tester.pump(Tokens.allLoadedHold);
    await tester.pump();
    await tester.pump(Tokens.motionFlap * 2);
    await tester.pump();
    expect(wordShown(), isTrue);
    await tester.pump(Tokens.countTurn * 3);
    expect(countShown(), isFalse);
  });

  testWidgets('waiting on MAL shows a pause mark beside the count', (
    tester,
  ) async {
    await show(tester);
    await send(
      tester,
      const LoadProgress(
        job: LoadJob.details,
        waiting: true,
        details: (done: 1240, total: 6499),
      ),
    );
    expect(find.text('‖ '), findsOneWidget);
  });

  testWidgets('the count is a percent, and 100 waits for the last title', (
    tester,
  ) async {
    await show(tester);
    await send(tester, _details);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('9'), findsOneWidget);
    await send(
      tester,
      const LoadProgress(
        job: LoadJob.details,
        details: (done: 6498, total: 6499),
      ),
    );
    expect(find.text('9'), findsNWidgets(2));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('nothing it says is wider than Konsou, so the cloud stays put', (
    tester,
  ) async {
    await loadAppFonts();
    await show(tester);
    double width() => tester.getSize(find.byType(LoadWordmark)).width;
    // and the gap before the cloud
    final konsou = width() + Tokens.space1;
    await send(
      tester,
      const LoadProgress(
        job: LoadJob.details,
        waiting: true,
        details: (done: 1, total: 1),
      ),
    );
    expect(width(), lessThanOrEqualTo(konsou));
    await send(tester, const LoadProgress(finished: true));
    expect(find.text('Loaded'), findsOneWidget);
    expect(width(), lessThanOrEqualTo(konsou));
    await tester.pump(Tokens.allLoadedHold);
  });

  testWidgets('a click while it loads lists each job', (tester) async {
    await show(tester, start: _details);
    await tester.pump();
    await tester.pump(Tokens.motionFlap * 2);
    await tester.pump();
    await tester.tap(find.byType(LoadWordmark));
    await tester.pump();
    await tester.pump(Tokens.motionOpen);
    expect(find.text('Loading your library'), findsOneWidget);
    expect(find.text('Loading details: 1,240 of 6,499.'), findsOneWidget);
    // the turns keep going, so stop them before the test ends
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('with reduced motion the faces change in place', (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Overlay(
            initialEntries: [
              OverlayEntry(
                builder: (context) => LoadWordmark(
                  progress: const LoadProgress(),
                  updates: updates.stream,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    updates.add(_details);
    await tester.pump();
    await tester.pump();
    expect(countShown(), isTrue);
    expect(wordShown(), isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('in the title bar its list opens on the click, with no wait for '
      'a second one', (tester) async {
    await pumpInOverlay(
      tester,
      TitleBar(
        maximized: false,
        maximizeButton: MaximizeButtonState.none,
        onMinimize: () {},
        onToggleMaximize: () {},
        onClose: () {},
        onSupport: () {},
        wordmark: LoadWordmark(progress: _details, updates: updates.stream),
      ),
    );
    await tester.pump(Tokens.motionFlap * 2);
    await tester.tap(find.text('%').first);
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.text('Loading your library'), findsOneWidget);
  });
}
