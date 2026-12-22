import '../../app/sync_account.dart';
import '../../components/lamp.dart';
import '../../design/tokens.dart';
import '../../library/when_format.dart';

/// The lamp of a sync phase: green in step, gold while it waits, red when it
/// stopped, out when it is off.
Lamp buildSyncLamp(SyncPhase? phase) => switch (phase) {
  null || SyncPhase.off => const Lamp(),
  SyncPhase.syncing => const Lamp(lit: Tokens.live, pulse: true),
  SyncPhase.synced => const Lamp(lit: Tokens.live),
  SyncPhase.waiting => const Lamp(lit: Tokens.star),
  SyncPhase.stopped => const Lamp(lit: Tokens.pop),
};

/// A sync phase in a few words.
String formatSyncPhase(SyncPhase? phase) => switch (phase) {
  null || SyncPhase.off => 'Not signed in',
  SyncPhase.syncing => 'Syncing',
  SyncPhase.synced => 'Synced',
  SyncPhase.waiting => 'Waiting for a connection',
  SyncPhase.stopped => 'Sync has stopped',
};

const _drivePrivacy =
    'Konsou can only see its own file in your Drive. Signing out leaves your '
    'library here.';

/// What the sync state means and what happens next. Null is a build with no
/// Google sign-in.
String explainSync(SyncAccountState? account, DateTime now) {
  if (account == null) {
    return 'Your library is only on this device. This build of Konsou has no '
        'Google sign-in.';
  }
  final status = account.status;
  if (account.signingIn) {
    return 'Finish signing in on the page that opened in your browser.';
  }
  final at = status.lastSyncedAt;
  final last = at == null ? '' : ' Last synced ${formatWhen(at, now)}.';
  final since = at == null
      ? 'your library is on this device'
      : 'changes since ${formatDay(at, now, inSentence: true)} are on this '
            'device';
  final state = switch (status.phase) {
    SyncPhase.off =>
      'Your library is only on this device. Sign in to keep it in your own '
          'Google Drive and on your other devices.',
    SyncPhase.syncing || SyncPhase.synced => last.trim(),
    SyncPhase.waiting =>
      'Google Drive cannot be reached.$last Changes go up when you are back.',
    SyncPhase.stopped => switch (status.stopReason) {
      StopReason.updateKonsou =>
        'Another device has a newer Konsou. Update this one to sync again. '
            'Nothing is lost: $since.',
      _ => 'Google needs you to sign in again. Nothing is lost: $since.',
    },
  };
  if (status.phase == SyncPhase.off) return state;
  return '$state $_drivePrivacy'.trim();
}
