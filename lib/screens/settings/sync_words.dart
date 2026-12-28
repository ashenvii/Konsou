import '../../app/sync_account.dart';
import '../../components/lamp.dart';
import '../../design/tokens.dart';
import '../../library/count_format.dart';
import '../../library/when_format.dart';
import 'setting_text.dart';

/// The lamp of a sync phase: green in step, gold while it waits, red when it
/// stopped, out when it is off.
Lamp buildSyncLamp(SyncPhase? phase) => switch (phase) {
  null || SyncPhase.off => const Lamp(),
  SyncPhase.syncing => Lamp(lit: Tokens.live, pulse: true),
  SyncPhase.synced => Lamp(lit: Tokens.live),
  SyncPhase.waiting => Lamp(lit: Tokens.star),
  SyncPhase.stopped => Lamp(lit: Tokens.red),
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

/// [formatSyncCue] with what a press on the cloud does, where that is a sync.
String formatSyncTip(SyncCue cue, SyncStatus? status, DateTime now) => [
  formatSyncCue(cue, status, now),
  ...switch (cue) {
    SyncCue.synced => ['Press to sync now'],
    SyncCue.lost => ['Press to try now'],
    SyncCue.syncing || SyncCue.stopped || SyncCue.off => const <String>[],
  },
].join('. ');

const _syncWords =
    'sync google drive cloud account log in login sign in devices';

/// What a sign-in found on both sides, and what each answer does with it.
String formatJoinQuestion(ListsMet lists, {required bool takeDrives}) {
  final (:here, :onDrive, :onBoth, removed: _) = lists;
  final both = onBoth == 0
      ? 'None is in both.'
      : '${formatCount(onBoth)} ${onBoth == 1 ? 'is' : 'are'} in both.';
  final after = takeDrives
      ? 'This device gets the ${formatCountOf(onDrive, 'title')} from Google '
            'Drive, and its own list goes.'
      : 'Together that is ${formatCountOf(here + onDrive - onBoth, 'title')}, '
            'on this device and in Google Drive. Where a title is in both, the '
            'latest change counts.';
  return 'This device has ${formatCountOf(here, 'title')} and your Google '
      'Drive has ${formatCount(onDrive)}. $both\n\n'
      '$after Konsou saves the list on this device first, so you can go back.';
}

/// What a sign-in says about the old app's titles that were removed since.
String formatRemovedQuestion(int titles) =>
    'The older Konsou keeps a list in your Google Drive. '
    '${formatCountOf(titles, 'title')} on it ${titles == 1 ? 'was' : 'were'} '
    'removed in this Konsou at some point, so '
    '${titles == 1 ? 'it stays' : 'they stay'} out unless you want '
    '${titles == 1 ? 'it' : 'them'} back. They would come back on all your '
    'devices.';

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
      description:
          "Finish on Google's page. If you closed it, press the key again.",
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
      SyncPhase.synced => switch (status.titles) {
        final titles? =>
          '${formatCountOf(titles, 'title')}, the same here and in your '
              'Google Drive. Changes go both ways by themselves. $last',
        null => last,
      },
      _ => last,
    },
    words: _syncWords,
  );
}
