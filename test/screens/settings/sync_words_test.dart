import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/sync_account.dart';
import 'package:konsou/screens/settings/sync_words.dart';

void main() {
  final now = DateTime(2026, 12, 24, 12);

  String say(SyncCue cue, {StopReason? reason, DateTime? at}) => formatSyncCue(
    cue,
    SyncStatus(SyncPhase.synced, lastSyncedAt: at, stopReason: reason),
    now,
  );

  test('the cloud says when it last synced', () {
    expect(
      say(SyncCue.synced, at: now.subtract(const Duration(minutes: 2))),
      'Synced with Google Drive, 2 minutes ago',
    );
    expect(say(SyncCue.synced), 'Synced with Google Drive');
  });

  test('a stopped sync says what to do', () {
    expect(
      say(SyncCue.stopped, reason: StopReason.updateKonsou),
      'Sync has stopped, update Konsou to sync again',
    );
    expect(
      say(SyncCue.stopped, reason: StopReason.signInAgain),
      'Sync has stopped, Google needs you to sign in again',
    );
    expect(
      say(SyncCue.stopped, reason: StopReason.driveFull),
      'Sync has stopped, your Google storage is full',
    );
  });
}
