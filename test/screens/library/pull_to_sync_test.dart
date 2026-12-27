import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/sync_account.dart';
import 'package:konsou/gallery/library_rows_section.dart';
import 'package:konsou/screens/library/library_grid_card.dart';
import 'package:konsou/screens/library/pull_to_sync.dart';

import '../../support/phone_app.dart';
import '../../support/settings_app.dart';

/// Sync that goes on until [done].
class _SlowSync extends FakeSyncAccount {
  _SlowSync(super.shown, super.calls);

  final done = Completer<void>();

  @override
  Future<void> syncNow() {
    super.syncNow();
    return done.future;
  }
}

void main() {
  late List<String> calls;
  late _SlowSync sync;

  Future<void> pump(
    WidgetTester tester, {
    SyncPhase phase = SyncPhase.synced,
    bool touch = true,
  }) async {
    calls = [];
    sync = _SlowSync((status: SyncStatus(phase), signingIn: false), calls);
    await pumpPhoneApp(
      tester,
      size: const Size(360, 780),
      rows: sampleRows,
      saved: const {'library.layout': 'grid'},
      touch: touch,
      account: (_) => sync,
    );
  }

  double cardTop(WidgetTester tester) =>
      tester.getTopLeft(find.byType(LibraryGridCard).first).dy;

  Future<TestGesture> pull(WidgetTester tester, double by) async {
    final finger = await tester.startGesture(const Offset(180, 400));
    for (var moved = 0.0; moved < by; moved += 20) {
      await finger.moveBy(const Offset(0, 20));
      await tester.pump(const Duration(milliseconds: 16));
    }
    return finger;
  }

  // the title bar and the lamp go on moving, so nothing ever settles
  Future<void> comeToRest(WidgetTester tester) async {
    for (var i = 0; i < 90; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  testWidgets('a long pull syncs once the finger lets go', (tester) async {
    await pump(tester);
    final rest = cardTop(tester);
    final finger = await pull(tester, 400);
    expect(find.text('Let go to sync'), findsOneWidget);
    expect(calls, isEmpty);

    await finger.up();
    await comeToRest(tester);
    expect(calls, ['sync']);
    expect(find.text('Syncing with Google Drive'), findsOneWidget);
    // the rows stay under it, and go back when it is done
    expect(cardTop(tester), greaterThan(rest + 40));
    sync.done.complete();
    await comeToRest(tester);
    expect(find.byType(PullToSync), findsOneWidget);
    expect(find.text('Syncing with Google Drive'), findsNothing);
    expect(cardTop(tester), rest);
  });

  testWidgets('a pull taken back does nothing', (tester) async {
    await pump(tester);
    final finger = await pull(tester, 400);
    for (var i = 0; i < 20; i++) {
      await finger.moveBy(const Offset(0, -20));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await finger.up();
    await comeToRest(tester);
    expect(calls, isEmpty);
  });

  testWidgets('a short one says what it is for', (tester) async {
    await pump(tester);
    final finger = await pull(tester, 80);
    expect(find.text('Pull down to sync'), findsOneWidget);
    await finger.up();
    await comeToRest(tester);
    expect(calls, isEmpty);
  });

  testWidgets('not when signed out', (tester) async {
    await pump(tester, phase: SyncPhase.off);
    final finger = await pull(tester, 400);
    expect(find.textContaining('sync'), findsNothing);
    await finger.up();
    await comeToRest(tester);
    expect(calls, isEmpty);
  });
}
