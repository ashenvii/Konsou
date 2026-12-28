import 'dart:async';

import 'package:flutter/gestures.dart' show GestureBinding, PointerEvent;
import 'package:flutter/services.dart' show HardwareKeyboard, KeyEvent;
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../net/log.dart';
import '../screens/settings/settings_parts.dart' show syncPartLabel;
import '../shell/sync_cloud.dart';
import '../sync/drive_sync.dart';
import '../sync/google_sign_in.dart';
import '../sync/sync_errors.dart';
import '../sync/sync_record.dart' show NewerFormat;
import 'library_providers.dart';
import 'providers.dart';
import 'toast_host.dart';
import 'toast_words.dart';

export '../shell/sync_cloud.dart' show SyncCue;
export '../sync/drive_sync.dart'
    show ListsMet, StopReason, SyncPhase, SyncStatus;

part 'sync_account.g.dart';

/// Where sync stands, and whether a sign-in is open in the browser.
typedef SyncAccountState = ({SyncStatus status, bool signingIn});

/// The question a sign-in stops at when this device and Drive both hold titles
/// the other lacks: how the two lists meet. Null while there is none.
@Riverpod(keepAlive: true)
class JoinQuestion extends _$JoinQuestion {
  Completer<JoinAnswer>? _asked;

  @override
  ListsMet? build() => null;

  /// Asks, and is done with the user's [answer].
  Future<JoinAnswer> ask(ListsMet lists) {
    // a newer sign-in takes over from one still asking
    answer(JoinAnswer.cancel);
    final asked = _asked = Completer<JoinAnswer>();
    state = lists;
    return asked.future;
  }

  void answer(JoinAnswer answer) {
    final asked = _asked;
    _asked = null;
    state = null;
    asked?.complete(answer);
  }
}

/// What becomes of the list on this device at a sign-in: put [together] with
/// Drive's, or Drive's takes its place ([takeDrives]). Asked first about the
/// old app's titles that were removed since: [bringBack] or [leaveOut].
enum JoinAnswer { together, takeDrives, bringBack, leaveOut, cancel }

/// The email of the account signed in to, null when there is none.
@riverpod
Future<String?> accountEmail(Ref ref) async {
  // read again when a sign-in begins or ends, not at every sync
  ref.watch(
    syncAccountProvider.select(
      (account) => switch (account?.status.phase) {
        null || SyncPhase.off => false,
        _ => true,
      },
    ),
  );
  return ref.watch(servicesProvider).signIn?.readEmail();
}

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
    final life = AppLifecycleListener(
      onShow: sync.startLooking,
      onHide: sync.stopLooking,
    );
    sync.startLooking();
    void onPointer(PointerEvent _) => sync.noteUse();
    bool onKey(KeyEvent _) {
      sync.noteUse();
      return false;
    }

    final pointers = GestureBinding.instance.pointerRouter
      ..addGlobalRoute(onPointer);
    HardwareKeyboard.instance.addHandler(onKey);
    ref.onDispose(() {
      pointers.removeGlobalRoute(onPointer);
      HardwareKeyboard.instance.removeHandler(onKey);
      listener.cancel();
      life.dispose();
      sync.stopLooking();
    });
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
            formatSyncStopped(status.stopReason),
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

  /// Opens Google's page in the browser, then syncs. An account whose list
  /// this device does not share yet is looked at first, and the user says how
  /// the two lists meet when either could lose something. Nothing is kept,
  /// here or in Drive, before that.
  Future<void> signIn() async {
    final services = ref.read(servicesProvider);
    final signIn = services.signIn;
    final sync = services.sync;
    if (signIn == null || sync == null) return;
    final attempt = ++_attempt;
    _showSigningIn(true);
    ToastWords? trouble;
    var answer = JoinAnswer.together;
    var bringBack = false;
    try {
      final email = await signIn.signIn();
      // asked to sign in again to the same account: the lists are one already
      final isNew = await _readKeptEmail(signIn) != email;
      if (isNew) {
        // presses and removals still waiting count as this device's list
        final actions = ref.read(entryActionsProvider);
        await actions.finishEdits();
        await actions.finishRemovals();
        var lists = await sync.compareLists();
        if (attempt != _attempt) return;
        if (lists.removed > 0) {
          final wanted = await ref
              .read(joinQuestionProvider.notifier)
              .ask(lists);
          if (attempt != _attempt) return;
          if (wanted == JoinAnswer.cancel) throw SignInCancelled();
          bringBack = wanted == JoinAnswer.bringBack;
          lists = bringBack
              ? await sync.compareLists(bringBack: true)
              : (
                  here: lists.here,
                  onDrive: lists.onDrive,
                  onBoth: lists.onBoth,
                  removed: 0,
                );
          if (attempt != _attempt) return;
        }
        if (lists.here > lists.onBoth && lists.onDrive > 0) {
          answer = await ref.read(joinQuestionProvider.notifier).ask(lists);
        }
        if (attempt != _attempt) return;
        if (answer == JoinAnswer.cancel) throw SignInCancelled();
        if (lists.here > 0) await services.saveJoinCopy();
      }
      if (attempt != _attempt) return;
      await signIn.keep();
    } on SignInCancelled {
      trouble = signInCancelledToast;
    } on DriveNotAllowed {
      trouble = driveNotAllowedToast;
    } on DriveUnavailable {
      trouble = signInAwayToast;
    } on NewerFormat {
      trouble = formatSyncStopped(StopReason.updateKonsou);
    } catch (error, stack) {
      logError('sync', 'sign-in failed', error, stack);
      trouble = signInFailedToast;
    }
    if (attempt == _attempt) _showSigningIn(false);
    // a newer sign-in is open; this one is no news
    if (trouble != null && attempt != _attempt) return;
    if (trouble != null) {
      signIn.dropUnkept();
      return _say(trouble);
    }
    final report = await sync.join(
      takeDrives: answer == JoinAnswer.takeDrives,
      bringBack: bringBack,
    );
    if (report != null) _say(formatSignedIn(sync.status.titles ?? 0));
  }

  // a key store that cannot be read holds no account to compare with
  Future<String?> _readKeptEmail(GoogleSignIn signIn) async {
    try {
      return await signIn.readEmail();
    } catch (error) {
      log('sync', 'account not read: ${error.runtimeType}');
      return null;
    }
  }

  /// Syncs now and says how it went.
  Future<void> syncNow() async {
    // asked for, so what still stops it is worth saying again
    _toldStopped = false;
    final report = await _sync();
    // asked of sync itself: its news reaches the state a moment later
    final status = ref.read(servicesProvider).sync?.status;
    if (report != null) return _say(formatSynced(status?.titles ?? 0));
    if (status?.phase == SyncPhase.waiting) _say(googleAwayToast);
  }

  Future<SyncReport?> _sync() async => ref.read(servicesProvider).sync?.run();

  /// Forgets the sign-in. The library here and the file in Drive both stay.
  Future<void> signOut() async {
    await endSignIn();
    _say(signedOutToast);
  }

  /// Signs out without a word, as part of something larger.
  Future<void> endSignIn() async {
    final services = ref.read(servicesProvider);
    _attempt++;
    ref.read(joinQuestionProvider.notifier).answer(JoinAnswer.cancel);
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
