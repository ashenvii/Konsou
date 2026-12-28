import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/settings_providers.dart';
import 'package:konsou/app/shortcuts.dart';
import 'package:konsou/app/sync_account.dart';
import 'package:konsou/app/sync_cloud_key.dart';
import 'package:konsou/shell/sync_cloud.dart';

import '../support/pump_widget.dart';

class _FakeAccount extends SyncAccount {
  _FakeAccount(this.status);

  final SyncStatus status;
  var syncs = 0;

  @override
  SyncAccountState? build() => (status: status, signingIn: false);

  @override
  Future<void> syncNow() async => syncs++;
}

void main() {
  late _FakeAccount account;
  late ProviderContainer container;

  Future<void> pumpCloud(WidgetTester tester, SyncStatus status) async {
    account = _FakeAccount(status);
    container = ProviderContainer.test(
      overrides: [syncAccountProvider.overrideWith(() => account)],
    );
    await pumpInOverlay(
      tester,
      UncontrolledProviderScope(
        container: container,
        child: const AppShortcuts(child: Center(child: SyncCloudKey())),
      ),
    );
    await tester.pump();
  }

  int opened() => container.read(settingsPartRequestProvider)?.count ?? 0;

  Future<void> pressReload(WidgetTester tester) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  }

  for (final phase in [SyncPhase.synced, SyncPhase.waiting]) {
    testWidgets('${phase.name}, the cloud, F5 and Ctrl+R sync now', (
      tester,
    ) async {
      await pumpCloud(tester, SyncStatus(phase));
      await tester.tap(find.byType(SyncCloud));
      expect(account.syncs, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.f5);
      expect(account.syncs, 2);
      await pressReload(tester);
      expect(account.syncs, 3);
      expect(opened(), 0);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  for (final status in const [
    SyncStatus(SyncPhase.off),
    SyncStatus(SyncPhase.stopped, stopReason: StopReason.signInAgain),
  ]) {
    testWidgets('${status.phase.name}, they open Settings at Sync', (
      tester,
    ) async {
      await pumpCloud(tester, status);
      await tester.tap(find.byType(SyncCloud));
      expect(opened(), 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.f5);
      expect(opened(), 2);
      expect(account.syncs, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('F5 held down syncs once', (tester) async {
    await pumpCloud(tester, const SyncStatus(SyncPhase.synced));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.f5);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.f5);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.f5);
    expect(account.syncs, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
