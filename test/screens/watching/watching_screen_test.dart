import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/app/routes.dart' show buildTitlePath;
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/components/app_button.dart';
import 'package:konsou/components/star_rating.dart';
import 'package:konsou/components/status_chip.dart';
import 'package:konsou/screens/watching/watching_lead.dart';
import 'package:konsou/screens/watching/watching_row.dart';
import 'package:konsou/screens/watching/watching_screen.dart';
import 'package:konsou/shell/app_rail.dart';

import '../../support/library_rows.dart';
import '../../support/library_screen_app.dart';
import '../../support/phone_app.dart';
import '../../support/watching_rows.dart';

void main() {
  const wide = Size(1280, 800);
  const phone = Size(360, 780);

  // what the page reads, which [change] edits
  var shown = <LibraryRow>[];

  Future<(PhoneApp, FakeEdits)> open(
    WidgetTester tester,
    List<LibraryRow> rows, {
    Size size = wide,
    double textScale = 1,
  }) async {
    final edits = FakeEdits();
    shown = [...rows];
    final app = await pumpPhoneApp(
      tester,
      size: size,
      touch: size.shortestSide < 400,
      textScale: textScale,
      rows: shown,
      more: [entryActionsProvider.overrideWithValue(edits)],
    );
    app.router.go(watchingPath);
    await tester.pumpAndSettle();
    return (app, edits);
  }

  // the list with [change] made to [id]
  void change(
    PhoneApp app,
    String id,
    LibraryRow Function(LibraryRow row) change,
  ) {
    final at = shown.indexWhere((row) => row.entryId == id);
    shown[at] = change(shown[at]);
    app.container.invalidate(libraryRowsProvider);
  }

  testWidgets('it has the page of its name, with the newest episode leading', (
    tester,
  ) async {
    await open(tester, buildWatchingRows());
    expect(find.byType(WatchingScreen), findsOneWidget);
    final lead = tester.widget<WatchingLead>(find.byType(WatchingLead));
    expect(lead.title.row.name, 'The Apothecary Diaries');
    for (final text in [
      'Ready to watch',
      'Coming up',
      'Later',
      'All watched',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  testWidgets('the plus marks the next episode as watched', (tester) async {
    final (_, edits) = await open(tester, buildWatchingRows());
    await tester.tap(find.bySemanticsLabel('Watched episode 6'));
    await tester.tap(find.bySemanticsLabel('Watched episode 15'));
    expect(edits.calls, [
      'episode The Apothecary Diaries',
      'episode Vinland Saga',
    ]);
  });

  testWidgets('the keys of a title work on the one under the pointer', (
    tester,
  ) async {
    final (_, edits) = await open(tester, buildWatchingRows());
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
    expect(edits.calls, isEmpty);
    await mouse.moveTo(
      tester.getCenter(find.widgetWithText(WatchingRow, 'Vinland Saga')),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.numpadAdd);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
    expect(edits.calls, ['episode Vinland Saga', 'status Vinland Saga onHold']);
    await tester.pumpAndSettle();
  });

  testWidgets('a title keeps its place while the page is open', (tester) async {
    final (app, _) = await open(tester, buildWatchingRows());
    final row = find.widgetWithText(WatchingRow, 'Spy x Family');
    final before = tester.getRect(row);
    change(
      app,
      'Spy x Family',
      (row) => row.withProgress(EntryStatus.watching, 9, null),
    );
    await tester.pumpAndSettle();
    // up to date now: it waits where it stood
    expect(tester.getRect(row), before);
    expect(
      find.descendant(of: row, matching: find.byType(AppButton)),
      findsNothing,
    );
    app.router.go(libraryPath);
    await tester.pumpAndSettle();
    app.router.go(watchingPath);
    await tester.pumpAndSettle();
    expect(tester.getRect(row).left, greaterThan(before.left));
  });

  testWidgets('one that is finished says so in its place', (tester) async {
    final (app, _) = await open(tester, buildWatchingRows());
    change(
      app,
      'Vinland Saga',
      (row) => row.withProgress(EntryStatus.completed, 24, null),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.widgetWithText(WatchingRow, 'Vinland Saga'),
        matching: find.text('Completed'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('one with every episode watched can be completed', (
    tester,
  ) async {
    final (_, edits) = await open(tester, buildWatchingRows());
    await tester.scrollUntilVisible(
      find.bySemanticsLabel('Mark as Completed'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Mark as Completed'));
    expect(edits.calls, ['status Odd Taxi completed']);
  });

  testWidgets('a right click and a long press open the quick panel', (
    tester,
  ) async {
    await open(tester, buildWatchingRows());
    await tester.tap(find.text('Vinland Saga'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(find.text('Open details'), findsOneWidget);
  });

  testWidgets('side by side where there is room, else ready first', (
    tester,
  ) async {
    await open(tester, buildWatchingRows());
    expect(
      tester.getTopLeft(find.text('Coming up')).dy,
      tester.getTopLeft(find.text('Ready to watch')).dy,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await open(tester, buildWatchingRows(), size: phone);
    expect(find.text('Coming up'), findsNothing);
    await tester.scrollUntilVisible(find.text('Coming up'), 200);
    expect(find.text('Coming up'), findsOneWidget);
  });

  testWidgets('with nothing ready it says what is next', (tester) async {
    await open(tester, [
      buildAiringRow(
        'Dandadan',
        malId: 1,
        aired: 8,
        watched: 8,
        ago: const Duration(days: 6),
        episodes: 12,
      ),
    ]);
    expect(find.text('You are up to date'), findsOneWidget);
    expect(find.textContaining('Next is Dandadan, episode 9, in'), findsOne);
  });

  testWidgets('with nothing on the list it leads to Discover', (tester) async {
    final (app, _) = await open(tester, [
      buildRow('planned', status: EntryStatus.planned),
    ]);
    expect(find.text('Nothing on your Watching list'), findsOneWidget);
    await tester.tap(find.text('Find something in Discover'));
    await tester.pumpAndSettle();
    expect(app.router.state.uri.path, discoverPath);
  });

  testWidgets('a screen reader hears one line for each title', (tester) async {
    await open(tester, buildWatchingRows());
    expect(
      find.bySemanticsLabel('Spy x Family, 8 of 13 episodes, 1 behind'),
      findsOneWidget,
    );
    final row = tester.widgetList<WatchingRow>(find.byType(WatchingRow));
    expect(row, isNotEmpty);
  });

  testWidgets('it fits every size, with large text too', (tester) async {
    for (final size in const [
      Size(320, 568),
      Size(568, 320),
      phone,
      Size(500, 700),
      wide,
    ]) {
      for (final scale in [1.0, 2.0]) {
        await open(tester, buildWatchingRows(), size: size, textScale: scale);
        expect(tester.takeException(), isNull, reason: '$size at $scale');
        await tester.pumpWidget(const SizedBox.shrink());
      }
    }
  });

  group('one completed on a phone', () {
    const longPage = Size(360, 1500);

    Future<(PhoneApp, FakeEdits)> finish(
      WidgetTester tester,
      String id, {
      int? score,
      Size size = longPage,
    }) async {
      final opened = await open(tester, buildWatchingRows(), size: size);
      change(
        opened.$1,
        id,
        (row) => row.withProgress(EntryStatus.completed, row.episodes!, score),
      );
      await tester.pumpAndSettle();
      return opened;
    }

    for (final (name, type) in [
      ('The Apothecary Diaries', WatchingLead),
      ('Vinland Saga', WatchingRow),
      ('Odd Taxi', WatchingRow),
    ]) {
      testWidgets('$name is rated and taken back in its place', (tester) async {
        final (_, edits) = await finish(tester, name);
        final row = find.widgetWithText(type, name);
        Finder key(String label) =>
            find.descendant(of: row, matching: find.text(label));
        expect(
          find.descendant(of: row, matching: find.byType(StarRating)),
          findsNothing,
        );
        await tester.tap(key('Rate'));
        await tester.pumpAndSettle();
        final stars = find.descendant(
          of: row,
          matching: find.byType(StarRating),
        );
        // ten in one row
        expect(tester.getSize(stars).height, lessThan(60));
        await tester.tap(find.bySemanticsLabel('Rate 8'));
        await tester.pumpAndSettle();
        expect(stars, findsNothing);
        await tester.tap(key('Undo'));
        await tester.pumpAndSettle();
        expect(edits.calls, ['rate $name 8', 'undo finish $name']);
      });
    }

    testWidgets('says its score, and the count over it leaves it out', (
      tester,
    ) async {
      await finish(tester, 'Odd Taxi', score: 8);
      expect(find.textContaining('your score 8'), findsOneWidget);
      expect(find.text('Change'), findsOneWidget);
      expect(find.text('All watched'), findsOneWidget);
    });

    testWidgets('has no message over the page, until another page is on it', (
      tester,
    ) async {
      final (app, _) = await finish(tester, 'Vinland Saga');
      final host = app.container.read(toastHostProvider.notifier);
      ToastMessage message() =>
          ToastMessage('Completed', finishes: 'Vinland Saga');
      host.show(message());
      expect(app.container.read(toastHostProvider).shown, isNull);
      unawaited(app.router.push(buildTitlePath(7)));
      await tester.pumpAndSettle();
      host.show(message());
      expect(app.container.read(toastHostProvider).shown, isNotNull);
      app.router.pop();
      await tester.pumpAndSettle();
      host.show(message());
      expect(app.container.read(toastHostProvider).shown, isNull);
      app.router.go(libraryPath);
      await tester.pumpAndSettle();
      host.show(message());
      expect(app.container.read(toastHostProvider).shown, isNotNull);
      host.dismiss();
      await tester.pumpAndSettle();
    });

    testWidgets('on the PC keeps its place under All watched with its status', (
      tester,
    ) async {
      await finish(tester, 'Odd Taxi', size: wide);
      final row = find.widgetWithText(WatchingRow, 'Odd Taxi');
      expect(
        find.descendant(of: row, matching: find.byType(StatusChip)),
        findsOneWidget,
      );
      expect(find.text('Rate'), findsNothing);
    });
  });
}
