import '../../app/sync_account.dart';
import '../../components/lamp.dart';
import '../../design/tokens.dart';
import '../../library/when_format.dart';
import 'setting_text.dart';

/// The lamp of a sync phase: green in step, gold while it waits, red when it
/// stopped, out when it is off.
Lamp buildSyncLamp(SyncPhase? phase) => switch (phase) {
  null || SyncPhase.off => const Lamp(),
  SyncPhase.syncing => const Lamp(lit: Tokens.live, pulse: true),
  SyncPhase.synced => const Lamp(lit: Tokens.live),
  SyncPhase.waiting => const Lamp(lit: Tokens.star),
  SyncPhase.stopped => const Lamp(lit: Tokens.red),
};

/// A sync phase in a few words.
String formatSyncPhase(SyncPhase? phase) => switch (phase) {
  null || SyncPhase.off => 'Not signed in',
  SyncPhase.syncing => 'Syncing',
  SyncPhase.synced => 'Synced',
  SyncPhase.waiting => 'Waiting for a connection',
  SyncPhase.stopped => 'Sync has stopped',
};

/// Whether there is a Google sign-in, working or stopped.
bool isSignedIn(SyncAccountState? account) => switch (account?.status.phase) {
  null || SyncPhase.off => false,
  _ => true,
};

/// What the cloud in the title bar says, in one sentence.
String formatSyncCue(SyncCue cue, SyncStatus? status, DateTime now) =>
    switch (cue) {
      SyncCue.off =>
        'No Google Drive connected, your library is only on this device',
      SyncCue.syncing => 'Syncing with Google Drive',
      SyncCue.synced => switch (status?.lastSyncedAt) {
        final at? => 'Synced with Google Drive, ${formatWhen(at, now)}',
        null => 'Synced with Google Drive',
      },
      SyncCue.lost => 'Google Drive cannot be reached, trying again',
      SyncCue.stopped => switch (status?.stopReason) {
        StopReason.updateKonsou =>
          'Sync has stopped, update Konsou to sync again',
        StopReason.driveFull => 'Sync has stopped, your Google storage is full',
        _ => 'Sync has stopped, Google needs you to sign in again',
      },
    };

const _syncWords =
    'sync google drive cloud account log in login sign in devices';

/// Where sync stands and what happens next. Null is a build with no Google
/// sign-in.
SettingText describeSync(SyncAccountState? account, DateTime now) {
  if (account == null) {
    return const SettingText(
      'Your library is only on this device',
      description: 'This build of Konsou has no Google sign-in.',
      words: _syncWords,
    );
  }
  if (account.signingIn) {
    return const SettingText(
      'Signing in',
      description: 'Finish signing in on the page that opened in your browser.',
      words: _syncWords,
    );
  }
  final status = account.status;
  if (status.phase == SyncPhase.off) {
    return const SettingText(
      'Keep your library on all your devices',
      description:
          'Saved in your own Google Drive. Konsou only sees its own file '
          'there.',
      words: _syncWords,
    );
  }
  final at = status.lastSyncedAt;
  final last = at == null ? null : 'Last synced ${formatWhen(at, now)}.';
  final since = at == null
      ? 'your library is on this device'
      : 'changes since ${formatDay(at, now, inSentence: true)} are on this '
            'device';
  return SettingText(
    formatSyncPhase(status.phase),
    description: switch (status.phase) {
      SyncPhase.waiting => [
        'Google Drive cannot be reached.',
        ?last,
        'Changes go up when you are back.',
      ].join(' '),
      SyncPhase.stopped => switch (status.stopReason) {
        StopReason.updateKonsou =>
          'Another device has a newer Konsou. Update this one to sync again. '
              'Nothing is lost: $since.',
        StopReason.driveFull =>
          'Your Google storage is full. Free up space there, then try again. '
              'Nothing is lost: $since.',
        _ => 'Google needs you to sign in again. Nothing is lost: $since.',
      },
      _ => last,
    },
    words: _syncWords,
  );
}
