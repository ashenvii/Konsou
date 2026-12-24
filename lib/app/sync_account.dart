import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../net/log.dart';
import '../screens/settings/settings_parts.dart' show syncPartLabel;
import '../shell/sync_cloud.dart';
import '../sync/drive_sync.dart';
import '../sync/google_sign_in.dart';
import '../sync/sync_errors.dart';
import 'library_providers.dart';
import 'providers.dart';
import 'toast_host.dart';
import 'toast_words.dart';

export '../shell/sync_cloud.dart' show SyncCue;
export '../sync/drive_sync.dart' show StopReason, SyncPhase, SyncStatus;

part 'sync_account.g.dart';

/// Where sync stands, and whether a sign-in is open in the browser.
typedef SyncAccountState = ({SyncStatus status, bool signingIn});

/// Sync and its Google sign-in as Settings shows them. Null in a build with no
/// Google sign-in.
@Riverpod(keepAlive: true)
class SyncAccount extends _$SyncAccount {
  // a sign-in closed in the browser is only given up after a while, so the
  // key can start another one and the older one is not listened to any more
  var _attempt = 0;

  @override
  SyncAccountState? build() {
    final sync = ref.watch(servicesProvider).sync;
    if (sync == null) return null;
    final listener = sync.statuses.listen((status) {
      state = (status: status, signingIn: _signingIn);
      _tellStopped(status);
    });
    ref.onDispose(listener.cancel);
    return (status: sync.status, signingIn: false);
  }

  // every edit tries a stopped sync again, so it is told once until it works
  var _toldStopped = false;

  void _tellStopped(SyncStatus status) {
    if (status.phase == SyncPhase.synced || status.phase == SyncPhase.off) {
      _toldStopped = false;
    }
    if (status.phase != SyncPhase.stopped || _toldStopped) return;
    _toldStopped = true;
    ref
        .read(toastHostProvider.notifier)
        .show(
          ToastMessage.of(
            formatSyncStopped(
              needsUpdate: status.stopReason == StopReason.updateKonsou,
            ),
            settingsPart: syncPartLabel,
          ),
        );
  }

  bool get _signingIn => state?.signingIn ?? false;

  void _showSigningIn(bool signingIn) {
    if (state case final shown?) {
      state = (status: shown.status, signingIn: signingIn);
    }
  }

  void _say(ToastWords words) =>
      ref.read(toastHostProvider.notifier).show(ToastMessage.of(words));

  /// Opens Google's page in the browser, then syncs.
  Future<void> signIn() async {
    final signIn = ref.read(servicesProvider).signIn;
    if (signIn == null) return;
    final attempt = ++_attempt;
    _showSigningIn(true);
    ToastWords? trouble;
    try {
      await signIn.signIn();
    } on SignInCancelled {
      trouble = signInCancelledToast;
    } on DriveUnavailable {
      trouble = googleAwayToast;
    } catch (error, stack) {
      logError('sync', 'sign-in failed', error, stack);
      trouble = signInFailedToast;
    }
    if (attempt == _attempt) _showSigningIn(false);
    // a newer sign-in is open; this one is no news
    if (trouble != null && attempt != _attempt) return;
    if (trouble != null) return _say(trouble);
    final report = await _sync();
    if (report != null) _say(formatSignedIn(report.cameIn));
  }

  /// Syncs now and says how it went.
  Future<void> syncNow() async {
    final report = await _sync();
    if (report != null) return _say(syncedToast);
    // asked of sync itself: its news reaches the state a moment later
    final phase = ref.read(servicesProvider).sync?.status.phase;
    if (phase == SyncPhase.waiting) _say(googleAwayToast);
  }

  Future<SyncReport?> _sync() async {
    final services = ref.read(servicesProvider);
    final report = await services.sync?.run();
    if (report == null) return null;
    ref.invalidate(libraryRowsProvider);
    if (report.cameIn > 0) unawaited(services.loadNewTitles());
    return report;
  }

  /// Forgets the sign-in. The library here and the file in Drive both stay.
  Future<void> signOut() async {
    await endSignIn();
    _say(signedOutToast);
  }

  /// Signs out without a word, as part of something larger.
  Future<void> endSignIn() async {
    final services = ref.read(servicesProvider);
    _attempt++;
    await services.signIn?.signOut();
    // with no sign-in a run only says that sync is off
    await services.sync?.run();
    _showSigningIn(false);
  }
}

/// What the cloud in the title bar shows. Null until the first run has looked
/// for a sign-in. A try after a lost connection still counts as lost until it
/// works, so nothing blinks with every try.
@Riverpod(keepAlive: true)
class SyncCloudState extends _$SyncCloudState {
  @override
  SyncCue? build() {
    ref.listen(syncAccountProvider, (_, now) => state = _read(now, state));
    return _read(ref.read(syncAccountProvider), null);
  }

  SyncCue? _read(SyncAccountState? account, SyncCue? before) {
    if (account == null) return SyncCue.off;
    final status = account.status;
    if (!status.isKnown) return null;
    return switch (status.phase) {
      SyncPhase.off => SyncCue.off,
      SyncPhase.synced => SyncCue.synced,
      SyncPhase.waiting => SyncCue.lost,
      SyncPhase.stopped => SyncCue.stopped,
      SyncPhase.syncing => switch (before) {
        SyncCue.lost || SyncCue.stopped => before,
        _ => SyncCue.syncing,
      },
    };
  }
}

/// Whether the lamp and the house in the title bar are lit: always, but while
/// sync has lost its connection.
@Riverpod(keepAlive: true)
bool sceneLit(Ref ref) => switch (ref.watch(syncCloudStateProvider)) {
  SyncCue.lost || SyncCue.stopped => false,
  _ => true,
};
