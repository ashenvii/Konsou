import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../net/log.dart';
import '../sync/drive_sync.dart';
import '../sync/google_sign_in.dart';
import '../sync/sync_errors.dart';
import 'library_providers.dart';
import 'providers.dart';
import 'toast_host.dart';
import 'toast_words.dart';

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
    final listener = sync.statuses.listen(
      (status) => state = (status: status, signingIn: _signingIn),
    );
    ref.onDispose(listener.cancel);
    return (status: sync.status, signingIn: false);
  }

  bool get _signingIn => state?.signingIn ?? false;

  void _showSigningIn(bool signingIn) {
    if (state case final shown?) {
      state = (status: shown.status, signingIn: signingIn);
    }
  }

  void _say(String text) =>
      ref.read(toastHostProvider.notifier).show(ToastMessage(text));

  /// Opens Google's page in the browser, then syncs.
  Future<void> signIn() async {
    final signIn = ref.read(servicesProvider).signIn;
    if (signIn == null) return;
    final attempt = ++_attempt;
    _showSigningIn(true);
    String? trouble;
    try {
      await signIn.signIn();
    } on SignInCancelled {
      trouble = signInCancelledText;
    } on DriveUnavailable {
      trouble = googleAwayText;
    } catch (error, stack) {
      logError('sync', 'sign-in failed', error, stack);
      trouble = signInFailedText;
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
    if (report != null) return _say(syncedText);
    // asked of sync itself: its news reaches the state a moment later
    final phase = ref.read(servicesProvider).sync?.status.phase;
    if (phase == SyncPhase.waiting) _say(googleAwayText);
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
    _say(signedOutText);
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

/// Whether the lamp and the house in the title bar are lit: always, but while
/// sync has lost its connection. A try after a lost one stays dark until it
/// works, so the lights do not blink with every try.
@Riverpod(keepAlive: true)
class SceneLit extends _$SceneLit {
  @override
  bool build() {
    ref.listen(syncAccountProvider, (_, now) {
      state = switch (now?.status.phase) {
        SyncPhase.waiting || SyncPhase.stopped => false,
        SyncPhase.syncing => state,
        _ => true,
      };
    });
    final phase = ref.read(syncAccountProvider)?.status.phase;
    return phase != SyncPhase.waiting && phase != SyncPhase.stopped;
  }
}
