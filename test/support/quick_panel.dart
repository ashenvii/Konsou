import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/entry_overrides.dart';
import 'package:konsou/components/typed_count.dart';
import 'package:konsou/design/timings.dart';

/// Lets real time and frames take turns, [rounds] times, so work on real
/// database files can finish.
Future<void> realTime(WidgetTester tester, {int rounds = 30}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
  }
}

/// Right clicks the text [name] and lets the panel it opens spring in.
Future<void> rightClick(WidgetTester tester, String name) async {
  final mouse = await tester.startGesture(
    tester.getCenter(find.text(name)),
    kind: PointerDeviceKind.mouse,
    buttons: kSecondaryMouseButton,
  );
  await mouse.up();
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

/// Presses One episode more three times in an open quick panel, then checks
/// the count reads 3 while typed and still 3 once saved and let go.
Future<void> checkEpisodesKept(
  WidgetTester tester,
  ProviderContainer container,
) async {
  for (var i = 0; i < 3; i++) {
    await tester.tap(find.bySemanticsLabel('One episode more'));
    // the first press reads the entry from the file
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
  }
  String? shown() =>
      tester.widget<TypedCount>(find.byType(TypedCount)).count.done;
  expect(shown(), '3');
  // the presses rest, are saved, and the patch over them is let go
  await tester.pump(Timings.episodeSettle);
  await realTime(tester);
  expect(container.read(entryOverridesProvider), isEmpty);
  expect(shown(), '3');
}
